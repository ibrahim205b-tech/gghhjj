import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/format.dart';
import '../../domain/models.dart';
import '../../domain/services/context.dart';
import '../expense_actions.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// «يوميات العمال»: one تسليم button per worker for the current shift.
class WagesScreen extends ConsumerStatefulWidget {
  const WagesScreen({super.key});
  @override
  ConsumerState<WagesScreen> createState() => _WagesScreenState();
}

class _WagesScreenState extends ConsumerState<WagesScreen> {
  final _busy = <String>{};

  Future<void> _deliver(WageRow row) async {
    final w = row.worker;
    final ok = await confirmDialog(context, 'تسليم يومية', 'تسليم ${money(w.dailyWage)} إلى ${w.name}؟', ok: 'تسليم');
    if (!ok || !mounted) return;
    setState(() => _busy.add(w.id));
    final ctrl = ref.read(appProvider.notifier);
    final requestId = newId();
    try {
      Expense e;
      try {
        e = await ctrl.s.wages.deliver(w.id, requestId: requestId);
      } on AppException catch (x) {
        if (x.code != 'REASON_REQUIRED' || !mounted) rethrow;
        final r = await askReason(context, 'اليوم مُقفل', hint: 'سبب التسليم بعد الإقفال');
        if (r == null) return;
        e = await ctrl.s.wages.deliver(w.id, requestId: requestId, lockedDayReason: r);
      }
      HapticFeedback.mediumImpact();
      await ctrl.changed();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: BrandColors.success,
            content: Text('تم تسليم يومية ${w.name} — ${money(e.amount)}'),
            action: SnackBarAction(
              label: 'واتساب',
              textColor: Colors.white,
              onPressed: () => shareWhatsApp(context, ref, e),
            ),
          ),
        );
    } catch (x) {
      if (mounted) showError(context, x);
    } finally {
      if (mounted) setState(() => _busy.remove(w.id));
    }
  }

  Future<void> _reset(WageBoard b) async {
    final st = ref.read(appProvider);
    final admin = st.user?.isAdmin == true ? st.user : await requestAdminApproval(context, ref);
    if (admin == null || !mounted) return;
    final ok = await confirmDialog(
      context,
      'تصفير الوردية',
      'تم تسليم ${b.paidCount} يومية بمجموع ${money(b.paidTotal)}.\n'
          'ستبدأ وردية جديدة ويعود زر «تسليم» لكل العمال. العمليات السابقة تبقى محفوظة في السجل والتقارير.',
      ok: 'تصفير',
      danger: true,
    );
    if (!ok || !mounted) return;
    final ctrl = ref.read(appProvider.notifier);
    await guard(context, () async {
      await ctrl.asAdmin(admin, () => ctrl.s.wages.resetShift());
      await ctrl.changed();
    }, success: 'تم تصفير الوردية وبدأت وردية جديدة');
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(appProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('يوميات العمال'),
        actions: [
          if (st.user?.isAdmin == true)
            IconButton(
              tooltip: 'إدارة العمال',
              icon: const Icon(Icons.manage_accounts_rounded),
              onPressed: () =>
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const WorkersSettingsScreen())),
            ),
        ],
      ),
      body: FutureBuilder<WageBoard>(
        key: ValueKey(st.version),
        future: st.services.wages.board(),
        builder: (context, snap) {
          if (snap.hasError) return EmptyView(icon: Icons.error_outline, title: errorText(snap.error!));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final b = snap.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
            children: [
              _ShiftHeader(b: b),
              const SizedBox(height: 12),
              if (b.rows.isEmpty)
                Card(
                  child: EmptyView(
                    icon: Icons.engineering_outlined,
                    title: 'لا يوجد عمال بعد',
                    subtitle: st.user?.isAdmin == true
                        ? 'أضف العمال ويومية كل واحد مرة واحدة فقط.'
                        : 'اطلب من المدير إضافة العمال من الإعدادات.',
                    action: st.user?.isAdmin == true
                        ? FilledButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const WorkersSettingsScreen()),
                            ),
                            icon: const Icon(Icons.person_add),
                            label: const Text('إضافة عمال'),
                          )
                        : null,
                  ),
                )
              else
                for (final r in b.rows) ...[
                  _WorkerCard(row: r, busy: _busy.contains(r.worker.id), onDeliver: () => _deliver(r)),
                  const SizedBox(height: 8),
                ],
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: BrandColors.danger,
                  side: const BorderSide(color: BrandColors.danger),
                  minimumSize: const Size(64, 52),
                ),
                onPressed: () => _reset(b),
                icon: const Icon(Icons.restart_alt_rounded),
                label: const Text('تصفير الوردية الحالية'),
              ),
              const SizedBox(height: 6),
              const Text(
                'التصفير يبدأ وردية جديدة ويعيد زر «تسليم» لكل العمال. لا يحذف أي عملية.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: BrandColors.muted),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ShiftHeader extends StatelessWidget {
  final WageBoard b;
  const _ShiftHeader({required this.b});
  @override
  Widget build(BuildContext context) {
    final total = b.rows.where((r) => r.worker.active || r.paid).length;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(colors: [BrandColors.navy, BrandColors.navy2]),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.schedule_rounded, color: BrandColors.gold, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'الوردية الحالية منذ ${displayDate(b.shift.startedAt)} ${displayTime(b.shift.startedAt)}',
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text('المُسلَّم في هذه الوردية', style: TextStyle(color: Colors.white70)),
          Text(
            money(b.paidTotal),
            style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : b.paidCount / total,
              minHeight: 7,
              color: BrandColors.gold,
              backgroundColor: Colors.white.withValues(alpha: 0.15),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'تم التسليم لـ ${b.paidCount} من $total · المتبقي ${money(b.remainingTotal)}',
            style: const TextStyle(color: Colors.white70, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}

class _WorkerCard extends StatelessWidget {
  final WageRow row;
  final bool busy;
  final VoidCallback onDeliver;
  const _WorkerCard({required this.row, required this.busy, required this.onDeliver});
  @override
  Widget build(BuildContext context) {
    final w = row.worker;
    final paid = row.payment;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: paid != null ? BrandColors.success.withValues(alpha: 0.12) : BrandColors.goldSoft,
              child: Icon(
                paid != null ? Icons.check_rounded : Icons.engineering_rounded,
                color: paid != null ? BrandColors.success : BrandColors.navy,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(w.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  Text(
                    paid != null
                        ? 'تم التسليم ${displayTime(paid.createdAt)} · ${paid.createdByName}'
                        : 'اليومية ${money(w.dailyWage)}',
                    style: const TextStyle(color: BrandColors.muted, fontSize: 13),
                  ),
                ],
              ),
            ),
            if (paid != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(money(paid.amount), style: const TextStyle(fontWeight: FontWeight.w800)),
                  const StatusChip('تم التسليم', BrandColors.success),
                ],
              )
            else
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: BrandColors.gold,
                  foregroundColor: BrandColors.navy,
                  minimumSize: const Size(96, 46),
                ),
                onPressed: busy ? null : onDeliver,
                child: busy
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4))
                    : const Text('تسليم'),
              ),
          ],
        ),
      ),
    );
  }
}

/// Settings → العمال ويومياتهم (manager): add/edit/disable workers.
class WorkersSettingsScreen extends ConsumerWidget {
  const WorkersSettingsScreen({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, [Worker? w]) async {
    final name = TextEditingController(text: w?.name ?? '');
    final wage = TextEditingController(text: w == null ? '' : groupDigits(w.dailyWage));
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(w == null ? 'إضافة عامل' : 'تعديل ${w.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              autofocus: w == null,
              decoration: const InputDecoration(labelText: 'اسم العامل'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: wage,
              keyboardType: TextInputType.number,
              inputFormatters: [AmountInputFormatter()],
              decoration: const InputDecoration(labelText: 'اليومية', suffixText: 'د.ع'),
            ),
            if (w != null) ...[
              const SizedBox(height: 8),
              const Text(
                'تغيير اليومية يطبق على التسليمات القادمة فقط.',
                style: TextStyle(fontSize: 12, color: BrandColors.muted),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('حفظ')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final s = ref.read(appProvider).services;
    await guard(context, () async {
      if (w == null) {
        await s.wages.addWorker(name.text, parseAmount(wage.text));
      } else {
        await s.wages.updateWorker(w.id, name: name.text, dailyWage: parseAmount(wage.text));
      }
      await ref.read(appProvider.notifier).changed();
    }, success: 'تم الحفظ');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(appProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('العمال ويومياتهم')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: BrandColors.gold,
        foregroundColor: BrandColors.navy,
        onPressed: () => _edit(context, ref),
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('إضافة عامل'),
      ),
      body: FutureBuilder<List<Worker>>(
        key: ValueKey(st.version),
        future: st.services.wages.workers(includeInactive: true),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final list = snap.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
            children: [
              const Card(
                color: BrandColors.goldSoft,
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'أضف كل عامل مع يوميته مرة واحدة. في شاشة «يوميات العمال» يظهر زر «تسليم» لكل عامل، '
                    'ويُسجل مبلغ يوميته تلقائياً.',
                    style: TextStyle(color: BrandColors.navy),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (list.isEmpty) const EmptyView(icon: Icons.engineering_outlined, title: 'لا يوجد عمال بعد'),
              for (final w in list)
                Card(
                  child: ListTile(
                    onTap: () => _edit(context, ref, w),
                    leading: CircleAvatar(
                      backgroundColor: w.active ? BrandColors.navy : Colors.grey.shade300,
                      child: Icon(Icons.engineering_rounded, color: w.active ? BrandColors.gold : Colors.grey),
                    ),
                    title: Text(
                      w.name,
                      style: TextStyle(fontWeight: FontWeight.w700, color: w.active ? null : Colors.grey),
                    ),
                    subtitle: Text('اليومية ${money(w.dailyWage)}${w.active ? '' : ' · موقوف'}'),
                    trailing: Switch(
                      value: w.active,
                      onChanged: (v) => guard(context, () async {
                        await st.services.wages.updateWorker(w.id, active: v);
                        await ref.read(appProvider.notifier).changed();
                      }),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
