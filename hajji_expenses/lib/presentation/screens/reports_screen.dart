import 'dart:convert';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../domain/models.dart';
import '../../domain/services/messages.dart';
import '../../domain/services/sales_service.dart';
import '../../platform/files.dart';
import '../../platform/pdf_documents.dart';
import '../../platform/printing/printers.dart';
import '../../platform/whatsapp.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});
  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  String? _category;

  String _ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(appProvider);
    final (period, cFrom, cTo) = ref.watch(reportPeriodProvider);
    final today = st.services.sales.today;
    final (from, to) = period == ReportPeriod.custom && cFrom != null ? (cFrom, cTo!) : period.range(today);
    final cats = ref.watch(allCategoriesProvider).value ?? const [];
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final p in ReportPeriod.values) ...[
                ChoiceChip(
                  label: Text(p.label),
                  selected: p == period,
                  selectedColor: BrandColors.goldSoft,
                  onSelected: (_) async {
                    if (p == ReportPeriod.custom) {
                      final r = await showDateRangePicker(
                        context: context,
                        firstDate: DateTime(2024),
                        lastDate: DateTime.now(),
                      );
                      if (r == null) return;
                      ref.read(reportPeriodProvider.notifier).set(p, _ymd(r.start), _ymd(r.end));
                    } else {
                      ref.read(reportPeriodProvider.notifier).set(p);
                    }
                  },
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                from == to ? '${weekdayName(from)} $from' : '$from ← $to',
                style: const TextStyle(fontWeight: FontWeight.w700, color: BrandColors.muted),
              ),
            ),
            DropdownButton<String?>(
              value: _category,
              underline: const SizedBox.shrink(),
              hint: const Text('كل الفئات'),
              items: [
                const DropdownMenuItem(value: null, child: Text('كل الفئات')),
                for (final c in cats) DropdownMenuItem(value: c.id, child: Text(c.name)),
              ],
              onChanged: (v) => setState(() => _category = v),
            ),
          ],
        ),
        FutureBuilder<(ExpenseStats, List<Expense>)>(
          key: ValueKey('$from$to$_category${st.version}'),
          future: (() async => (
            await st.services.reports.stats(from, to, categoryId: _category),
            await st.services.reports.expenses(from, to, categoryId: _category),
          ))(),
          builder: (context, snap) {
            if (snap.hasError) return EmptyView(icon: Icons.error_outline, title: errorText(snap.error!));
            if (!snap.hasData) {
              return const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final (s, list) = snap.data!;
            final title =
                '${period == ReportPeriod.custom ? 'تقرير المصروفات' : 'تقرير مصروفات ${period.label}'}'
                '${_category == null ? '' : ' — ${cats.where((c) => c.id == _category).map((c) => c.name).firstOrNull ?? ''}'}';
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.6,
                  children: [
                    StatTile(
                      label: 'إجمالي المصروفات',
                      value: money(s.total),
                      icon: Icons.summarize_rounded,
                      color: BrandColors.danger,
                    ),
                    StatTile(
                      label: 'عدد العمليات',
                      value: '${s.count}',
                      icon: Icons.receipt_rounded,
                      color: BrandColors.navy,
                    ),
                    StatTile(
                      label: 'متوسط الصرفية',
                      value: money(s.average),
                      icon: Icons.functions_rounded,
                      color: BrandColors.gold,
                    ),
                    StatTile(
                      label: 'أعلى / أقل صرفية',
                      value: s.highest == null ? '—' : groupDigits(s.highest!),
                      hint: s.lowest == null ? null : 'الأقل: ${groupDigits(s.lowest!)}',
                      icon: Icons.unfold_more_rounded,
                      color: BrandColors.success,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      icon: const Icon(Icons.picture_as_pdf_rounded),
                      label: const Text('PDF'),
                      onPressed: () => _pdf(context, title, from, to, s, list, share: true),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.print_rounded),
                      label: const Text('طباعة'),
                      onPressed: () => _pdf(context, title, from, to, s, list, share: false),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.table_view_rounded),
                      label: const Text('CSV'),
                      onPressed: () => guard(context, () async {
                        final f = await AppFiles.writeExport(
                          'expenses-$from-$to',
                          'csv',
                          utf8.encode(Messages.csv(list)),
                        );
                        await AppFiles.share(f, text: title);
                      }),
                    ),
                    if (from == to)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.chat_rounded, color: Color(0xFF1FA855)),
                        label: const Text('ملخص واتساب'),
                        onPressed: () => guard(context, () async {
                          final day = await st.services.sales.day(from);
                          await WhatsAppShare.send(
                            Messages.dailySummary(st.settings.restaurantName, day, s),
                            phone: st.settings.whatsappNumber,
                            preferBusiness: st.settings.whatsappBusiness,
                          );
                        }),
                      ),
                  ],
                ),
                if (s.byDay.length > 1) ...[
                  const SectionTitle('المبيعات والمصروفات حسب اليوم'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 14, 14, 8),
                      child: DayChart(days: s.byDay),
                    ),
                  ),
                ],
                const SectionTitle('توزيع المصروفات حسب الفئة'),
                if (s.byCategory.isEmpty)
                  const Card(
                    child: EmptyView(icon: Icons.pie_chart_outline, title: 'لا توجد مصروفات في هذه الفترة'),
                  )
                else
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [for (final c in s.byCategory) _CategoryBar(c: c, total: s.total)],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Future<void> _pdf(
    BuildContext context,
    String title,
    String from,
    String to,
    ExpenseStats s,
    List<Expense> list, {
    required bool share,
  }) async {
    final st = ref.read(appProvider);
    await guard(context, () async {
      final day = from == to ? await st.services.sales.day(from) : null;
      final paper = share || st.printer.kind == PrinterKind.system ? PaperSize.a4 : st.printer.paper;
      final pdf = await PdfDocuments.report(
        restaurant: st.settings.restaurantName,
        title: title,
        from: from,
        to: to,
        stats: s,
        expenses: list,
        day: day,
        paper: paper,
      );
      if (share) {
        final f = await AppFiles.writeExport('report-$from-$to', 'pdf', pdf);
        await AppFiles.share(f, text: title);
      } else {
        await driverFor(st.printer.kind).printPdf(pdf, st.printer, name: 'report-$from-$to');
      }
    });
  }
}

class _CategoryBar extends StatelessWidget {
  final CategoryTotal c;
  final int total;
  const _CategoryBar({required this.c, required this.total});
  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0.0 : c.total / total;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              Text(
                '${money(c.total)} · ${(pct * 100).toStringAsFixed(1)}% · ${c.count} عملية',
                style: const TextStyle(fontSize: 12.5, color: BrandColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 9,
              color: BrandColors.navy,
              backgroundColor: BrandColors.navy.withValues(alpha: 0.08),
            ),
          ),
        ],
      ),
    );
  }
}

/// Daily expenses vs sales. Legend shown, one y-axis, values on touch.
class DayChart extends StatelessWidget {
  final List<DayTotal> days;
  const DayChart({super.key, required this.days});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final cSales = dark ? BrandColors.chartSalesDark : BrandColors.chartSales;
    final cExp = dark ? BrandColors.chartExpensesDark : BrandColors.chartExpenses;
    final maxY = days.fold<int>(0, (m, d) => [m, d.expenses, d.sales].reduce((a, b) => a > b ? a : b));
    if (maxY == 0) {
      return const SizedBox(
        height: 120,
        child: EmptyView(icon: Icons.bar_chart, title: 'لا توجد بيانات'),
      );
    }
    final show = days.length > 31 ? days.sublist(days.length - 31) : days;
    Widget legend(Color c, String t) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 6),
        Text(t, style: const TextStyle(fontSize: 12)),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 8),
          child: Wrap(spacing: 14, children: [legend(cSales, 'المبيعات'), legend(cExp, 'المصروفات')]),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 210,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: BarChart(
              BarChartData(
                maxY: maxY * 1.15,
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 4,
                  getDrawingHorizontalLine: (_) => FlLine(color: Colors.black.withValues(alpha: 0.06), strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 44,
                      interval: maxY / 4,
                      getTitlesWidget: (v, _) => Text(
                        v >= 1e6 ? '${(v / 1e6).toStringAsFixed(1)}M' : '${(v / 1e3).toStringAsFixed(0)}K',
                        style: const TextStyle(fontSize: 10, color: BrandColors.muted),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      getTitlesWidget: (v, _) {
                        final i = v.toInt();
                        if (i < 0 || i >= show.length || (show.length > 10 && i % 3 != 0)) {
                          return const SizedBox.shrink();
                        }
                        return Text(
                          show[i].date.substring(8),
                          style: const TextStyle(fontSize: 10, color: BrandColors.muted),
                        );
                      },
                    ),
                  ),
                ),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => BrandColors.navy,
                    getTooltipItem: (g, _, rod, ri) => BarTooltipItem(
                      '${show[g.x].date}\n${ri == 0 ? 'المبيعات' : 'المصروفات'}: ${groupDigits(rod.toY.round())}',
                      const TextStyle(color: Colors.white, fontSize: 11, fontFamily: 'Tajawal'),
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < show.length; i++)
                    BarChartGroupData(
                      x: i,
                      barsSpace: 2,
                      barRods: [
                        BarChartRodData(
                          toY: show[i].sales.toDouble(),
                          color: cSales,
                          width: show.length > 10 ? 4 : 9,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                        BarChartRodData(
                          toY: show[i].expenses.toDouble(),
                          color: cExp,
                          width: show.length > 10 ? 4 : 9,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
