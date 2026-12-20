import 'dart:typed_data';

import 'package:expenses/app.dart';
import 'package:expenses/core/clock.dart';
import 'package:expenses/core/errors.dart';
import 'package:expenses/domain/services/app_services.dart';
import 'package:expenses/platform/pdf_documents.dart';
import 'package:expenses/platform/printing/escpos.dart';
import 'package:expenses/platform/printing/printers.dart';
import 'package:expenses/presentation/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

Future<void> settle(WidgetTester t, [int rounds = 10]) async {
  for (var i = 0; i < rounds; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<AppServices> pumpApp(WidgetTester t, {bool setUp = true, Size size = const Size(412, 915)}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  final services = (await t.runAsync(() async {
    if (setUp) {
      final f = await setup(now: baghdad(2026, 12, 20, 12));
      f.s.auth.lock();
      return f.s;
    }
    final clock = FixedClock(baghdad(2026, 12, 20, 12));
    return AppServices(await memoryDb(clock.nowUtc().toIso8601String()), clock: clock, hasher: fastHasher);
  }))!;
  bootState = AppState(
    services: services,
    user: null,
    settings: (await t.runAsync(services.settings.load))!,
    setUp: setUp,
    version: 0,
    printer: const PrinterConfig(),
  );
  await t.pumpWidget(const ProviderScope(child: AlHajjiApp()));
  await settle(t);
  return services;
}

Future<void> enterPin(WidgetTester t, String pin) async {
  for (final d in pin.split('')) {
    await t.tap(find.text(d).last);
    await t.pump();
  }
  await t.tap(find.byIcon(Icons.login_rounded));
  await settle(t, 14);
}

void main() {
  testWidgets('first run: create admin, land on dashboard with the six categories', (t) async {
    await pumpApp(t, setUp: false);
    expect(find.text('الإعداد الأول — حساب المدير'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextFormField, 'اسم المدير'), 'الحجي');
    await t.enterText(find.widgetWithText(TextFormField, 'رمز PIN (4–6 أرقام)'), '2580');
    await t.enterText(find.widgetWithText(TextFormField, 'تأكيد الرمز'), '2580');
    await t.tap(find.text('بدء الاستخدام'));
    await settle(t, 20);
    expect(find.text('مطعم الحجي'), findsWidgets);
    for (final c in ['يوميات العمال', 'صمون حجري', 'صمون كهربائي', 'غاز', 'لحم', 'دجاج']) {
      expect(find.text(c), findsOneWidget, reason: c);
    }
    expect(Directionality.of(t.element(find.text('غاز'))), TextDirection.rtl);
    expect(t.takeException(), isNull);
  });

  testWidgets('wrong PIN shows Arabic error; right PIN unlocks', (t) async {
    await pumpApp(t);
    await enterPin(t, '9999');
    expect(find.textContaining('رمز PIN غير صحيح'), findsOneWidget);
    await enterPin(t, adminPin);
    expect(find.text('تسجيل سريع'), findsOneWidget);
  });

  testWidgets('register an expense from a category button; dashboard updates immediately', (t) async {
    final s = await pumpApp(t);
    await enterPin(t, adminPin);
    expect(find.text('0 د.ع'), findsWidgets);
    await t.tap(find.text('غاز'));
    await settle(t);
    await t.enterText(find.widgetWithText(TextField, 'المبلغ'), '25000');
    await t.pump();
    expect(find.text('25,000'), findsWidgets, reason: 'live thousands separator');
    await t.tap(find.text('حفظ الصرفية'));
    await settle(t, 16);
    expect(find.text('تم حفظ الصرفية'), findsOneWidget);
    expect(find.text('واتساب'), findsWidgets);
    expect(find.text('طباعة'), findsWidgets);
    await t.tap(find.text('تم'));
    await settle(t, 12);
    expect(find.text('25,000 د.ع'), findsWidgets);
    final rows = (await t.runAsync(() => s.db.query('expenses')))!;
    expect(rows.single['amount'], 25000);
    expect(t.takeException(), isNull);
  });

  testWidgets('empty amount is rejected with an Arabic message and nothing is saved', (t) async {
    final s = await pumpApp(t);
    await enterPin(t, adminPin);
    await t.tap(find.text('لحم'));
    await settle(t);
    await t.tap(find.text('حفظ الصرفية'));
    await settle(t);
    expect(find.text('أدخل المبلغ.'), findsOneWidget);
    expect((await t.runAsync(() => s.db.query('expenses')))!, isEmpty);
  });

  for (final (label, size) in [('phone', const Size(412, 915)), ('tablet', const Size(1280, 800))]) {
    testWidgets('every tab opens without errors on $label', (t) async {
      await pumpApp(t, size: size);
      await enterPin(t, adminPin);
      for (final tab in ['السجل', 'التقارير', 'المبيعات', 'الإعدادات', 'الرئيسية']) {
        await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(tab)));
        await settle(t);
        expect(t.takeException(), isNull, reason: '$tab @ $label');
        expect(find.text('تعذر تحميل البيانات'), findsNothing, reason: tab);
      }
    });
  }

  testWidgets('workers: تسليم once per shift, تصفير الوردية brings the buttons back', (t) async {
    final s = await pumpApp(t);
    await t.runAsync(() async {
      await s.auth.login((await s.auth.loginChoices()).first.id, adminPin);
      await s.wages.addWorker('علي', 25000);
      await s.wages.addWorker('حسن', 20000);
      s.auth.lock();
    });
    await enterPin(t, adminPin);
    await t.tap(find.text('يوميات العمال'));
    await settle(t);
    expect(find.text('تسليم'), findsNWidgets(2));
    await t.tap(find.text('تسليم').first);
    await settle(t);
    await t.tap(find.widgetWithText(FilledButton, 'تسليم').last); // confirm dialog
    await settle(t, 14);
    expect(find.text('تم التسليم'), findsOneWidget);
    expect(find.text('تسليم'), findsOneWidget, reason: 'only the unpaid worker keeps the button');
    final rows = (await t.runAsync(() => s.db.query('expenses')))!;
    expect(rows.single['amount'], 25000);

    await t.scrollUntilVisible(find.text('تصفير الوردية الحالية'), 200);
    await t.tap(find.text('تصفير الوردية الحالية'));
    await settle(t);
    await t.tap(find.widgetWithText(FilledButton, 'تصفير'));
    await settle(t, 14);
    expect(find.text('تسليم'), findsNWidgets(2), reason: 'new shift: everyone can be paid again');
    expect(t.takeException(), isNull);
  });

  group('printing', () {
    test('ESC/POS raster and column encodings', () {
      final rgba = Uint8List(8 * 4);
      for (var i = 0; i < 8; i++) {
        final v = i == 0 ? 0 : 255;
        rgba.setAll(i * 4, [v, v, v, 255]);
      }
      final r = EscPos.raster(rgba, 8, 1);
      expect(r.sublist(0, 8), [0x1D, 0x76, 0x30, 0x00, 1, 0, 1, 0]);
      expect(r.last, 0x80);
      final c = EscPos.column24(rgba, 8, 1);
      expect(c.sublist(0, 3), [0x1B, 0x33, 24]);
      expect(c.sublist(3, 8), [0x1B, 0x2A, 33, 8, 0]);
      expect(c[8], 0x80, reason: 'first column top pixel black');
    });

    test('tall images are split into 255-row bands', () {
      final rgba = Uint8List(8 * 600 * 4)..fillRange(0, 8 * 600 * 4, 255);
      final r = EscPos.raster(rgba, 8, 600);
      var headers = 0;
      for (var i = 0; i + 3 < r.length; i++) {
        if (r[i] == 0x1D && r[i + 1] == 0x76 && r[i + 2] == 0x30) headers++;
      }
      expect(headers, 3);
    });

    test('unavailable printers give clear Arabic errors', () async {
      await expectLater(
        NetworkPrintDriver().printPdf(Uint8List(0), const PrinterConfig(kind: PrinterKind.network)),
        throwsA(isA<AppException>().having((e) => e.message, 'm', contains('IP'))),
      );
      await expectLater(
        BluetoothPrintDriver().printPdf(Uint8List(0), const PrinterConfig(kind: PrinterKind.bluetooth)),
        throwsA(isA<AppException>().having((e) => e.code, 'code', 'NO_PRINTER')),
      );
    });

    test('Arabic receipt and daily report PDFs are produced for every paper size', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final f = await setup(now: baghdad(2026, 12, 20, 13));
      final e = await f.s.expenses.registerCategory(
        requestId: 'p',
        categoryId: 'cat_chicken',
        amount: 45000,
        notes: 'K7 test',
      );
      for (final p in PaperSize.values) {
        final pdf = await PdfDocuments.receipt(e, restaurant: 'مطعم الحجي', paper: p);
        expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
      }
      final stats = await f.s.reports.stats('2026-12-20', '2026-12-20');
      final report = await PdfDocuments.report(
        restaurant: 'مطعم الحجي',
        title: 'تقرير يومي',
        from: '2026-12-20',
        to: '2026-12-20',
        stats: stats,
        expenses: await f.s.reports.expenses('2026-12-20', '2026-12-20'),
        day: await f.s.sales.day('2026-12-20'),
      );
      expect(report.length, greaterThan(3000));
    });
  });
}
