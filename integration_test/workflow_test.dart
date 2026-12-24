import 'dart:io';

import 'package:class_register/main.dart';
import 'package:class_register/data/db.dart';
import 'package:class_register/data/report.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Offline teacher workflow and relaunch in an isolated database', (
    tester,
  ) async {
    final directory = await Directory.systemTemp.createTemp('teacher_test');
    final file = File('${directory.path}/test.db');
    Store open() => Store(file, clock: () => DateTime(2026, 12, 24));
    var db = open();
    addTearDown(() async {
      await db.close();
      await directory.delete(recursive: true);
    });
    await db.setLanguage('en');
    const start = '2026-12-01';
    final a = await db.saveClass('Grade7_Class_1', start);
    final b = await db.saveClass('Grade7_Class_2', start);
    await db.student(a, 'Student A', '0712345678', start);
    await db.student(b, 'Student A', '0712345678', start);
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
    await tap('Fee');
    await tap('Attendance');
    await tap('Homework');
    await tap('Homework');
    await tester.pumpWidget(const SizedBox());
    await db.close();
    db = open();
    final data = await db.load(a, '2026-12');
    expect(data.fees.values.single, 'paid');
    expect(data.weekly.values.single['attendance'], 'present');
    expect(data.weekly.values.single['homework'], 'incomplete');
    final output = File('${directory.path}/test.csv');
    await output.writeAsString(report(data));
    expect(await output.readAsString(), contains('present,incomplete'));
    final other = await db.load(b, '2026-12');
    expect(other.weekly, isEmpty);
    expect(other.fees, isEmpty);
  });
}
