part of 'db.dart';

const format = 'org.localregister.backup';

class Snapshot {
  Snapshot._(this.exported, this.data);
  final String exported;
  final Map<String, List<RowData>> data;
  static Future<Snapshot> parse(
    String source, {
    DateTime Function()? clock,
  }) async {
    final scratch = Store(null, clock: clock);
    try {
      final json = jsonDecode(source);
      if (json is! RowData || json['format'] != format) throw 'format';
      if (json['schema'] != 1 || json['schema'] is! int) throw 'version';
      final String exported = json['exported'];
      if (!DateTime.parse(exported).isUtc) throw 'date';
      final data = <String, List<RowData>>{};
      for (final entry in tables.entries) {
        final keys = entry.value.split(' ');
        final list = (json[entry.key] as List).cast<RowData>();
        data[entry.key] = list;
        for (final row in list) {
          if (keys.length != row.length || !row.keys.every(keys.contains)) {
            throw 'format';
          }
          for (final k in keys) {
            final v = row[k];
            if (['weekday', 'locked'].contains(k)) {
              if (v is! int) throw 'format';
              continue;
            }
            if (v == null &&
                [
                  'left_on',
                  'archived_at',
                  'attendance',
                  'homework',
                ].contains(k)) {
              continue;
            }
            if (v is! String || v.trim().isEmpty) throw 'format';
            if (k.endsWith('_at') && !DateTime.parse(v).isUtc) throw 'date';
            if (k.endsWith('_on') || k.endsWith('_date')) date(v);
            if (k == 'month_key') date('$v-01');
            if (k.endsWith('id') &&
                !RegExp(r'^[a-zA-Z0-9_-]{1,80}$').hasMatch(v)) {
              throw 'format';
            }
          }
        }
      }
      if (data['settings']!.length != 1) throw 'format';
      final result = Snapshot._(exported, data);
      await scratch.restore(result);
      final groups = {for (final c in data['classes']!) c['id']: c};
      final students = {for (final s in data['class_students']!) s['id']: s};
      final lessons = {for (final l in data['sessions']!) l['id']: l};
      for (final c in groups.values) {
        if (c['name'].toString().trim().toLowerCase() != c['normalized_name'] ||
            date(c['first_date']).weekday != c['weekday']) {
          throw 'format';
        }
      }
      for (final s in students.values) {
        if (!validPhone(s['phone_text']) ||
            digits(s['phone_text']) != s['phone_digits']) {
          throw 'phone';
        }
      }
      for (final l in lessons.values) {
        final c = groups[l['class_id']]!;
        final String a = l['actual_date'], d = l['scheduled_date'];
        if (d.compareTo(c['first_date']) < 0 ||
            a.compareTo(c['first_date']) < 0 ||
            date(d).weekday != c['weekday'] ||
            (a != d && date(a).weekday == c['weekday'])) {
          throw 'date';
        }
      }
      for (final w in data['weekly_marks']!) {
        final l = lessons[w['session_id']]!;
        if (l['state'] != 'scheduled' ||
            groups[w['class_id']]!['locked'] != 1 ||
            !eligible(students[w['student_id']]!, l['actual_date'])) {
          throw 'orphan';
        }
      }
      for (final p in data['monthly_payments']!) {
        if (!enrolled(students[p['student_id']]!, p['month_key'])) {
          throw 'orphan';
        }
      }
      return result;
    } on String {
      rethrow;
    } catch (_) {
      throw 'invalid';
    } finally {
      await scratch.close();
    }
  }
}

extension Recovery on Store {
  Future<String> backup() => transaction(
    () async => jsonEncode({
      'format': format,
      'schema': schemaVersion,
      'exported': stamp,
      for (final table in tables.keys)
        table: await rows('SELECT * FROM $table'),
    }),
  );
  Future<void> restore(Snapshot snapshot) => transaction(() async {
    for (final table in tables.keys.toList().reversed) {
      await customStatement('DELETE FROM $table');
    }
    for (final table in tables.keys) {
      final keys = tables[table]!.split(' ');
      final sql =
          "INSERT INTO $table(${keys.join(',')}) VALUES(${keys.map((_) => '?').join(',')})";
      for (final row in snapshot.data[table]!) {
        await customStatement(sql, keys.map((k) => row[k]).toList());
      }
    }
  });
}
