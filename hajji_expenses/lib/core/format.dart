/// Money and date helpers for Iraq.
///
/// * Amounts are whole Iraqi dinars stored as integers (no fractions).
/// * Timestamps are stored in UTC and shown in Baghdad time. Iraq has used a
///   fixed UTC+03:00 offset with no daylight saving since 2008, so the offset
///   is applied directly instead of depending on the device time-zone setting.
library;

const baghdadOffset = Duration(hours: 3);

/// Converts a UTC instant to Baghdad wall-clock time.
DateTime toBaghdad(DateTime utc) => utc.toUtc().add(baghdadOffset);

String _two(int v) => v.toString().padLeft(2, '0');

/// Calendar date (YYYY-MM-DD) in Baghdad for a UTC instant.
String calendarDate(DateTime utc) {
  final b = toBaghdad(utc);
  return '${b.year}-${_two(b.month)}-${_two(b.day)}';
}

/// Working day (YYYY-MM-DD) an instant belongs to. Restaurants work past
/// midnight, so a day starts at [startHour] (e.g. 6 = 06:00 Baghdad): an
/// expense at 01:30 still counts for the previous evening's working day.
String businessDate(DateTime utc, {int startHour = 0}) =>
    calendarDate(utc.subtract(Duration(hours: startHour.clamp(0, 12))));

/// Arabic label for a day-start hour: 0 → "12 منتصف الليل", 6 → "6 صباحاً".
String dayStartLabel(int h) => h == 0 ? '12 منتصف الليل' : (h < 5 ? '$h بعد منتصف الليل' : '$h صباحاً');

/// Shifts a YYYY-MM-DD date by [days].
String addDays(String ymd, int days) {
  final d = DateTime.utc(
    int.parse(ymd.substring(0, 4)),
    int.parse(ymd.substring(5, 7)),
    int.parse(ymd.substring(8, 10)),
  );
  final n = d.add(Duration(days: days));
  return '${n.year}-${_two(n.month)}-${_two(n.day)}';
}

/// First day of the month of [ymd].
String monthStart(String ymd) => '${ymd.substring(0, 8)}01';

/// Last day of the month of [ymd].
String monthEnd(String ymd) {
  final y = int.parse(ymd.substring(0, 4)), m = int.parse(ymd.substring(5, 7));
  final last = DateTime.utc(y, m + 1, 0);
  return '${last.year}-${_two(last.month)}-${_two(last.day)}';
}

/// Saturday-based week start (the common working week in Iraq).
String weekStart(String ymd) {
  final d = DateTime.utc(
    int.parse(ymd.substring(0, 4)),
    int.parse(ymd.substring(5, 7)),
    int.parse(ymd.substring(8, 10)),
  );
  final back = (d.weekday - DateTime.saturday) % 7;
  return addDays(ymd, -back);
}

/// "15,000" — Western digits with comma thousands, as printed on Iraqi
/// receipts and bank documents.
String groupDigits(int amount) {
  final neg = amount < 0;
  final s = amount.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return '${neg ? '-' : ''}$b';
}

/// Currency display options (configurable in settings).
enum CurrencyStyle {
  short('د.ع'),
  word('دينار'),
  code('IQD');

  final String symbol;
  const CurrencyStyle(this.symbol);
}

CurrencyStyle currencyStyle = CurrencyStyle.short;

String money(int amount, {bool symbol = true}) =>
    symbol ? '${groupDigits(amount)} ${currencyStyle.symbol}' : groupDigits(amount);

/// "2026-12-20" from a UTC ISO timestamp, in Baghdad time.
String displayDate(String utcIso) => calendarDate(DateTime.parse(utcIso));

/// "03:45 م" — 12-hour Arabic time, in Baghdad.
String displayTime(String utcIso) {
  final b = toBaghdad(DateTime.parse(utcIso));
  final h = b.hour % 12 == 0 ? 12 : b.hour % 12;
  return '${_two(h)}:${_two(b.minute)} ${b.hour < 12 ? 'ص' : 'م'}';
}

const arabicWeekdays = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];

String weekdayName(String ymd) {
  final d = DateTime.utc(
    int.parse(ymd.substring(0, 4)),
    int.parse(ymd.substring(5, 7)),
    int.parse(ymd.substring(8, 10)),
  );
  return arabicWeekdays[d.weekday - 1];
}

/// Parses user-typed amounts: Arabic-Indic digits, commas and spaces allowed.
int? parseAmount(String? input) {
  if (input == null) return null;
  const ar = '٠١٢٣٤٥٦٧٨٩', fa = '۰۱۲۳۴۵۶۷۸۹';
  final b = StringBuffer();
  for (final ch in input.trim().split('')) {
    final i = ar.indexOf(ch), j = fa.indexOf(ch);
    if (i >= 0) {
      b.write(i);
    } else if (j >= 0) {
      b.write(j);
    } else if (ch != ',' && ch != '،' && ch != ' ' && ch != '٬') {
      b.write(ch);
    }
  }
  final s = b.toString();
  if (s.isEmpty || !RegExp(r'^\d+$').hasMatch(s)) return null;
  return int.tryParse(s);
}
