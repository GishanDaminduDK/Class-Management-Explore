import 'dart:convert';
import 'dart:io';

import 'package:class_register/data/calendar.dart';
import 'package:class_register/data/db.dart';
import 'package:class_register/data/report.dart';
import 'package:class_register/controller.dart';
import 'package:csv/csv.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late File file;
  late Store db;
  late String a, b, sid;
  DateTime clock() => DateTime(2027, 1, 31, 16);
  const dec = '2026-12', jan = '2027-01', start = '2026-12-01';
  Future<void> reopen() async {
    await db.close();
    db = Store(file, clock: clock);
  }

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('register_');
    file = File('${dir.path}/test.db');
    db = Store(file, clock: clock);
    expect(await db.groups(), isEmpty);
    expect(await db.language, 'si');
    a = await db.saveClass('Grade7_Class_1', start);
    b = await db.saveClass('Grade7_Class_2', start);
    sid = await db.student(a, 'සිසුවා', '071 234 5678', start);
  });
  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });
  test('opens a saved v1 file and leaves later versions intact', () async {
    final copy = await File(
      'test/fixtures/v1.sqlite',
    ).copy('${dir.path}/fixture.db');
    final source = Store(copy);
    expect((await source.groups()).single['name'], 'Fixture');
    await source.customStatement('PRAGMA user_version=2');
    await source.close();
    final before = await copy.readAsBytes();
    final later = Store(copy);
    await expectLater(later.groups(), throwsA(anything));
    await later.close();
    expect(await copy.readAsBytes(), before);
  });
  test(
    'T01 T02 v1 migration, associations, archive, edit and reopen',
    () async {
      expect((await db.one('PRAGMA user_version')).values.single, 1);
      expect((await db.one('PRAGMA foreign_keys')).values.single, 1);
      await db.saveClass('Grade11_Class_1', start);
      await expectLater(
        db.saveClass(' grade7_CLASS_1 ', start),
        throwsA('duplicate'),
      );
      await db.saveClass('Grade7_Class_1', start, id: a, archive: true);
      final conflict = await db.saveClass('Grade7_Class_1', start);
      await expectLater(
        db.saveClass('Grade7_Class_1', start, id: a),
        throwsA('duplicate'),
      );
      await db.saveClass('Other', start, id: conflict, archive: true);
      await db.saveClass('Edited', start, id: a);
      await db.student(a, 'Sibling', '0712345678', start);
      await db.student(b, 'සිසුවා', '0712345678', start);
      await expectLater(
        db.student(a, 'සිසුවා', '0712345678', start),
        throwsA('siblings'),
      );
      await expectLater(
        db.student(a, ' ', '0712345678', start),
        throwsA('name'),
      );
      for (final p in [
        '',
        '123',
        '0123+45678',
        '1234567890123456',
        '12.345678',
      ]) {
        expect(validPhone(p), isFalse);
      }
      await db.student(a, 'Updated', '+94 (71) 234-5678', start, id: sid);
      await reopen();
      expect(
        (await db.groups()).where((g) => g['archived_at'] == null),
        hasLength(3),
      );
      expect((await db.group(a))['name'], 'Edited');
      final r = await db.load(b, dec);
      expect(r.roster.single['full_name'], 'සිසුවා');
      expect(r.roster.single['phone_text'], '0712345678');
      expect(
        matchesStudent((await db.load(a, dec)).roster.last, '9471'),
        isTrue,
      );
      await expectLater(
        db.customStatement(
          "INSERT INTO monthly_payments VALUES(?,?,'2026-12','paid','a','b')",
          [b, sid],
        ),
        throwsA(anything),
      );
    },
  );
  test('T03 T04 Gregorian generation, idempotence, leap day', () async {
    for (final m in [dec, dec, jan]) {
      final r = await db.load(a, m);
      expect(r.lessons.map((l) => l['actual_date']), [
        for (final n in m == dec ? [1, 8, 15, 22, 29] : [5, 12, 19, 26])
          '$m-${two(n)}',
      ]);
    }
    expect(schedule('2024-02', 4, '2024-01-01').last, '2024-02-29');
    expect(schedule('2025-02', 4, '2024-01-01'), hasLength(4));
  });
  test('T05 T06 T10 serialized edits and stale undo', () async {
    final c = Controller(db);
    await c.open(a);
    await c.jump(dec);
    final r = c.register!, l = r.active.first, s = r.roster.single;
    await Future.wait([
      c.weekly(l, [s], 'attendance', 'present'),
      c.weekly(l, [s], 'homework', 'incomplete'),
    ]);
    final old = c.revision;
    await c.weekly(l, [s], 'attendance', 'absent');
    await expectLater(c.revert(old), throwsA('changed'));
    expect(c.register!.value(s, l, 'attendance'), 'absent');
    await c.weekly(l, [s], 'attendance', null);
    await c.fee(s, 'paid');
    await c.jump(jan);
    expect(c.register!.fees, isEmpty);
    await c.jump(dec);
    expect(c.register!.fees[sid], 'paid');
    for (int i = 0; i < 2; i++) {
      await c.fee(s, 'unpaid');
    }
    await Future.wait([c.open(a), c.open(b)]);
    expect(c.register!.group['id'], b);
    await reopen();
    final data = await db.load(a, dec);
    expect(data.value(s, l, 'attendance'), 'unmarked');
    expect(data.value(s, l, 'homework'), 'incomplete');
    expect(data.fees[sid], 'unpaid');
    expect((await db.load(b, dec)).weekly, isEmpty);
    await expectLater(
      db.saveClass('New', '2026-12-02', id: a),
      throwsA('locked'),
    );
  });
  test(
    'T07 T08 inclusive enrollment, move, skip and orphan protection',
    () async {
      final id = await db.student(
        a,
        'Partial',
        '0123456789',
        '2026-12-10',
        left: '2026-12-22',
      );
      final r = await db.load(a, dec);
      final s = r.roster.firstWhere((s) => s['id'] == id);
      expect(r.active.map((l) => r.value(s, l, 'attendance')), [
        'not_enrolled',
        'not_enrolled',
        'unmarked',
        'unmarked',
        'not_enrolled',
      ]);
      final lid = r.active.last['id'] as String;
      await db.payment(a, sid, dec, 'paid');
      await db.mark(a, lid, [sid], 'attendance', 'present');
      await expectLater(
        db.student(a, 'Test', '0123456789', start, id: sid, left: '2026-12-22'),
        throwsA('orphan'),
      );
      await expectLater(db.reschedule(a, lid, null), throwsA('clearFirst'));
      await expectLater(
        db.reschedule(a, lid, '2027-01-05'),
        throwsA('occupied'),
      );
      await db.reschedule(a, lid, '2027-01-02');
      await db.reschedule(a, r.active.first['id'], null);
      await reopen();
      final d = await db.load(a, dec), j = await db.load(a, jan);
      expect(d.lessons, hasLength(4));
      expect(d.active, hasLength(3));
      expect(d.fees[sid], 'paid');
      expect(j.roster, hasLength(1));
      expect(j.active.first['id'], lid);
      expect(j.value(j.roster.first, j.active.first, 'attendance'), 'present');
      expect(j.fees, isEmpty);
    },
  );
  test('T09 T13 filtered bulk, undo and interrupted transaction', () async {
    final id = await db.student(a, 'AA', '0123456789', start);
    final id2 = await db.student(a, 'AB', '0123456789', start);
    final c = Controller(db);
    await c.open(a);
    await c.jump(dec);
    c.setTab(1);
    final l = c.selected!;
    await c.weekly(l, [c.visible.first], 'attendance', 'absent');
    await db.mark(a, l['id'], [id2], 'homework', 'complete');
    c.search = 'A';
    expect(c.visible, hasLength(2));
    final list = c.visible
        .where((s) => c.register!.value(s, l, 'attendance') == 'unmarked')
        .toList();
    await c.weekly(l, list, 'attendance', 'present', bulk: true);
    expect(c.register!.value(c.visible.last, l, 'attendance'), 'present');
    await c.revert(c.revision);
    expect(c.register!.value(c.visible.first, l, 'attendance'), 'absent');
    expect(c.register!.value(c.visible.last, l, 'attendance'), 'unmarked');
    expect(c.register!.value(c.visible.last, l, 'homework'), 'complete');
    expect(c.register!.weekly[(sid, l['id'])], isNull);
    await db.customStatement(
      "CREATE TRIGGER fail BEFORE INSERT ON weekly_marks WHEN NEW.student_id='$id' BEGIN SELECT RAISE(ABORT,'disk'); END",
    );
    await expectLater(
      db.mark(a, l['id'], [sid, id], 'attendance', 'present'),
      throwsA(anything),
    );
    expect((await db.load(a, dec)).weekly[(sid, l['id'])], isNull);
  });
  test(
    'T11 parse birthday-free CSV with Unicode, quoted values, and phone options',
    () async {
      await db.student(a, 'සරත්, "B"\n1', '+94 71 1234567', start);
      await db.student(a, '=1+2', '0123456789', start);
      final r = await db.load(a, dec);
      for (final phone in [true, false]) {
        final text = report(r, phone: phone);
        expect(text.startsWith('\ufeff'), isTrue);
        final values = const CsvToListConverter(
          shouldParseNumbers: false,
        ).convert(text.substring(1));
        expect(values, hasLength(4));
        expect(values.first.contains('phone'), phone);
        expect(values.first.last, '2026-12-29_homework');
        expect(values[1][4], "'=1+2");
        expect(values.any((row) => row[4] == 'සරත්, "B"\n1'), isTrue);
        if (phone) {
          expect(values.any((row) => row[5] == "'+94 71 1234567"), isTrue);
          expect(values[1][5], '0123456789');
        }
      }
      expect(safeText('  @risk'), "'  @risk");
    },
  );
  test('T12 T13 restore round trip, rejected files and rollback', () async {
    final l = (await db.load(a, dec)).lessons.first;
    await db.mark(a, l['id'], [sid], 'attendance', 'present');
    await db.payment(a, sid, dec, 'paid');
    final text = await db.backup();
    final snapshot = await Snapshot.parse(text);
    final fresh = Store(null, clock: clock);
    await fresh.restore(snapshot);
    expect(await fresh.backup(), text);
    await fresh.close();
    for (final bad in [
      '{',
      '{}',
      text.replaceFirst('"schema":1', '"schema":2'),
      jsonEncode({
        ...jsonDecode(text) as RowData,
        'classes': [
          ...snapshot.data['classes']!,
          snapshot.data['classes']!.first,
        ],
      }),
      jsonEncode({
        ...jsonDecode(text) as RowData,
        'weekly_marks': [
          {...snapshot.data['weekly_marks']!.first, 'class_id': b},
        ],
      }),
    ]) {
      await expectLater(Snapshot.parse(bad), throwsA(anything));
      expect(await db.backup(), text);
    }
    await db.saveClass('Keep me', start);
    final before = await db.backup();
    await db.customStatement(
      "CREATE TRIGGER fail BEFORE INSERT ON sessions BEGIN SELECT RAISE(ABORT,'disk'); END",
    );
    await expectLater(db.restore(snapshot), throwsA(anything));
    expect(await db.backup(), before);
  });
  test('T15 future preview, missing filter and advance fee', () async {
    await db.close();
    db = Store(file, clock: () => DateTime(2026, 12, 24));
    final r = await db.load(a, dec);
    expect(r.selected(db.today, null)!['actual_date'], '2026-12-22');
    for (final l in r.active.take(4)) {
      await db.mark(a, l['id'], [sid], 'attendance', 'present');
      await db.mark(a, l['id'], [sid], 'homework', 'complete');
    }
    expect(
      (await db.load(a, dec)).missing(r.students.first, db.today),
      isFalse,
    );
    await expectLater(
      db.mark(a, r.active.last['id'], [sid], 'attendance', 'present'),
      throwsA('future'),
    );
    await db.payment(a, sid, jan, 'paid');
    expect((await db.load(a, jan)).fees[sid], 'paid');
  });
}
