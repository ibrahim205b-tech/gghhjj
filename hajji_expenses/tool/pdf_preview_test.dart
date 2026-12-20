// Writes sample PDFs for visual review: OUT=/path flutter test tool/pdf_preview_test.dart
import 'dart:io';

import 'package:expenses/platform/pdf_documents.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('write samples', () async {
    final out = Platform.environment['OUT']!;
    final f = await setup(now: baghdad(2026, 12, 20, 13, 15));
    final e = await f.s.expenses.registerCategory(requestId: 'a', categoryId: 'cat_chicken', amount: 45000, notes: '5 دجاجات');
    await f.s.expenses.registerCategory(requestId: 'b', categoryId: 'cat_workers', amount: 60000);
    await f.s.expenses.registerCustom(requestId: 'c', title: 'كيس فحم', amount: 9000);
    await f.s.sales.setSales('2026-12-20', 850000);
    File('$out/receipt80.pdf').writeAsBytesSync(await PdfDocuments.receipt(e, restaurant: 'مطعم الحجي', paper: PaperSize.roll80));
    final stats = await f.s.reports.stats('2026-12-20', '2026-12-20');
    File('$out/daily.pdf').writeAsBytesSync(await PdfDocuments.report(
        restaurant: 'مطعم الحجي', title: 'تقرير المصروفات اليومي', from: '2026-12-20', to: '2026-12-20', stats: stats,
        expenses: await f.s.reports.expenses('2026-12-20', '2026-12-20'), day: await f.s.sales.day('2026-12-20')));
  });
}
