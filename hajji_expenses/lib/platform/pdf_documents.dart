import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/format.dart';
import '../domain/models.dart';

enum PaperSize {
  roll58('حراري 58 مم'),
  roll80('حراري 80 مم'),
  a4('A4');

  final String label;
  const PaperSize(this.label);

  bool get isRoll => this != PaperSize.a4;

  PdfPageFormat get format => switch (this) {
    PaperSize.roll58 => const PdfPageFormat(58 * PdfPageFormat.mm, double.infinity, marginAll: 2 * PdfPageFormat.mm),
    PaperSize.roll80 => const PdfPageFormat(80 * PdfPageFormat.mm, double.infinity, marginAll: 3 * PdfPageFormat.mm),
    PaperSize.a4 => PdfPageFormat.a4.copyWith(marginLeft: 28, marginRight: 28, marginTop: 28, marginBottom: 28),
  };
}

/// Arabic right-to-left PDF documents with embedded fonts, so text prints
/// correctly on any printer or viewer.
class PdfDocuments {
  static pw.ThemeData? _theme;

  static Future<pw.ThemeData> theme() async {
    if (_theme != null) return _theme!;
    Future<pw.Font> f(String n) async => pw.Font.ttf(await rootBundle.load('assets/fonts/$n'));
    // Naskh shapes Arabic reliably in the PDF engine; Noto Sans covers Latin.
    _theme = pw.ThemeData.withFont(
      base: await f('NotoNaskhArabic-Regular.ttf'),
      bold: await f('NotoNaskhArabic-Bold.ttf'),
      fontFallback: [await f('NotoSans-Regular.ttf'), await f('NotoSans-Bold.ttf')],
    );
    return _theme!;
  }

  static final _arabic = RegExp('[\u0600-\u06FF]');
  static final _ltrToken = RegExp(r'[A-Za-z]|^\(?\d{2,4}[-/:.]\d');

  /// Text that may mix Arabic with Latin codes/dates. The PDF engine reverses
  /// Latin runs inside Arabic text, so mixed strings are split into
  /// direction runs rendered as separate widgets.
  static pw.Widget txt(String s, {pw.TextStyle? style, pw.TextAlign? align}) {
    if (!_arabic.hasMatch(s)) return pw.Text(s, style: style, textAlign: align, textDirection: pw.TextDirection.ltr);
    final tokens = s.split(' ');
    if (!tokens.any(_ltrToken.hasMatch)) {
      return pw.Text(s, style: style, textAlign: align, textDirection: pw.TextDirection.rtl);
    }
    final runs = <(bool, String)>[];
    for (final t in tokens) {
      final ltr = _ltrToken.hasMatch(t) && !_arabic.hasMatch(t);
      if (runs.isNotEmpty && runs.last.$1 == ltr) {
        runs[runs.length - 1] = (ltr, '${runs.last.$2} $t');
      } else {
        runs.add((ltr, t));
      }
    }
    return pw.Wrap(
      spacing: 3,
      children: [
        for (final (ltr, run) in runs)
          if (run.trim().isNotEmpty)
            pw.Text(run.trim(), style: style, textDirection: ltr ? pw.TextDirection.ltr : pw.TextDirection.rtl),
      ],
    );
  }

  static pw.Widget _kv(String k, String v, double size, {bool bold = false}) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Text(k, style: pw.TextStyle(fontSize: size)),
        ),
        pw.SizedBox(width: 6),
        pw.Flexible(
          child: txt(
            v,
            style: pw.TextStyle(fontSize: size, fontWeight: bold ? pw.FontWeight.bold : null),
          ),
        ),
      ],
    ),
  );

  /// Table with right-to-left column order and per-cell text direction.
  static pw.Widget _table(List<String> headers, List<List<String>> rows, double size) {
    pw.Widget cell(String v, {bool head = false}) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      child: txt(
        v,
        style: pw.TextStyle(fontSize: size, fontWeight: head ? pw.FontWeight.bold : null),
      ),
    );
    return pw.Table(
      border: pw.TableBorder.all(width: 0.5, color: PdfColors.grey600),
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFE8EBF2)),
          children: [for (final h in headers.reversed) cell(h, head: true)],
        ),
        for (final r in rows) pw.TableRow(children: [for (final c in r.reversed) cell(c)]),
      ],
    );
  }

  static Future<Uint8List> receipt(Expense e, {required String restaurant, required PaperSize paper}) async {
    final doc = pw.Document(theme: await theme(), title: 'وصل ${e.receiptNo}');
    final size = paper == PaperSize.roll58 ? 8.5 : 10.0;
    doc.addPage(
      pw.Page(
        pageFormat: paper == PaperSize.a4 ? PdfPageFormat.a5 : paper.format,
        textDirection: pw.TextDirection.rtl,
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Text(
              restaurant,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: size + 5, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              e.isCancelled ? 'إشعار إلغاء صرفية' : 'وصل صرف',
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: size + 1),
            ),
            pw.Divider(thickness: 0.6),
            _kv('رقم الوصل', '${e.receiptNo}', size),
            _kv('نوع الصرف', e.title, size),
            if (e.categoryName != null && e.categoryName != e.title) _kv('الفئة', e.categoryName!, size),
            _kv('التاريخ', displayDate(e.createdAt), size),
            _kv('الوقت', displayTime(e.createdAt), size),
            _kv('المسجل', e.createdByName, size),
            if (e.notes != null) _kv('ملاحظات', e.notes!, size),
            pw.Divider(thickness: 0.6),
            _kv('المبلغ', '${groupDigits(e.amount)} دينار عراقي', size + 2, bold: true),
            if (e.isCancelled) _kv('الحالة', 'ملغاة${e.cancelReason != null ? ' — ${e.cancelReason}' : ''}', size),
            pw.SizedBox(height: 6),
            pw.Text(
              'صرفيات الحجي',
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: size - 1),
            ),
          ],
        ),
      ),
    );
    return doc.save();
  }

  /// Daily or period report on A4 (or a short version on a receipt roll).
  static Future<Uint8List> report({
    required String restaurant,
    required String title,
    required String from,
    required String to,
    required ExpenseStats stats,
    required List<Expense> expenses,
    DayBalance? day,
    PaperSize paper = PaperSize.a4,
  }) async {
    final doc = pw.Document(theme: await theme(), title: title);
    final roll = paper.isRoll;
    final size = roll ? 8.5 : 10.0;
    final range = from == to ? '${weekdayName(from)} $from' : '$from ← $to';
    doc.addPage(
      pw.MultiPage(
        pageFormat: paper.format,
        textDirection: pw.TextDirection.rtl,
        footer: roll
            ? null
            : (c) =>
                  txt('صرفيات الحجي — صفحة ${c.pageNumber} من ${c.pagesCount}', style: const pw.TextStyle(fontSize: 8)),
        build: (_) => [
          pw.Text(
            restaurant,
            style: pw.TextStyle(fontSize: size + 6, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(title, style: pw.TextStyle(fontSize: size + 2)),
          txt(range, style: pw.TextStyle(fontSize: size)),
          pw.SizedBox(height: 8),
          if (day != null) ...[
            _kv('المبيعات', day.salesEntered ? '${groupDigits(day.sales)} د.ع' : 'لم تُسجل', size),
            _kv('المصروفات', '${groupDigits(day.expenses)} د.ع', size),
            _kv('الرصيد المتبقي التقديري', '${groupDigits(day.remaining)} د.ع', size, bold: true),
            if (day.expenseRatio != null)
              _kv('نسبة المصروفات من المبيعات', '${day.expenseRatio!.toStringAsFixed(1)}%', size),
            if (day.locked) _kv('حالة اليوم', 'مُقفل ومراجَع', size),
            pw.SizedBox(height: 6),
          ],
          _kv('إجمالي المصروفات', '${groupDigits(stats.total)} د.ع', size, bold: true),
          _kv('عدد العمليات', '${stats.count}', size),
          _kv('متوسط الصرفية', '${groupDigits(stats.average)} د.ع', size),
          if (stats.highest != null) _kv('أعلى صرفية', '${groupDigits(stats.highest!)} د.ع', size),
          if (stats.lowest != null) _kv('أقل صرفية', '${groupDigits(stats.lowest!)} د.ع', size),
          pw.SizedBox(height: 8),
          if (stats.byCategory.isNotEmpty) ...[
            pw.Text(
              'حسب الفئة',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: size + 1),
            ),
            pw.SizedBox(height: 4),
            _table(
              ['الفئة', 'العدد', 'المبلغ', 'النسبة'],
              [
                for (final c in stats.byCategory)
                  [
                    c.name,
                    '${c.count}',
                    groupDigits(c.total),
                    stats.total == 0 ? '' : '${(c.total * 100 / stats.total).toStringAsFixed(1)}%',
                  ],
              ],
              size - 0.5,
            ),
            pw.SizedBox(height: 10),
          ],
          if (!roll && expenses.isNotEmpty) ...[
            pw.Text(
              'تفاصيل العمليات',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: size + 1),
            ),
            pw.SizedBox(height: 4),
            _table(
              ['رقم', 'التاريخ', 'الوقت', 'نوع الصرف', 'المبلغ', 'المسجل', 'ملاحظات'],
              [
                for (final e in expenses)
                  [
                    '${e.receiptNo}',
                    displayDate(e.createdAt),
                    displayTime(e.createdAt),
                    e.title,
                    groupDigits(e.amount),
                    e.createdByName,
                    e.notes ?? '',
                  ],
              ],
              size - 1,
            ),
          ],
          if (day != null) ...[
            pw.SizedBox(height: 10),
            pw.Text(
              'ملاحظة: الرصيد المتبقي تقديري = المبيعات − المصروفات، وليس صافي ربح محاسبي مدقق.',
              style: pw.TextStyle(fontSize: size - 1.5),
            ),
          ],
        ],
      ),
    );
    return doc.save();
  }

  /// One-line test page for printer setup.
  static Future<Uint8List> testPage(String restaurant, PaperSize paper) async {
    final doc = pw.Document(theme: await theme());
    doc.addPage(
      pw.Page(
        pageFormat: paper == PaperSize.a4 ? PdfPageFormat.a5 : paper.format,
        textDirection: pw.TextDirection.rtl,
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Text(
              restaurant,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text('صفحة اختبار الطابعة', textAlign: pw.TextAlign.center),
            pw.Divider(),
            _kv('المقاس', paper.label, 10),
            _kv('مبلغ تجريبي', '${groupDigits(125000)} دينار', 10, bold: true),
            pw.Text('إذا ظهر النص العربي واضحاً ومتصلاً فالطابعة جاهزة.', style: const pw.TextStyle(fontSize: 9)),
          ],
        ),
      ),
    );
    return doc.save();
  }
}
