import 'package:class_register/main.dart';
import 'package:class_register/data/db.dart';
import 'package:class_register/files.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Store db;
  setUp(() {
    db = Store(null, clock: () => DateTime(2026, 12, 24));
  });
  tearDown(() async => db.close());
  testWidgets('First launch and teacher setup', (tester) async {
    await tester.pumpWidget(App(store: db));
    await tester.pumpAndSettle();
    expect(find.text('පන්තියක් සාදන්න'), findsOneWidget);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create class'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'Grade7_Class_1');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grade7_Class_1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add student'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Student A');
    await tester.enterText(find.byType(TextFormField).last, '071 234 5678');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Student A'), findsOneWidget);
    await tester.tap(find.text('Attendance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Homework'));
    await tester.tap(find.text('Homework'));
    await tester.pumpAndSettle();
    final rows = await db.rows('SELECT * FROM weekly_marks');
    expect(rows.single['attendance'], 'present');
    expect(rows.single['homework'], 'incomplete');
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Correct a lesson, collect a fee and export the full class', (
    tester,
  ) async {
    await db.setLanguage('en');
    const start = '2026-12-01';
    final id = await db.saveClass('Grade7_Class_1', start);
    final other = await db.saveClass('Grade7_Class_2', start);
    final student = await db.student(id, 'Student A', '0123456789', start);
    await db.student(id, 'Student B', '0123456789', start);
    await db.student(other, 'Student A', '0123456789', start);
    MethodCall? sent;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(Files.channel, (call) async {
          sent = call;
          return true;
        });
    await tester.pumpWidget(App(store: db));
    await tester.pumpAndSettle();
    Future<void> tap(String text) async {
      final target = find.text(text).last;
      if (find.text(text).evaluate().isEmpty) {
        await tester.drag(find.byType(ListView).last, const Offset(0, -420));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap('Grade7_Class_1');
    await tester.tap(find.text('Fee').first);
    await tester.pumpAndSettle();
    // Correct a mark with the spelled-out choices.
    await tap('Student A');
    await tap('Absent');
    await tap('Present');
    await tap('Incomplete');
    await tap('Close');
    final r = await db.load(id, '2026-12');
    expect(r.fees[student], 'paid');
    expect(r.weekly.values.single['attendance'], 'present');
    expect(r.weekly.values.single['homework'], 'incomplete');
    expect((await db.load(other, '2026-12')).weekly, isEmpty);
    await tester.tap(find.byTooltip('Export'));
    await tester.pumpAndSettle();
    await tap('Monthly report');
    await tap('Save to Files');
    expect(sent!.method, 'save');
    final csv = sent!.arguments['content'] as String;
    expect(csv, contains('Student A,paid'));
    expect(csv, contains('present,incomplete'));
    expect(csv, contains('Student B,unmarked'));
    expect(csv, isNot(contains('0123456789')));
    await tester.pumpWidget(const SizedBox());
  });
  for (final lang in ['en', 'si']) {
    for (final scale in [1.0, 1.8]) {
      testWidgets('T14 375pt · $lang at $scale with 200 students', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(375, 812);
        tester.view.devicePixelRatio = 1;
        final platform = tester.binding.platformDispatcher;
        platform.textScaleFactorTestValue = scale;
        platform.platformBrightnessTestValue = scale > 1
            ? Brightness.dark
            : Brightness.light;
        addTearDown(() {
          tester.view.reset();
          platform.clearAllTestValues();
        });
        await db.setLanguage(lang);
        const start = '2026-12-01';
        final id = await db.saveClass('Grade7_Class_1', start);
        await db.transaction(() async {
          for (int i = 0; i < 200; i++) {
            await db.student(
              id,
              'Student ${i.toString().padLeft(3, '0')}',
              '0712345678',
              start,
            );
          }
        });
        await tester.pumpWidget(App(store: db));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Grade7_Class_1'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.enterText(find.byType(TextFormField), '199');
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView).last, const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(find.text('Student 199'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
  group('Reported problems', () {
    late String id;
    Future<void> open(
      WidgetTester tester, {
      String joined = '2026-12-01',
    }) async {
      await db.setLanguage('en');
      id = await db.saveClass('Tuesday', '2026-12-01');
      await db.student(id, 'Student A', '0123456789', joined);
      await tester.pumpWidget(App(store: db));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tuesday'));
      await tester.pumpAndSettle();
    }

    testWidgets('A notification closes by itself', (tester) async {
      await open(tester);
      await tester.tap(find.textContaining('Mark rest present'));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
    testWidgets('A notification can be closed by hand', (tester) async {
      await open(tester);
      await tester.tap(find.textContaining('Mark rest present'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.byType(IconButton),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
    testWidgets('Language changes from inside a class and is kept', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('සිංහල'));
      await tester.pumpAndSettle();
      expect(find.text('පැමිණීම'), findsOneWidget);
      expect(await db.language, 'si');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
    testWidgets('Taps cycle a mark, undo restores it', (tester) async {
      await open(tester);
      Future<Object?> value() async => (await db.load(
        id,
        '2026-12',
      )).weekly.values.firstOrNull?['attendance'];
      final tile = find.text('Attendance');
      for (final expected in ['present', 'absent', null, 'present']) {
        await tester.tap(tile);
        await tester.pumpAndSettle();
        expect(await value(), expected);
      }
      await tester.tap(find.byTooltip('Undo'));
      await tester.pumpAndSettle();
      expect(await value(), null);
      expect(find.byTooltip('Undo'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
    testWidgets('Late joiners can be included in an earlier week', (
      tester,
    ) async {
      await open(tester, joined: '2026-12-24');
      expect(find.text('Attendance'), findsNothing);
      await tester.tap(find.text('Include'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Attendance'));
      await tester.pumpAndSettle();
      final r = await db.load(id, '2026-12');
      expect(r.weekly.values.single['attendance'], 'present');
      await tester.pumpWidget(const SizedBox());
    });
    testWidgets('A coming class can be held today and still backs up', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('29'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Class was held today'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Attendance'));
      await tester.pumpAndSettle();
      final r = await db.load(id, '2026-12');
      expect(r.weekly.length, 1);
      expect(r.lessons.last['actual_date'], '2026-12-24');
      final saved = await tester.runAsync(
        () async => Snapshot.parse(
          await db.backup(),
          clock: () => DateTime(2026, 12, 24),
        ),
      );
      expect(saved!.data['weekly_marks']!.length, 1);
      await tester.pumpWidget(const SizedBox());
    });
  });
  test('T11 cancel document picker returns false', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          Files.channel,
          (MethodCall call) async => null,
        );
    expect(await Files.send('test.csv', 'test', false), isFalse);
  });
}
