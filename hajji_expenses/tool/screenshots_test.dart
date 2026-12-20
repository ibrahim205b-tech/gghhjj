// Renders real screenshots with the bundled fonts.
// flutter test tool/screenshots_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/app_test.dart' as app;
import '../test/helpers.dart';

Future<void> _fonts() async {
  final root = Platform.environment['FLUTTER_ROOT']!;
  for (final (family, files) in [
    ('Tajawal', ['assets/fonts/Tajawal-Regular.ttf', 'assets/fonts/Tajawal-Medium.ttf', 'assets/fonts/Tajawal-Bold.ttf', 'assets/fonts/Tajawal-ExtraBold.ttf']),
    ('MaterialIcons', ['$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']),
  ]) {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await l.load();
  }
}

Future<void> shot(WidgetTester t, String name) =>
    expectLater(find.byType(MaterialApp), matchesGoldenFile('../../docs/hajji/screenshots/$name.png'));

void main() {
  setUpAll(_fonts);

  testWidgets('lock', (t) async {
    await app.pumpApp(t);
    await shot(t, '1_lock');
  });

  testWidgets('dashboard_and_entry', (t) async {
    final s = await app.pumpApp(t);
    await t.runAsync(() async {
      await s.auth.login((await s.auth.loginChoices()).first.id, adminPin);
      for (final (id, amount, note) in [
        ('cat_workers', 60000, '3 عمال'), ('cat_stone_bread', 15000, null), ('cat_gas', 25000, 'قنينتين'),
        ('cat_meat', 120000, '10 كغم'), ('cat_chicken', 45000, null),
      ]) {
        await s.expenses.registerCategory(requestId: id, categoryId: id, amount: amount, notes: note);
      }
      await s.sales.setSales('2026-12-20', 850000);
      s.auth.lock();
    });
    await app.enterPin(t, adminPin);
    await shot(t, '2_dashboard');
    await t.drag(find.byType(ListView).first, const Offset(0, -700));
    await app.settle(t);
    await shot(t, '3_dashboard_recent');
    await t.drag(find.byType(ListView).first, const Offset(0, 700));
    await app.settle(t);
    await t.tap(find.text('دجاج'));
    await app.settle(t);
    await t.enterText(find.widgetWithText(TextField, 'المبلغ'), '45000');
    await app.settle(t, 3);
    await shot(t, '4_expense_entry');
  });

  testWidgets('reports', (t) async {
    final s = await app.pumpApp(t);
    await t.runAsync(() async {
      await s.auth.login((await s.auth.loginChoices()).first.id, adminPin);
      for (final (id, amount) in [('cat_workers', 60000), ('cat_meat', 120000), ('cat_gas', 25000), ('cat_chicken', 45000)]) {
        await s.expenses.registerCategory(requestId: id, categoryId: id, amount: amount);
      }
      await s.expenses.registerCustom(requestId: 'x', title: 'كيس فحم', amount: 9000);
      s.auth.lock();
    });
    await app.enterPin(t, adminPin);
    await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('التقارير')));
    await app.settle(t);
    await shot(t, '5_reports');
    await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('المبيعات')));
    await app.settle(t);
    await shot(t, '6_sales');
  });

  testWidgets('wages', (t) async {
    final s = await app.pumpApp(t);
    await t.runAsync(() async {
      await s.auth.login((await s.auth.loginChoices()).first.id, adminPin);
      final ali = await s.wages.addWorker('علي كريم', 25000);
      await s.wages.addWorker('حسن جبار', 20000);
      await s.wages.addWorker('مصطفى عادل', 20000);
      await s.wages.addWorker('أبو زينب (الطباخ)', 35000);
      await s.wages.deliver(ali, requestId: 'w1');
      s.auth.lock();
    });
    await app.enterPin(t, adminPin);
    await t.tap(find.text('يوميات العمال'));
    await app.settle(t);
    await shot(t, '9_wages');
    await t.tap(find.byIcon(Icons.manage_accounts_rounded));
    await app.settle(t);
    await shot(t, '10_workers_settings');
  });
}
