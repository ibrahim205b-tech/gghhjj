import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../domain/models.dart';
import '../../domain/services/messages.dart';
import '../../platform/pdf_documents.dart';
import '../../platform/printing/printers.dart';
import '../../platform/whatsapp.dart';
import '../expense_actions.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'expense_details_screen.dart';
import 'wages_screen.dart';

class DashboardScreen extends ConsumerWidget {
  final void Function(int tab) onOpen;
  const DashboardScreen({super.key, required this.onOpen});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dashboardProvider);
    return AsyncView(
      value: data,
      data: (d) => RefreshIndicator(
        onRefresh: () async => ref.read(appProvider.notifier).changed(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
          children: [
            _TodayHeader(d: d),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.6,
              children: [
                StatTile(
                  label: 'مصروفات اليوم',
                  value: money(d.today.expenses),
                  icon: Icons.trending_down_rounded,
                  color: BrandColors.danger,
                ),
                StatTile(
                  label: 'عدد العمليات',
                  value: '${d.today.expenseCount}',
                  icon: Icons.receipt_rounded,
                  color: BrandColors.navy,
                  hint: 'أمس: ${d.yesterday.expenseCount}',
                ),
                StatTile(
                  label: 'مبيعات اليوم',
                  value: d.today.salesEntered ? money(d.today.sales) : 'لم تُسجل',
                  icon: Icons.trending_up_rounded,
                  color: BrandColors.success,
                ),
                StatTile(
                  label: 'الرصيد المتبقي التقديري',
                  value: d.today.salesEntered ? money(d.today.remaining) : '—',
                  icon: Icons.account_balance_wallet_rounded,
                  color: BrandColors.gold,
                  hint: 'مبيعات − مصروفات (ليس ربحاً محاسبياً)',
                ),
              ],
            ),
            SectionTitle(
              'تسجيل سريع',
              trailing: d.today.locked ? const StatusChip('اليوم مُقفل', BrandColors.warning) : null,
            ),
            _QuickGrid(categories: d.categories),
            const SizedBox(height: 10),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: BrandColors.gold, foregroundColor: BrandColors.navy),
              onPressed: () => openExpenseSheet(context, ref),
              icon: const Icon(Icons.add_circle_outline_rounded),
              label: const Text('إضافة صرف جديد'),
            ),
            const SectionTitle('اختصارات'),
            Row(
              children: [
                Expanded(
                  child: _Shortcut(icon: Icons.summarize_rounded, label: 'تقرير اليوم', onTap: () => onOpen(2)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Shortcut(
                    icon: Icons.print_rounded,
                    label: 'طباعة التقرير',
                    onTap: () => _printDaily(context, ref, d),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Shortcut(
                    icon: Icons.chat_rounded,
                    label: 'واتساب',
                    color: const Color(0xFF1FA855),
                    onTap: () => _shareDaily(context, ref, d),
                  ),
                ),
              ],
            ),
            SectionTitle(
              'آخر العمليات',
              trailing: TextButton(onPressed: () => onOpen(1), child: const Text('عرض الكل')),
            ),
            if (d.recent.isEmpty)
              const Card(
                child: EmptyView(icon: Icons.receipt_long_outlined, title: 'لا توجد صرفيات اليوم بعد'),
              )
            else
              for (final e in d.recent)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ExpenseTile(
                    e,
                    onTap: () =>
                        Navigator.push(context, MaterialPageRoute(builder: (_) => ExpenseDetailsScreen(id: e.id))),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Future<void> _printDaily(BuildContext context, WidgetRef ref, DashboardData d) async {
    final st = ref.read(appProvider);
    await guard(context, () async {
      final stats = await st.services.reports.stats(d.today.date, d.today.date);
      final list = await st.services.reports.expenses(d.today.date, d.today.date);
      final paper = st.printer.kind == PrinterKind.system ? PaperSize.a4 : st.printer.paper;
      final pdf = await PdfDocuments.report(
        restaurant: st.settings.restaurantName,
        title: 'تقرير المصروفات اليومي',
        from: d.today.date,
        to: d.today.date,
        stats: stats,
        expenses: list,
        day: d.today,
        paper: paper,
      );
      await driverFor(st.printer.kind).printPdf(pdf, st.printer, name: 'daily-${d.today.date}');
    }, success: 'تم إرسال التقرير للطابعة');
  }

  Future<void> _shareDaily(BuildContext context, WidgetRef ref, DashboardData d) async {
    final st = ref.read(appProvider);
    await guard(context, () async {
      final stats = await st.services.reports.stats(d.today.date, d.today.date);
      await WhatsAppShare.send(
        Messages.dailySummary(st.settings.restaurantName, d.today, stats),
        phone: st.settings.whatsappNumber,
        preferBusiness: st.settings.whatsappBusiness,
      );
    });
  }
}

class _TodayHeader extends StatelessWidget {
  final DashboardData d;
  const _TodayHeader({required this.d});
  @override
  Widget build(BuildContext context) {
    final ratio = d.today.expenseRatio;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [BrandColors.navy, BrandColors.navy2],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        boxShadow: [
          BoxShadow(color: BrandColors.navy.withValues(alpha: 0.25), blurRadius: 16, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.calendar_today_rounded, color: BrandColors.gold, size: 18),
              const SizedBox(width: 6),
              Text('${weekdayName(d.today.date)} ${d.today.date}', style: const TextStyle(color: Colors.white70)),
            ],
          ),
          const SizedBox(height: 10),
          const Text('مصروفات اليوم', style: TextStyle(color: Colors.white70)),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: d.today.expenses.toDouble()),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => Text(
              money(v.round()),
              style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800),
            ),
          ),
          if (ratio != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (ratio / 100).clamp(0, 1),
                minHeight: 7,
                color: ratio > 60 ? BrandColors.warning : BrandColors.gold,
                backgroundColor: Colors.white.withValues(alpha: 0.15),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'المصروفات ${ratio.toStringAsFixed(1)}% من مبيعات اليوم',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickGrid extends ConsumerWidget {
  final List<ExpenseCategory> categories;
  const _QuickGrid({required this.categories});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (categories.isEmpty) {
      return const Card(
        child: EmptyView(icon: Icons.category_outlined, title: 'لا توجد فئات فعالة'),
      );
    }
    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth > 560 ? 4 : 3;
        return GridView.count(
          crossAxisCount: cols,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.05,
          children: [
            for (final cat in categories)
              Material(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => cat.id == 'cat_workers'
                      ? Navigator.push(context, MaterialPageRoute(builder: (_) => const WagesScreen()))
                      : openExpenseSheet(context, ref, category: cat),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: BrandColors.gold.withValues(alpha: 0.35)),
                    ),
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(color: BrandColors.navy, borderRadius: BorderRadius.circular(14)),
                          child: Icon(categoryIcon(cat.icon), color: BrandColors.gold, size: 26),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          cat.name,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Shortcut extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  const _Shortcut({required this.icon, required this.label, required this.onTap, this.color});
  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        child: Column(
          children: [
            Icon(icon, color: color ?? BrandColors.navy),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    ),
  );
}
