import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/format.dart';
import '../../domain/models.dart';
import '../providers.dart';
import '../theme.dart';

String errorText(Object e) {
  if (e is AppException) return e.message;
  if (e is String) return e;
  final s = e.toString();
  if (s.contains('NO_DELETE') || s.contains('AUDIT_IMMUTABLE') || s.contains('ORIGIN_IMMUTABLE')) {
    return 'لا يمكن حذف أو تغيير السجلات الأصلية.';
  }
  if (s.contains('UNIQUE')) return 'هذه القيمة مستخدمة مسبقاً.';
  return 'حدث خطأ غير متوقع. حاول مرة أخرى.';
}

void showError(BuildContext context, Object e) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(child: Text(errorText(e))),
          ],
        ),
        backgroundColor: BrandColors.danger,
      ),
    );
}

void showSuccess(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(child: Text(msg)),
          ],
        ),
        backgroundColor: BrandColors.success,
        duration: const Duration(seconds: 2),
      ),
    );
}

/// Runs an action and reports errors; returns true on success.
Future<bool> guard(BuildContext context, Future<void> Function() action, {String? success}) async {
  try {
    await action();
    if (success != null && context.mounted) showSuccess(context, success);
    return true;
  } catch (e) {
    if (context.mounted) showError(context, e);
    return false;
  }
}

class AsyncView<T> extends StatelessWidget {
  final AsyncValue<T> value;
  final Widget Function(T data) data;
  const AsyncView({super.key, required this.value, required this.data});
  @override
  Widget build(BuildContext context) => value.when(
    data: data,
    loading: () => const Center(
      child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()),
    ),
    error: (e, _) => EmptyView(icon: Icons.error_outline, title: 'تعذر تحميل البيانات', subtitle: errorText(e)),
  );
}

class EmptyView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;
  const EmptyView({super.key, required this.icon, required this.title, this.subtitle, this.action});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 52, color: BrandColors.muted.withValues(alpha: 0.6)),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: BrandColors.muted),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      ),
    ),
  );
}

class StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? hint;
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.hint,
  });
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      // Scales down instead of overflowing with large accessibility fonts.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.topStart,
        child: SizedBox(
          width: 170,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 19, color: color),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: BrandColors.muted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              ),
              if (hint != null)
                Text(
                  hint!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: BrandColors.muted),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SectionTitle(this.title, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
    child: Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(color: BrandColors.gold, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        ),
        ?trailing,
      ],
    ),
  );
}

class StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  const StatusChip(this.label, this.color, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
    ),
  );
}

/// Formats digits with thousands separators while typing (accepts Arabic digits).
class AmountInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final n = parseAmount(newValue.text);
    if (newValue.text.trim().isEmpty) return const TextEditingValue();
    if (n == null) return oldValue;
    final t = groupDigits(n);
    return TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: t.length),
    );
  }
}

class ExpenseTile extends StatelessWidget {
  final Expense e;
  final VoidCallback? onTap;
  const ExpenseTile(this.e, {super.key, this.onTap});
  @override
  Widget build(BuildContext context) {
    final muted = e.isCancelled;
    return Card(
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: (muted ? Colors.grey : BrandColors.navy).withValues(alpha: 0.08),
          child: Text(
            '${e.receiptNo}',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: muted ? Colors.grey : BrandColors.navy),
          ),
        ),
        title: Text(
          e.title,
          style: TextStyle(fontWeight: FontWeight.w700, decoration: muted ? TextDecoration.lineThrough : null),
        ),
        subtitle: Text(
          '${displayDate(e.createdAt)} · ${displayTime(e.createdAt)} · ${e.createdByName}'
          '${e.notes != null ? '\n${e.notes}' : ''}',
        ),
        isThreeLine: e.notes != null,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              money(e.amount),
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: muted ? Colors.grey : BrandColors.danger,
                decoration: muted ? TextDecoration.lineThrough : null,
              ),
            ),
            if (muted) const StatusChip('ملغاة', Colors.grey),
          ],
        ),
      ),
    );
  }
}

Future<String?> askReason(
  BuildContext context,
  String title, {
  String hint = 'السبب',
  String action = 'تأكيد',
  bool danger = false,
}) {
  final c = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        maxLines: 2,
        decoration: InputDecoration(labelText: hint),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('رجوع')),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: BrandColors.danger) : null,
          onPressed: () {
            if (c.text.trim().length < 3) return;
            Navigator.pop(ctx, c.text.trim());
          },
          child: Text(action),
        ),
      ],
    ),
  );
}

Future<bool> confirmDialog(
  BuildContext context,
  String title,
  String message, {
  String ok = 'تأكيد',
  bool danger = false,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: BrandColors.danger) : null,
          onPressed: () => Navigator.pop(c, true),
          child: Text(ok),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Asks a manager to approve an action with their PIN on this device.
/// Returns the authorised administrator, or null if cancelled.
Future<AppUser?> requestAdminApproval(BuildContext context, WidgetRef ref) async {
  final st = ref.read(appProvider);
  final me = st.user;
  if (me != null && me.isAdmin) return me;
  final admins = (await st.services.auth.loginChoices()).where((u) => u.isAdmin).toList();
  if (!context.mounted || admins.isEmpty) return null;
  var selected = admins.first.id;
  final pin = TextEditingController();
  return showDialog<AppUser>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        title: const Text('موافقة المدير'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('هذه العملية تحتاج موافقة المدير. يُدخل المدير رمزه هنا.'),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: selected,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'المدير'),
              items: [for (final a in admins) DropdownMenuItem(value: a.id, child: Text(a.name))],
              onChanged: (v) => setS(() => selected = v!),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pin,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(labelText: 'رمز PIN للمدير', counterText: ''),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () async {
              try {
                final a = await st.services.auth.authorizeAdmin(selected, pin.text);
                if (ctx.mounted) Navigator.pop(ctx, a);
              } catch (e) {
                if (ctx.mounted) showError(ctx, e);
              }
            },
            child: const Text('موافقة'),
          ),
        ],
      ),
    ),
  );
}
