import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'calendar.dart';
import 'schema.dart';
part 'backup.dart';

class Store extends GeneratedDatabase {
  Store(File? file, {DateTime Function()? clock})
    : now = clock ?? DateTime.now,
      super(
        file == null
            ? NativeDatabase.memory()
            : NativeDatabase.createInBackground(file),
      );
  final DateTime Function() now;
  String get today => day(now());
  String get stamp => now().toUtc().toIso8601String();
  @override
  int get schemaVersion => 1;
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      for (final sql in migration1) {
        await customStatement(sql);
      }
    },
    onUpgrade: (m, a, b) async => throw 'version',
    beforeOpen: (d) async {
      await customStatement('PRAGMA foreign_keys=ON');
    },
  );
  Future<List<RowData>> rows(
    String sql, [
    List<String> args = const [],
  ]) async => (await customSelect(
    sql,
    variables: args.map((v) => Variable.withString(v)).toList(),
  ).get()).map((r) => r.data).toList();
  Future<RowData> one(String sql, [List<String> args = const []]) async =>
      (await rows(sql, args)).single;
  Future<String> get language async =>
      (await one('SELECT value FROM settings'))['value'];
  Future<void> setLanguage(String code) =>
      customStatement('UPDATE settings SET value=?', [code]);
  String uid() => base64Url
      .encode(List.generate(16, (_) => _random.nextInt(256)))
      .replaceAll('=', '');
  final _random = Random.secure();
  Future<RowData> group(String id) =>
      one('SELECT * FROM classes WHERE id=?', [id]);
  Future<RowData> writable(String id) async {
    final c = await group(id);
    if (c['archived_at'] != null) throw 'archived';
    return c;
  }

  Future<List<RowData>> groups() => rows(
    '''SELECT c.*,(SELECT count(*) FROM class_students WHERE class_id=c.id AND joined_on<=? AND (left_on IS NULL OR left_on>=?)) AS total FROM classes c ORDER BY normalized_name''',
    [today, today],
  );
  Future<String> upcoming(RowData c) async {
    final id = c['id'] as String;
    var candidate = next(
      today.compareTo(c['first_date']) < 0 ? c['first_date'] : today,
      c['weekday'],
    );
    final exceptions = await rows(
      "SELECT * FROM sessions WHERE class_id=? AND (state='skipped' OR actual_date<>scheduled_date) ORDER BY actual_date",
      [id],
    );
    final reserved = exceptions.map((l) => l['scheduled_date']).toSet();
    while (reserved.contains(candidate)) {
      final d = date(candidate);
      candidate = day(DateTime(d.year, d.month, d.day + 7));
    }
    for (final l in exceptions) {
      if (l['state'] == 'scheduled' &&
          today.compareTo(l['actual_date']) <= 0 &&
          candidate.compareTo(l['actual_date']) > 0) {
        return l['actual_date'];
      }
    }
    return candidate;
  }

  Future<String> saveClass(
    String name,
    String first, {
    String? id,
    bool archive = false,
  }) => transaction(() async {
    name = name.trim();
    if (name.isEmpty) throw 'name';
    final key = name.toLowerCase(), w = date(first).weekday, t = stamp;
    if (!archive &&
        (await rows(
          'SELECT id FROM classes WHERE normalized_name=? AND archived_at IS NULL AND id<>?',
          [key, id ?? ''],
        )).isNotEmpty) {
      throw 'duplicate';
    }
    if (id == null) {
      final newId = uid();
      await customStatement(
        'INSERT INTO classes VALUES(?,?,?,?,?,NULL,0,?,?)',
        [newId, name, key, w, first, t, t],
      );
      return newId;
    }
    final c = await group(id);
    if (c['first_date'] != first) {
      if (c['locked'] == 1 ||
          (await rows(
            "SELECT id FROM sessions WHERE class_id=? AND (state='skipped' OR scheduled_date<>actual_date) LIMIT 1",
            [id],
          )).isNotEmpty) {
        throw 'locked';
      }
      await customStatement('DELETE FROM sessions WHERE class_id=?', [id]);
    }
    await customStatement(
      'UPDATE classes SET name=?,normalized_name=?,weekday=?,first_date=?,archived_at=?,updated_at=? WHERE id=?',
      [name, key, w, first, archive ? t : null, t, id],
    );
    return id;
  });
  Future<String> student(
    String cid,
    String name,
    String phone,
    String joined, {
    String? id,
    String? left,
    bool allowDuplicate = false,
  }) => transaction(() async {
    await writable(cid);
    name = name.trim();
    phone = phone.trim();
    date(joined);
    if (name.isEmpty) throw 'name';
    if (!validPhone(phone)) throw 'phone';
    if (left != null && date(left).isBefore(date(joined))) throw 'date';
    if (!allowDuplicate &&
        (await rows(
          'SELECT * FROM class_students WHERE class_id=? AND phone_digits=? AND id<>?',
          [cid, digits(phone), id ?? ''],
        )).any(
          (s) => s['full_name'].toString().toLowerCase() == name.toLowerCase(),
        )) {
      throw 'siblings';
    }
    final t = stamp;
    if (id == null) {
      final key = uid();
      await customStatement(
        'INSERT INTO class_students VALUES(?,?,?,?,?,?,?,?,?)',
        [key, cid, name, phone, digits(phone), joined, left, t, t],
      );
      return key;
    }
    final s = await one(
      'SELECT * FROM class_students WHERE class_id=? AND id=?',
      [cid, id],
    );
    final edited = {...s, 'joined_on': joined, 'left_on': left};
    if ((await rows(
          'SELECT actual_date FROM weekly_marks JOIN sessions ON session_id=id WHERE student_id=?',
          [id],
        )).any((l) => !eligible(edited, l['actual_date'])) ||
        (await rows(
          'SELECT month_key FROM monthly_payments WHERE student_id=?',
          [id],
        )).any((p) => !enrolled(edited, p['month_key']))) {
      throw 'orphan';
    }
    await customStatement(
      'UPDATE class_students SET full_name=?,phone_text=?,phone_digits=?,joined_on=?,left_on=?,updated_at=? WHERE id=?',
      [name, phone, digits(phone), joined, left, t, id],
    );
    return id;
  });
  Future<void> _generate(RowData c, String m) async {
    final t = stamp;
    for (final d in schedule(m, c['weekday'], c['first_date'])) {
      await customStatement(
        "INSERT INTO sessions VALUES(?,?,?,?,'scheduled',?,?) ON CONFLICT(class_id,scheduled_date) DO NOTHING",
        [uid(), c['id'], d, d, t, t],
      );
    }
  }

  Future<Register> load(String cid, String m) => transaction(() async {
    final c = await group(cid);
    await _generate(c, m);
    final range = [cid, '$m-01', '${shift(m, 1)}-01'];
    return Register(
      c,
      m,
      await rows(
        'SELECT * FROM class_students WHERE class_id=? ORDER BY full_name COLLATE NOCASE,id',
        [cid],
      ),
      await rows(
        'SELECT * FROM sessions WHERE class_id=? AND actual_date>=? AND actual_date<? ORDER BY actual_date',
        range,
      ),
      await rows(
        'SELECT w.* FROM weekly_marks w JOIN sessions s ON s.id=w.session_id WHERE w.class_id=? AND s.actual_date>=? AND s.actual_date<?',
        range,
      ),
      await rows(
        'SELECT * FROM monthly_payments WHERE class_id=? AND month_key=?',
        [cid, m],
      ),
    );
  });
  Future<void> reschedule(
    String cid,
    String lid,
    String? to,
  ) => transaction(() async {
    final c = await writable(cid);
    final l = await one('SELECT * FROM sessions WHERE class_id=? AND id=?', [
      cid,
      lid,
    ]);
    final marked = await rows(
      'SELECT s.* FROM class_students s JOIN weekly_marks w ON s.id=w.student_id WHERE session_id=?',
      [lid],
    );
    if (to == null && marked.isNotEmpty) throw 'clearFirst';
    if (to != null) {
      if (date(to).isBefore(date(c['first_date']))) throw 'date';
      if (marked.isNotEmpty &&
          (to.compareTo(today) > 0 || marked.any((s) => !eligible(s, to)))) {
        throw 'orphan';
      }
      await _generate(c, month(to));
      if ((await rows(
        'SELECT id FROM sessions WHERE class_id=? AND id<>? AND (actual_date=? OR scheduled_date=?)',
        [cid, lid, to, to],
      )).isNotEmpty) {
        throw 'occupied';
      }
    }
    await customStatement(
      'UPDATE sessions SET actual_date=?,state=?,updated_at=? WHERE id=?',
      [
        to ?? l['actual_date'],
        to == null ? 'skipped' : 'scheduled',
        stamp,
        lid,
      ],
    );
  });
  Future<void> payment(
    String cid,
    String sid,
    String m,
    String? value,
  ) => transaction(() async {
    await writable(cid);
    date('$m-01');
    if (!enrolled(
      await one('SELECT * FROM class_students WHERE class_id=? AND id=?', [
        cid,
        sid,
      ]),
      m,
    )) {
      throw 'orphan';
    }
    if (value == null) {
      await customStatement(
        'DELETE FROM monthly_payments WHERE class_id=? AND student_id=? AND month_key=?',
        [cid, sid, m],
      );
      return;
    }
    await customStatement(
      'INSERT INTO monthly_payments VALUES(?,?,?,?,?,?) ON CONFLICT(class_id,student_id,month_key) DO UPDATE SET status=excluded.status,updated_at=excluded.updated_at',
      [cid, sid, m, value, stamp, stamp],
    );
  });
  Future<void> mark(
    String cid,
    String lid,
    List<String> ids,
    String field,
    String? value, {
    bool remaining = false,
  }) => transaction(() async {
    await writable(cid);
    if (!['attendance', 'homework'].contains(field)) throw 'field';
    final l = await one('SELECT * FROM sessions WHERE class_id=? AND id=?', [
      cid,
      lid,
    ]);
    final String d = l['actual_date'];
    if (l['state'] != 'scheduled' || d.compareTo(today) > 0) throw 'future';
    final people = await rows(
      'SELECT s.*,w.attendance,w.homework FROM class_students s LEFT JOIN weekly_marks w ON s.id=w.student_id AND w.session_id=? WHERE s.class_id=?',
      [lid, cid],
    );
    final byId = {for (final s in people) s['id']: s};
    final other = field == 'attendance' ? 'homework' : 'attendance';
    final t = stamp;
    for (final sid in ids) {
      final s = byId[sid];
      if (s == null || !eligible(s, d)) throw 'orphan';
      if (remaining && s[field] != null) throw 'changed';
      if (value == null && s[other] == null) {
        await customStatement(
          'DELETE FROM weekly_marks WHERE class_id=? AND session_id=? AND student_id=?',
          [cid, lid, sid],
        );
      } else if (value == null) {
        await customStatement(
          'UPDATE weekly_marks SET $field=NULL,updated_at=? WHERE class_id=? AND session_id=? AND student_id=?',
          [t, cid, lid, sid],
        );
      } else {
        await customStatement(
          'INSERT INTO weekly_marks(class_id,session_id,student_id,$field,created_at,updated_at) VALUES(?,?,?,?,?,?) ON CONFLICT(class_id,session_id,student_id) DO UPDATE SET $field=excluded.$field,updated_at=excluded.updated_at',
          [cid, lid, sid, value, t, t],
        );
      }
    }
    if (value != null && ids.isNotEmpty) {
      await customStatement(
        'UPDATE classes SET locked=1,updated_at=? WHERE id=? AND locked=0',
        [t, cid],
      );
    }
  });
}
