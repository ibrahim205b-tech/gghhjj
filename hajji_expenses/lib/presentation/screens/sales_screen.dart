import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/format.dart';
import '../../domain/models.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class SalesScreen extends ConsumerStatefulWidget {
  const SalesScreen({super.key});
  @override
  ConsumerState<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends ConsumerState<SalesScreen> {
  String? _date;

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(appProvider);
    final today = st.services.sales.today;
    final date = _date ?? today;
    return FutureBuilder<(DayBalance, List<DayBalance>)>(
      key: ValueKey('$date${st.version}'),
      future: (() async => (await st.services.sales.day(date), await st.services.sales.recent(date, 7)))(),
      builder: (context, snap) {
        if (snap.hasError) return EmptyView(icon: Icons.error_outline, title: errorText(snap.error!));
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final (d, week) = snap.data!;
        final isAdmin = st.user?.isAdmin ?? false;
        return ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => setState(() => _date = addDays(date, -1)),
                  icon: const Icon(Icons.chevron_right),
                ),
                Expanded(
                  child: InkWell(
                    onTap: () async {
                      final p = await showDatePicker(
                        context: context,
                        firstDate: DateTime(2024),
                        lastDate: DateTime.parse(today),
                        initialDate: DateTime.parse(date),
                      );
                      if (p != null) {
                        setState(
                          () => _date =
                              '${p.year}-${p.month.toString().padLeft(2, '0')}-${p.day.toString().padLeft(2, '0')}',
                        );
                      }
                    },
                    child: Column(
                      children: [
                        Text(
                          '${weekdayName(date)} $date',
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                        if (date == today) const Text('اليوم', style: TextStyle(color: BrandColors.muted)),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  onPressed: date == today ? null : () => setState(() => _date = addDays(date, 1)),
                  icon: const Icon(Icons.chevron_left),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text('مبيعات اليوم', style: TextStyle(color: BrandColors.muted)),
                        ),
                        if (d.locked)
                          const StatusChip('مُقفل ومراجَع', BrandColors.warning)
                        else
                          const StatusChip('مفتوح', BrandColors.success),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      d.salesEntered ? money(d.sales) : 'لم تُسجل بعد',
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: BrandColors.success),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => _enterSales(context, d),
                      icon: const Icon(Icons.edit_note_rounded),
                      label: Text(d.salesEntered ? 'تعديل المبيعات' : 'إدخال مبيعات اليوم'),
                    ),
                    if (d.salesEntered) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => _moveSales(context, d),
                        icon: const Icon(Icons.drive_file_move_rtl_outlined),
                        label: const Text('نقل المبيعات إلى يوم آخر'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.6,
              children: [
                StatTile(
                  label: 'المصروفات',
                  value: money(d.expenses),
                  icon: Icons.trending_down,
                  color: BrandColors.danger,
                  hint: '${d.expenseCount} عملية',
                ),
                StatTile(
                  label: 'الرصيد المتبقي التقديري',
                  value: d.salesEntered ? money(d.remaining) : '—',
                  icon: Icons.account_balance_wallet,
                  color: d.remaining >= 0 ? BrandColors.gold : BrandColors.danger,
                ),
                StatTile(
                  label: 'نسبة المصروفات للمبيعات',
                  value: d.expenseRatio == null ? '—' : '${d.expenseRatio!.toStringAsFixed(1)}%',
                  icon: Icons.percent,
                  color: BrandColors.navy,
                ),
                StatTile(
                  label: 'مقارنة بالأمس',
                  value: week.length < 2 || !d.salesEntered || !week[week.length - 2].salesEntered
                      ? '—'
                      : _diff(d.remaining - week[week.length - 2].remaining),
                  icon: Icons.compare_arrows,
                  color: BrandColors.muted,
                  hint: 'فرق الرصيد التقديري',
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Card(
              color: BrandColors.goldSoft,
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: BrandColors.navy),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'الرصيد المتبقي = مبيعات اليوم − مصروفات اليوم المسجلة. هو تقدير تشغيلي للنقد، وليس صافي ربح محاسبياً '
                        '(لا يشمل الإيجار الشهري، الرواتب الشهرية، المخزون، الاستهلاك...).',
                        style: TextStyle(color: BrandColors.navy, fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (isAdmin) ...[
              const SizedBox(height: 10),
              d.locked
                  ? OutlinedButton.icon(
                      onPressed: () async {
                        final r = await askReason(context, 'إعادة فتح اليوم', hint: 'سبب إعادة الفتح');
                        if (r == null || !context.mounted) return;
                        await guard(context, () async {
                          await st.services.sales.reopenDay(date, reason: r);
                          await ref.read(appProvider.notifier).changed();
                        }, success: 'تمت إعادة فتح اليوم');
                      },
                      icon: const Icon(Icons.lock_open),
                      label: const Text('إعادة فتح اليوم (مسجل في سجل التدقيق)'),
                    )
                  : FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: BrandColors.gold,
                        foregroundColor: BrandColors.navy,
                      ),
                      onPressed: () async {
                        if (!await confirmDialog(
                          context,
                          'مراجعة وإقفال اليوم',
                          'سيتم تثبيت مبيعات ومصروفات $date. أي تعديل بعد الإقفال يحتاج موافقة المدير وسبباً ويُسجل.',
                          ok: 'إقفال',
                        )) {
                          return;
                        }
                        if (!context.mounted) return;
                        await guard(context, () async {
                          await st.services.sales.closeDay(date);
                          await ref.read(appProvider.notifier).changed();
                        }, success: 'تم إقفال اليوم');
                      },
                      icon: const Icon(Icons.lock),
                      label: const Text('مراجعة وإقفال اليوم'),
                    ),
            ],
            if (d.closing != null) ...[
              const SizedBox(height: 6),
              Text(
                'أُقفل بواسطة ${d.closing!.closedByName ?? ''} في ${displayDate(d.closing!.closedAt)} ${displayTime(d.closing!.closedAt)}',
                style: const TextStyle(fontSize: 12, color: BrandColors.muted),
              ),
            ],
            const SectionTitle('آخر 7 أيام'),
            Card(
              child: Column(
                children: [
                  for (final w in week.reversed)
                    ListTile(
                      dense: true,
                      onTap: () => setState(() => _date = w.date),
                      leading: Icon(
                        w.locked ? Icons.lock : Icons.calendar_today_outlined,
                        size: 18,
                        color: w.locked ? BrandColors.warning : BrandColors.muted,
                      ),
                      title: Text(
                        '${weekdayName(w.date)} ${w.date.substring(5)}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        'مبيعات ${w.salesEntered ? groupDigits(w.sales) : '—'} · مصروفات ${groupDigits(w.expenses)}',
                      ),
                      trailing: Text(
                        w.salesEntered ? money(w.remaining) : '—',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: w.remaining >= 0 ? BrandColors.success : BrandColors.danger,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _moveSales(BuildContext context, DayBalance d) async {
    final st = ref.read(appProvider);
    final today = st.services.sales.today;
    final p = await showDatePicker(
      context: context,
      helpText: 'نقل مبيعات ${d.date} إلى يوم:',
      firstDate: DateTime(2024),
      lastDate: DateTime.parse(today),
      initialDate: DateTime.parse(addDays(d.date, d.date == today ? -1 : 1)).isAfter(DateTime.parse(today))
          ? DateTime.parse(today)
          : DateTime.parse(addDays(d.date, d.date == today ? -1 : 1)),
    );
    if (p == null || !context.mounted) return;
    final to = '${p.year}-${p.month.toString().padLeft(2, '0')}-${p.day.toString().padLeft(2, '0')}';
    if (!await confirmDialog(context, 'نقل المبيعات', 'نقل ${money(d.sales)} من ${d.date} إلى $to؟', ok: 'نقل')) return;
    if (!context.mounted) return;
    String? reason;
    final locked = d.locked || ((await st.services.sales.day(to)).locked);
    if (locked) {
      if (!context.mounted) return;
      reason = await askReason(context, 'يوم مُقفل', hint: 'سبب النقل');
      if (reason == null) return;
    }
    if (!context.mounted) return;
    final ok = await guard(context, () async {
      await st.services.sales.moveSales(d.date, to, reason: reason);
      await ref.read(appProvider.notifier).changed();
    }, success: 'تم نقل المبيعات إلى $to');
    if (ok && mounted) setState(() => _date = to);
  }

  String _diff(int v) => '${v >= 0 ? '+' : '−'}${groupDigits(v.abs())}';

  Future<void> _enterSales(BuildContext context, DayBalance d) async {
    final st = ref.read(appProvider);
    final amount = TextEditingController(text: d.salesEntered ? groupDigits(d.sales) : '');
    final notes = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('مبيعات ${d.date}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amount,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [AmountInputFormatter()],
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              decoration: const InputDecoration(labelText: 'إجمالي مبيعات اليوم', suffixText: 'د.ع'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: notes,
              decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('حفظ')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    String? reason;
    if (d.locked) {
      reason = await askReason(context, 'اليوم مُقفل', hint: 'سبب التعديل');
      if (reason == null) return;
    }
    if (!context.mounted) return;
    await guard(context, () async {
      final v = parseAmount(amount.text) ?? (throw invalid('أدخل مبلغ المبيعات.'));
      await st.services.sales.setSales(d.date, v, notes: notes.text, reason: reason);
      await ref.read(appProvider.notifier).changed();
    }, success: 'تم حفظ المبيعات');
  }
}
