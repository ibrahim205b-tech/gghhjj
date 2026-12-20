import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/format.dart';
import '../../domain/models.dart';
import '../expense_actions.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ExpenseDetailsScreen extends ConsumerWidget {
  final String id;
  const ExpenseDetailsScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(appProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('تفاصيل العملية')),
      body: FutureBuilder<(Expense?, List<AuditEntry>)>(
        key: ValueKey(st.version),
        future: (() async => (await st.services.expenses.byId(id), await st.services.expenses.history(id)))(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final (e, log) = snap.data!;
          if (e == null) return const EmptyView(icon: Icons.search_off, title: 'العملية غير موجودة');
          Widget row(String k, String v) => ListTile(
            dense: true,
            title: Text(k, style: const TextStyle(color: BrandColors.muted)),
            trailing: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 230),
              child: Text(
                v,
                textAlign: TextAlign.left,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          );
          return ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Text(e.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text(
                        money(e.amount),
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: e.isCancelled ? Colors.grey : BrandColors.danger,
                          decoration: e.isCancelled ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 6),
                      e.isCancelled
                          ? const StatusChip('ملغاة', BrandColors.danger)
                          : const StatusChip('فعالة', BrandColors.success),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: Column(
                  children: [
                    row('رقم العملية', '${e.receiptNo}'),
                    row('التاريخ', '${weekdayName(e.businessDate)} ${displayDate(e.createdAt)}'),
                    row('الوقت', displayTime(e.createdAt)),
                    if (e.categoryName != null) row('الفئة', e.categoryName!),
                    row('النوع', e.isCustom ? 'صرف مخصص' : 'فئة ثابتة'),
                    row('المسجل', e.createdByName),
                    if (e.notes != null) row('الملاحظات', e.notes!),
                    if (e.updatedAt != null)
                      row('آخر تعديل', '${displayDate(e.updatedAt!)} ${displayTime(e.updatedAt!)}'),
                    if (e.isCancelled) ...[
                      row('تاريخ الإلغاء', '${displayDate(e.cancelledAt!)} ${displayTime(e.cancelledAt!)}'),
                      row('سبب الإلغاء', e.cancelReason ?? ''),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () => printReceipt(context, ref, e),
                    icon: const Icon(Icons.print),
                    label: const Text('طباعة'),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1FA855)),
                    onPressed: () => shareWhatsApp(context, ref, e),
                    icon: const Icon(Icons.chat),
                    label: const Text('واتساب'),
                  ),
                  if (!e.isCancelled) ...[
                    OutlinedButton.icon(
                      onPressed: () => _edit(context, ref, e),
                      icon: const Icon(Icons.edit),
                      label: const Text('تعديل'),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: BrandColors.danger),
                      onPressed: () => _cancel(context, ref, e),
                      icon: const Icon(Icons.block),
                      label: const Text('إلغاء العملية'),
                    ),
                  ],
                ],
              ),
              const SectionTitle('سجل التغييرات'),
              if (log.isEmpty) const Text('لا يوجد سجل.'),
              for (final l in log)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.history_rounded),
                    title: Text(AuditEntry.actionLabels[l.action] ?? l.action),
                    subtitle: Text(
                      [
                        '${displayDate(l.at)} ${displayTime(l.at)} · ${l.userName ?? ''}',
                        if (l.reason != null) 'السبب: ${l.reason}',
                        if (l.beforeJson != null) 'قبل: ${_brief(l.beforeJson!)}',
                        if (l.afterJson != null && l.action != 'expense.create') 'بعد: ${_brief(l.afterJson!)}',
                      ].join('\n'),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  static String _brief(String json) {
    try {
      final m = jsonDecode(json) as Map;
      final parts = <String>[];
      if (m['title'] != null) parts.add('${m['title']}');
      if (m['amount'] is int) parts.add(groupDigits(m['amount'] as int));
      if (m['notes'] != null) parts.add('${m['notes']}');
      if (m['status'] == 'cancelled') parts.add('ملغاة');
      return parts.join(' · ');
    } catch (_) {
      return json;
    }
  }

  /// Employees can still start the action: a manager approves it with a PIN.
  Future<AppUser?> _authorize(BuildContext context, WidgetRef ref) async {
    final me = ref.read(appProvider).user;
    if (me?.isAdmin == true) return me;
    return requestAdminApproval(context, ref);
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, Expense e) async {
    final admin = await _authorize(context, ref);
    if (admin == null || !context.mounted) return;
    final amount = TextEditingController(text: groupDigits(e.amount));
    final title = TextEditingController(text: e.title);
    final notes = TextEditingController(text: e.notes ?? '');
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('تعديل العملية ${e.receiptNo}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (e.isCustom) ...[
                TextField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'اسم الصرف'),
                ),
                const SizedBox(height: 10),
              ],
              TextField(
                controller: amount,
                keyboardType: TextInputType.number,
                inputFormatters: [AmountInputFormatter()],
                decoration: const InputDecoration(labelText: 'المبلغ', suffixText: 'د.ع'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notes,
                decoration: const InputDecoration(labelText: 'الملاحظات'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reason,
                decoration: const InputDecoration(labelText: 'سبب التعديل (إلزامي)'),
              ),
              const SizedBox(height: 8),
              const Text(
                'يبقى التاريخ والوقت الأصليان كما هما، وتُحفظ القيم القديمة في السجل.',
                style: TextStyle(fontSize: 12, color: BrandColors.muted),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('حفظ التعديل')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final ctrl = ref.read(appProvider.notifier);
    await guard(context, () async {
      await ctrl.asAdmin(
        admin,
        () => ctrl.s.expenses.edit(
          e.id,
          amount: parseAmount(amount.text) ?? (throw invalid('أدخل المبلغ.')),
          title: e.isCustom ? title.text : null,
          notes: notes.text,
          reason: reason.text,
        ),
      );
      await ctrl.changed();
    }, success: 'تم حفظ التعديل');
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref, Expense e) async {
    final admin = await _authorize(context, ref);
    if (admin == null || !context.mounted) return;
    final reason = await askReason(
      context,
      'إلغاء العملية ${e.receiptNo}',
      hint: 'سبب الإلغاء (إلزامي)',
      action: 'إلغاء العملية',
      danger: true,
    );
    if (reason == null || !context.mounted) return;
    final ctrl = ref.read(appProvider.notifier);
    final ok = await guard(context, () async {
      await ctrl.asAdmin(admin, () => ctrl.s.expenses.cancel(e.id, reason: reason));
      await ctrl.changed();
    }, success: 'تم إلغاء العملية (لم تُحذف وتبقى في السجل)');
    if (ok && context.mounted && ref.read(appProvider).settings.notifyOnCancel) {
      final updated = await ctrl.s.expenses.byId(e.id);
      if (updated != null && context.mounted) await shareWhatsApp(context, ref, updated);
    }
  }
}
