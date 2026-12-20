import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors.dart';
import '../core/format.dart';
import '../domain/models.dart';
import '../domain/services/context.dart';
import '../domain/services/messages.dart';
import '../domain/services/settings_service.dart';
import '../platform/pdf_documents.dart';
import '../platform/printing/printers.dart';
import '../platform/whatsapp.dart';
import 'providers.dart';
import 'theme.dart';
import 'widgets/common.dart';

const quickAmounts = [5000, 10000, 25000, 50000, 100000];

/// Prints an expense receipt with the configured printer. Errors are shown
/// but never undo the saved expense.
Future<void> printReceipt(BuildContext context, WidgetRef ref, Expense e) async {
  final st = ref.read(appProvider);
  await guard(context, () async {
    final pdf = await PdfDocuments.receipt(e, restaurant: st.settings.restaurantName, paper: st.printer.paper);
    await driverFor(st.printer.kind).printPdf(pdf, st.printer, name: 'receipt-${e.receiptNo}');
  }, success: 'تم إرسال الوصل للطابعة');
}

Future<void> shareWhatsApp(BuildContext context, WidgetRef ref, Expense e) async {
  final st = ref.read(appProvider);
  await guard(context, () async {
    final r = await WhatsAppShare.send(
      Messages.expense(e),
      phone: st.settings.whatsappNumber,
      preferBusiness: st.settings.whatsappBusiness,
    );
    if (r == ShareResult.openedShareSheet && context.mounted) {
      showError(context, const AppException('NO_WA', 'واتساب غير مثبت؛ تم فتح قائمة المشاركة بدلاً منه.'));
    }
  });
}

/// Optional automatic notification through the restaurant's server.
Future<void> _autoNotify(WidgetRef ref, Expense e) async {
  final st = ref.read(appProvider);
  final url = st.settings.cloudBackendUrl;
  if (url == null || url.isEmpty) return;
  try {
    await CloudNotifier.send(url, e, Messages.expense(e));
  } catch (_) {
    // Manual WhatsApp sharing remains available from the success sheet.
  }
}

/// Bottom sheet to register an expense for [category] (quick buttons) or a
/// custom expense when [category] is null.
Future<void> openExpenseSheet(BuildContext context, WidgetRef ref, {ExpenseCategory? category}) async {
  final saved = await showModalBottomSheet<Expense>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => ExpenseSheet(category: category),
  );
  if (saved == null || !context.mounted) return;
  unawaited(_autoNotify(ref, saved));
  final action = ref.read(appProvider).settings.afterSave;
  switch (action) {
    case AfterSaveAction.whatsapp:
      showSuccess(context, 'تم حفظ الصرفية رقم ${saved.receiptNo}');
      await shareWhatsApp(context, ref, saved);
    case AfterSaveAction.print:
      showSuccess(context, 'تم حفظ الصرفية رقم ${saved.receiptNo}');
      await printReceipt(context, ref, saved);
    case AfterSaveAction.none:
      showSuccess(context, 'تم حفظ الصرفية رقم ${saved.receiptNo}');
    case AfterSaveAction.ask:
      await showSavedSheet(context, ref, saved);
  }
}

Future<void> showSavedSheet(BuildContext context, WidgetRef ref, Expense e) => showModalBottomSheet(
  context: context,
  useSafeArea: true,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
  builder: (ctx) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(color: BrandColors.success.withValues(alpha: 0.12), shape: BoxShape.circle),
          child: const Icon(Icons.check_rounded, color: BrandColors.success, size: 40),
        ),
        const SizedBox(height: 10),
        const Text('تم حفظ الصرفية', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('${e.title} — ${money(e.amount)}', style: const TextStyle(fontSize: 16)),
        Text(
          'رقم العملية ${e.receiptNo} · ${displayTime(e.createdAt)}',
          style: const TextStyle(color: BrandColors.muted),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1FA855)),
                onPressed: () => shareWhatsApp(context, ref, e),
                icon: const Icon(Icons.chat_rounded),
                label: const Text('واتساب'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => printReceipt(context, ref, e),
                icon: const Icon(Icons.print_rounded),
                label: const Text('طباعة'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('تم')),
        ),
      ],
    ),
  ),
);

class ExpenseSheet extends ConsumerStatefulWidget {
  final ExpenseCategory? category;
  const ExpenseSheet({super.key, this.category});
  @override
  ConsumerState<ExpenseSheet> createState() => _ExpenseSheetState();
}

class _ExpenseSheetState extends ConsumerState<ExpenseSheet> {
  // Created once when the sheet opens: a double tap or retry cannot duplicate.
  final _requestId = newId();
  final _amount = TextEditingController();
  final _title = TextEditingController();
  final _notes = TextEditingController();
  String? _categoryId;
  bool _busy = false;
  String? _error;

  bool get _custom => widget.category == null;

  Future<void> _save({String? lockedReason}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final s = ref.read(appProvider).services;
    try {
      final amount = parseAmount(_amount.text);
      final e = _custom
          ? await s.expenses.registerCustom(
              requestId: _requestId,
              title: _title.text,
              amount: amount,
              categoryId: _categoryId,
              notes: _notes.text,
              lockedDayReason: lockedReason,
            )
          : await s.expenses.registerCategory(
              requestId: _requestId,
              categoryId: widget.category!.id,
              amount: amount,
              notes: _notes.text,
              lockedDayReason: lockedReason,
            );
      await ref.read(appProvider.notifier).changed();
      HapticFeedback.mediumImpact();
      if (mounted) Navigator.pop(context, e);
    } on AppException catch (e) {
      if (e.code == 'REASON_REQUIRED' && mounted) {
        setState(() => _busy = false);
        final r = await askReason(context, 'اليوم مُقفل', hint: 'سبب الإضافة بعد الإقفال');
        if (r != null) await _save(lockedReason: r);
        return;
      }
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cats = ref.watch(categoriesProvider).value ?? const [];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: BrandColors.goldSoft,
                  child: Icon(
                    _custom ? Icons.add_card_rounded : categoryIcon(widget.category!.icon),
                    color: BrandColors.navy,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _custom ? 'إضافة صرف جديد' : widget.category!.name,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ),
                Text(
                  displayTime(DateTime.now().toUtc().toIso8601String()),
                  style: const TextStyle(color: BrandColors.muted),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_custom) ...[
              TextField(
                controller: _title,
                autofocus: true,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'اسم الصرف', hintText: 'مثال: كيس فحم'),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _amount,
              autofocus: !_custom,
              keyboardType: TextInputType.number,
              inputFormatters: [AmountInputFormatter()],
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: 0.5),
              decoration: const InputDecoration(labelText: 'المبلغ', suffixText: 'د.ع', hintText: '0'),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final q in quickAmounts)
                  ActionChip(
                    label: Text(groupDigits(q)),
                    onPressed: () => setState(() => _amount.text = groupDigits(q)),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (_custom) ...[
              DropdownButtonFormField<String>(
                initialValue: _categoryId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'الفئة (اختياري)'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('بدون فئة')),
                  for (final c in cats) DropdownMenuItem(value: c.id, child: Text(c.name)),
                ],
                onChanged: (v) => setState(() => _categoryId = v),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _notes,
              decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(color: BrandColors.danger, fontWeight: FontWeight.w600),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _busy ? null : _save,
              icon: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                    )
                  : const Icon(Icons.check_rounded),
              label: const Text('حفظ الصرفية'),
            ),
            const SizedBox(height: 6),
            const Text(
              'التاريخ والوقت يُسجلان تلقائياً من ساعة الجهاز.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: BrandColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
