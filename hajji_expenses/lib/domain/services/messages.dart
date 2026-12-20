import '../../core/format.dart';
import '../models.dart';

/// Arabic texts shared through WhatsApp and CSV exports.
class Messages {
  static String expense(Expense e, {String appName = 'صرفيات الحجي'}) {
    final b = StringBuffer()
      ..writeln(appName)
      ..writeln()
      ..writeln(e.isCancelled ? 'تم إلغاء صرفية:' : 'تم تسجيل صرفية جديدة:')
      ..writeln()
      ..writeln('نوع الصرف: ${e.title}')
      ..writeln('المبلغ: ${groupDigits(e.amount)} دينار عراقي')
      ..writeln('التاريخ: ${displayDate(e.createdAt)}')
      ..writeln('الوقت: ${displayTime(e.createdAt)}')
      ..writeln('رقم العملية: ${e.receiptNo}')
      ..writeln('الملاحظات: ${e.notes ?? 'لا توجد'}');
    if (e.createdByName.isNotEmpty) b.writeln('المسجل: ${e.createdByName}');
    if (e.isCancelled && e.cancelReason != null) b.writeln('سبب الإلغاء: ${e.cancelReason}');
    return b.toString().trimRight();
  }

  static String dailySummary(String restaurant, DayBalance d, ExpenseStats s) {
    final b = StringBuffer()
      ..writeln('صرفيات الحجي — $restaurant')
      ..writeln('ملخص يوم ${weekdayName(d.date)} ${d.date}')
      ..writeln()
      ..writeln('المبيعات: ${d.salesEntered ? '${groupDigits(d.sales)} دينار' : 'لم تُسجل'}')
      ..writeln('المصروفات: ${groupDigits(d.expenses)} دينار (${d.expenseCount} عملية)')
      ..writeln('الرصيد المتبقي التقديري: ${groupDigits(d.remaining)} دينار');
    if (d.expenseRatio != null) b.writeln('نسبة المصروفات من المبيعات: ${d.expenseRatio!.toStringAsFixed(1)}%');
    if (s.byCategory.isNotEmpty) {
      b
        ..writeln()
        ..writeln('التفاصيل:');
      for (final c in s.byCategory) {
        b.writeln('• ${c.name}: ${groupDigits(c.total)} (${c.count})');
      }
    }
    b
      ..writeln()
      ..writeln('ملاحظة: الرصيد تقديري (مبيعات − مصروفات) وليس صافي ربح محاسبي.');
    return b.toString().trimRight();
  }

  /// RFC 4180 CSV with UTF-8 BOM so Excel shows Arabic correctly.
  static String csv(List<Expense> list) {
    String esc(Object? v) {
      final s = v?.toString() ?? '';
      return s.contains(RegExp(r'[",\n\r]')) ? '"${s.replaceAll('"', '""')}"' : s;
    }

    final b = StringBuffer('\uFEFF');
    b.writeln(
      ['رقم العملية', 'التاريخ', 'الوقت', 'نوع الصرف', 'الفئة', 'المبلغ', 'الملاحظات', 'المسجل', 'الحالة'].join(','),
    );
    for (final e in list) {
      b.writeln(
        [
          e.receiptNo,
          displayDate(e.createdAt),
          displayTime(e.createdAt),
          e.title,
          e.categoryName ?? '',
          e.amount,
          e.notes ?? '',
          e.createdByName,
          e.isCancelled ? 'ملغاة' : 'فعالة',
        ].map(esc).join(','),
      );
    }
    return b.toString();
  }
}
