import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/format.dart';
import '../../core/pin_hasher.dart';
import '../../domain/models.dart';
import '../../domain/services/expense_service.dart';
import '../../domain/services/settings_service.dart';
import '../../platform/whatsapp.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'backup_screen.dart';
import 'printer_screen.dart';
import 'wages_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(appProvider);
    final admin = st.user?.isAdmin ?? false;
    final s = st.settings;
    void open(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    Widget tile(IconData i, String t, String? sub, VoidCallback? onTap, {bool adminOnly = true}) => ListTile(
      leading: Icon(i, color: BrandColors.navy),
      title: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: sub == null ? null : Text(sub),
      trailing: adminOnly && !admin ? const Icon(Icons.lock_outline, size: 18) : const Icon(Icons.chevron_left),
      onTap: adminOnly && !admin ? () => showError(context, 'هذه الإعدادات للمدير فقط.') : onTap,
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 28),
      children: [
        const SectionTitle('المطعم'),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: s.logoPath != null && File(s.logoPath!).existsSync()
                    ? CircleAvatar(backgroundImage: FileImage(File(s.logoPath!)))
                    : const CircleAvatar(
                        backgroundColor: BrandColors.navy,
                        child: Icon(Icons.restaurant, color: BrandColors.gold),
                      ),
                title: Text(s.restaurantName, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: const Text('اسم المطعم والشعار'),
                trailing: admin ? const Icon(Icons.edit) : null,
                onTap: admin ? () => _editRestaurant(context, ref) : null,
              ),
              tile(
                Icons.category_rounded,
                'فئات الصرف',
                'إضافة، إعادة تسمية، أيقونات، تعطيل',
                () => open(const CategoriesScreen()),
              ),
              tile(
                Icons.engineering_rounded,
                'العمال ويومياتهم',
                'إضافة عامل مع يوميته — زر «تسليم» بدل كتابة المبلغ',
                () => open(const WorkersSettingsScreen()),
              ),
              tile(
                Icons.nightlight_round,
                'بداية يوم العمل',
                'اليوم يبدأ الساعة ${dayStartLabel(s.dayStartHour)} — ما يُسجل قبلها يُحسب على الليلة السابقة',
                () => _dayStart(context, ref),
              ),
              tile(
                Icons.payments_rounded,
                'العملة',
                'طريقة عرض الدينار: ${s.currency.symbol}',
                () => _currency(context, ref),
              ),
            ],
          ),
        ),
        const SectionTitle('واتساب والطباعة'),
        Card(
          child: Column(
            children: [
              tile(
                Icons.chat_rounded,
                'واتساب',
                s.whatsappNumber.isEmpty
                    ? 'لم يُحدد رقم — سيُطلب اختيار جهة الاتصال'
                    : '+${s.whatsappNumber}${s.whatsappBusiness ? ' · WhatsApp Business' : ''}',
                () => open(const WhatsAppSettingsScreen()),
              ),
              tile(
                Icons.print_rounded,
                'الطابعة',
                st.printer.description,
                () => open(const PrinterScreen()),
                adminOnly: false,
              ),
              tile(Icons.bolt_rounded, 'بعد حفظ الصرفية', s.afterSave.label, () => _afterSave(context, ref)),
            ],
          ),
        ),
        const SectionTitle('المستخدمون والأمان'),
        Card(
          child: Column(
            children: [
              tile(Icons.group_rounded, 'المستخدمون', 'المدراء والموظفون', () => open(const UsersScreen())),
              tile(
                Icons.password_rounded,
                'تغيير رمز PIN الخاص بي',
                st.user?.name,
                () => _changeMyPin(context, ref),
                adminOnly: false,
              ),
              tile(
                Icons.timer_outlined,
                'القفل التلقائي',
                s.autoLockMinutes == 0 ? 'معطل' : 'بعد ${s.autoLockMinutes} دقائق من عدم الاستخدام',
                () => _autoLock(context, ref),
              ),
              tile(
                Icons.policy_rounded,
                'سجل التدقيق',
                'كل العمليات والتعديلات (لا يمكن حذفه)',
                () => open(const AuditScreen()),
              ),
            ],
          ),
        ),
        const SectionTitle('البيانات'),
        Card(
          child: Column(
            children: [
              tile(
                Icons.backup_rounded,
                'النسخ الاحتياطي والاستعادة',
                'حفظ نسخة، مشاركتها، استعادتها',
                () => open(const BackupScreen()),
              ),
              tile(
                Icons.notifications_active_outlined,
                'التنبيهات',
                s.notifyOnCancel ? 'إرسال واتساب عند إلغاء صرفية: مفعل' : 'إرسال واتساب عند إلغاء صرفية: معطل',
                () async {
                  await guard(context, () async {
                    await st.services.settings.save({'notify_on_cancel': s.notifyOnCancel ? '0' : '1'});
                    await ref.read(appProvider.notifier).changed(reloadSettings: true);
                  });
                },
              ),
            ],
          ),
        ),
        const SectionTitle('حول التطبيق'),
        const Card(
          child: ListTile(
            leading: Icon(Icons.info_outline, color: BrandColors.navy),
            title: Text('صرفيات الحجي — Al Hajji Expenses', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(
              'الإصدار 1.2.0 · يعمل دون إنترنت · البيانات محفوظة على هذا الجهاز فقط\n'
              'الخطوط: Tajawal و Noto (SIL Open Font License)',
            ),
            isThreeLine: true,
          ),
        ),
      ],
    );
  }

  Future<void> _editRestaurant(BuildContext context, WidgetRef ref) async {
    final st = ref.read(appProvider);
    final name = TextEditingController(text: st.settings.restaurantName);
    final r = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('المطعم'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'اسم المطعم'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(c, 'logo'),
              icon: const Icon(Icons.image),
              label: const Text('اختيار شعار'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(c, 'save'), child: const Text('حفظ')),
        ],
      ),
    );
    if (r == null || !context.mounted) return;
    await guard(context, () async {
      if (r == 'logo') {
        final f = await FilePicker.pickFile(type: FileType.image, dialogTitle: 'شعار المطعم');
        if (f == null) return;
        final dir = await getApplicationDocumentsDirectory();
        final dest = File(p.join(dir.path, 'logo${p.extension(f.name)}'));
        await dest.writeAsBytes(await f.readAsBytes(), flush: true);
        await st.services.settings.save({'logo_path': dest.path});
      } else {
        await st.services.settings.save({'restaurant_name': name.text});
      }
      await ref.read(appProvider.notifier).changed(reloadSettings: true);
    }, success: 'تم الحفظ');
  }

  Future<void> _currency(BuildContext context, WidgetRef ref) async {
    final v = await showDialog<CurrencyStyle>(
      context: context,
      builder: (c) => SimpleDialog(
        title: const Text('عرض العملة'),
        children: [
          for (final x in CurrencyStyle.values)
            SimpleDialogOption(onPressed: () => Navigator.pop(c, x), child: Text('${groupDigits(25000)} ${x.symbol}')),
        ],
      ),
    );
    if (v == null || !context.mounted) return;
    await guard(context, () async {
      await ref.read(appProvider).services.settings.save({'currency': v.name});
      await ref.read(appProvider.notifier).changed(reloadSettings: true);
    });
  }

  Future<void> _afterSave(BuildContext context, WidgetRef ref) async {
    final v = await showDialog<AfterSaveAction>(
      context: context,
      builder: (c) => SimpleDialog(
        title: const Text('بعد حفظ الصرفية'),
        children: [
          for (final x in AfterSaveAction.values)
            SimpleDialogOption(onPressed: () => Navigator.pop(c, x), child: Text(x.label)),
        ],
      ),
    );
    if (v == null || !context.mounted) return;
    await guard(context, () async {
      await ref.read(appProvider).services.settings.save({'after_save': v.name});
      await ref.read(appProvider.notifier).changed(reloadSettings: true);
    });
  }

  Future<void> _dayStart(BuildContext context, WidgetRef ref) async {
    final current = ref.read(appProvider).settings.dayStartHour;
    final v = await showDialog<int>(
      context: context,
      builder: (c) => SimpleDialog(
        title: const Text('متى يبدأ يوم العمل؟'),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              'إذا كنتم تغلقون بعد منتصف الليل اختر ساعة بعد الإغلاق. مثال: 6 صباحاً = كل ما يُسجل حتى 5:59 فجراً '
              'يُحسب على ليلة العمل السابقة.',
              style: TextStyle(fontSize: 12.5, color: BrandColors.muted),
            ),
          ),
          for (final h in [0, 2, 3, 4, 5, 6, 7, 8])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(c, h),
              child: Row(
                children: [
                  Expanded(child: Text(dayStartLabel(h))),
                  if (h == current) const Icon(Icons.check, color: BrandColors.success),
                ],
              ),
            ),
        ],
      ),
    );
    if (v == null || v == current || !context.mounted) return;
    final ok = await confirmDialog(
      context,
      'تغيير بداية يوم العمل',
      'سيبدأ يوم العمل الساعة ${dayStartLabel(v)}، ويُعاد حساب يوم الصرفيات المسجلة سابقاً حسب وقتها '
          '(الأيام المُقفلة لا تتغير).',
      ok: 'تطبيق',
    );
    if (!ok || !context.mounted) return;
    var moved = 0;
    await guard(context, () async {
      moved = await ref.read(appProvider).services.settings.setDayStartHour(v);
      await ref.read(appProvider.notifier).changed(reloadSettings: true);
    });
    if (context.mounted) showSuccess(context, 'تم. أُعيد احتساب $moved صرفية على يوم عملها الصحيح.');
  }

  Future<void> _autoLock(BuildContext context, WidgetRef ref) async {
    final v = await showDialog<int>(
      context: context,
      builder: (c) => SimpleDialog(
        title: const Text('القفل التلقائي'),
        children: [
          for (final m in [1, 2, 5, 10, 30, 0])
            SimpleDialogOption(onPressed: () => Navigator.pop(c, m), child: Text(m == 0 ? 'معطل' : 'بعد $m دقائق')),
        ],
      ),
    );
    if (v == null || !context.mounted) return;
    await guard(context, () async {
      await ref.read(appProvider).services.settings.save({'auto_lock_minutes': '$v'});
      await ref.read(appProvider.notifier).changed(reloadSettings: true);
    });
  }

  Future<void> _changeMyPin(BuildContext context, WidgetRef ref) async {
    final st = ref.read(appProvider);
    final old = TextEditingController(), pin = TextEditingController(), pin2 = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('تغيير رمز PIN'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!(st.user?.isAdmin ?? false))
              TextField(
                controller: old,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'الرمز الحالي'),
              ),
            const SizedBox(height: 8),
            TextField(
              controller: pin,
              obscureText: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'الرمز الجديد'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: pin2,
              obscureText: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'تأكيد الرمز'),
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
    if (pin.text != pin2.text) return showError(context, 'الرمزان غير متطابقين.');
    await guard(
      context,
      () => st.services.auth.changePin(st.user!.id, pin.text, oldPin: old.text),
      success: 'تم تغيير الرمز',
    );
  }
}

// ------------------------------------------------------------- WhatsApp

class WhatsAppSettingsScreen extends ConsumerStatefulWidget {
  const WhatsAppSettingsScreen({super.key});
  @override
  ConsumerState<WhatsAppSettingsScreen> createState() => _WhatsAppSettingsScreenState();
}

class _WhatsAppSettingsScreenState extends ConsumerState<WhatsAppSettingsScreen> {
  late final _phone = TextEditingController(
    text: ref.read(appProvider).settings.whatsappNumber.isEmpty
        ? ''
        : '+${ref.read(appProvider).settings.whatsappNumber}',
  );
  late bool _business = ref.read(appProvider).settings.whatsappBusiness;
  late final _url = TextEditingController(text: ref.read(appProvider).settings.cloudBackendUrl ?? '');
  final _key = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(appProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('إعدادات واتساب')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          const SectionTitle('أ) المشاركة اليدوية (تعمل الآن)'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'بعد كل صرفية يُفتح واتساب ورسالة جاهزة؛ يضغط الموظف «إرسال». إذا لم يكن واتساب مثبتاً تُفتح قائمة المشاركة.',
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'رقم الاستلام (مثال: 07701234567)',
                      prefixIcon: Icon(Icons.phone),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('تفضيل WhatsApp Business'),
                    subtitle: const Text('يُفتح واتساب للأعمال إن كان مثبتاً'),
                    value: _business,
                    onChanged: (v) => setState(() => _business = v),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: () => guard(context, () async {
                            await st.services.settings.save({
                              'whatsapp_number': _phone.text,
                              'whatsapp_business': _business ? '1' : '0',
                            });
                            await ref.read(appProvider.notifier).changed(reloadSettings: true);
                          }, success: 'تم الحفظ'),
                          child: const Text('حفظ'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => guard(context, () async {
                            final n = SettingsService.normalizePhone(_phone.text) ?? '';
                            await WhatsAppShare.send(
                              'صرفيات الحجي\nرسالة تجريبية — الإعداد يعمل ✓',
                              phone: n,
                              preferBusiness: _business,
                            );
                          }),
                          child: const Text('رسالة تجريبية'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SectionTitle('ب) الإرسال التلقائي (اختياري — يحتاج إعداداً خارجياً)'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'الإرسال التلقائي بدون ضغط «إرسال» يتطلب حساب WhatsApp Business Cloud API من Meta وخادماً خاصاً بالمطعم يحتفظ بمفتاح Meta. '
                    'التطبيق لا يحتوي أي مفتاح لواتساب. يرسل التطبيق بيانات الصرفية إلى خادمكم فقط، والخادم يرسلها عبر Meta.',
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Text('الحالة: '),
                      (st.settings.cloudBackendUrl ?? '').isEmpty
                          ? const StatusChip('غير مُهيأ', BrandColors.muted)
                          : const StatusChip('مُهيأ — يعتمد على خادمكم', BrandColors.warning),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _url,
                    decoration: const InputDecoration(labelText: 'عنوان الخادم https://'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _key,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'مفتاح الجهاز لدى خادمكم (يُحفظ مشفراً)'),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: () => guard(context, () async {
                      await st.services.settings.save({'cloud_backend_url': _url.text});
                      if (_key.text.isNotEmpty) await CloudNotifier.saveDeviceKey(_key.text);
                      await ref.read(appProvider.notifier).changed(reloadSettings: true);
                    }, success: 'تم الحفظ'),
                    child: const Text('حفظ إعداد الإرسال التلقائي'),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'دليل الإعداد: docs/WHATSAPP.md في المستودع.',
                    style: TextStyle(fontSize: 12, color: BrandColors.muted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------------- categories

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(allCategoriesProvider);
    final st = ref.read(appProvider);
    Future<void> edit([ExpenseCategory? c]) async {
      final name = TextEditingController(text: c?.name ?? '');
      var icon = c?.icon ?? 'receipt';
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setS) => AlertDialog(
            title: Text(c == null ? 'فئة جديدة' : 'تعديل الفئة'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'اسم الفئة'),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final e in CategoryService.icons.entries)
                        ChoiceChip(
                          avatar: Icon(categoryIcon(e.key), size: 18),
                          label: Text(e.value),
                          selected: icon == e.key,
                          onSelected: (_) => setS(() => icon = e.key),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
            ],
          ),
        ),
      );
      if (ok != true || !context.mounted) return;
      await guard(context, () async {
        if (c == null) {
          await st.services.categories.create(name.text, icon);
        } else {
          await st.services.categories.update(c.id, name: name.text, icon: icon);
        }
        await ref.read(appProvider.notifier).changed();
      }, success: 'تم الحفظ');
    }

    return Scaffold(
      appBar: AppBar(title: const Text('فئات الصرف')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: BrandColors.gold,
        foregroundColor: BrandColors.navy,
        onPressed: () => edit(),
        icon: const Icon(Icons.add),
        label: const Text('فئة جديدة'),
      ),
      body: AsyncView(
        value: cats,
        data: (list) => ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
          children: [
            const Text(
              'الفئات التي لها عمليات سابقة لا تُحذف؛ يمكن تعطيلها واستعادتها في أي وقت.',
              style: TextStyle(color: BrandColors.muted),
            ),
            const SizedBox(height: 8),
            for (final c in list)
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: c.active ? BrandColors.navy : Colors.grey.shade300,
                    child: Icon(categoryIcon(c.icon), color: c.active ? BrandColors.gold : Colors.grey),
                  ),
                  title: Text(
                    c.name,
                    style: TextStyle(fontWeight: FontWeight.w700, color: c.active ? null : Colors.grey),
                  ),
                  subtitle: Text([if (c.isDefault) 'افتراضية', c.active ? 'فعالة' : 'معطلة'].join(' · ')),
                  onTap: () => edit(c),
                  trailing: Switch(
                    value: c.active,
                    onChanged: (v) => guard(context, () async {
                      await st.services.categories.update(c.id, active: v);
                      await ref.read(appProvider.notifier).changed();
                    }),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- users

class UsersScreen extends ConsumerStatefulWidget {
  const UsersScreen({super.key});
  @override
  ConsumerState<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends ConsumerState<UsersScreen> {
  @override
  Widget build(BuildContext context) {
    final st = ref.watch(appProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('المستخدمون')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: BrandColors.gold,
        foregroundColor: BrandColors.navy,
        onPressed: () => _create(context),
        icon: const Icon(Icons.person_add),
        label: const Text('مستخدم جديد'),
      ),
      body: FutureBuilder<List<AppUser>>(
        key: ValueKey(st.version),
        future: st.services.auth.users(),
        builder: (context, snap) {
          if (snap.hasError) return EmptyView(icon: Icons.lock, title: errorText(snap.error!));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
            children: [
              const Card(
                color: BrandColors.goldSoft,
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'المدير: كل الصلاحيات. الموظف: تسجيل الصرفيات والمبيعات وعرض السجل والتقارير والطباعة والمشاركة فقط. '
                    'التعديل والإلغاء والإعدادات والنسخ الاحتياطي للمدير.',
                    style: TextStyle(color: BrandColors.navy),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              for (final u in snap.data!)
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: u.isAdmin ? BrandColors.navy : BrandColors.goldSoft,
                      child: Icon(
                        u.isAdmin ? Icons.admin_panel_settings : Icons.person,
                        color: u.isAdmin ? BrandColors.gold : BrandColors.navy,
                      ),
                    ),
                    title: Text(
                      u.name,
                      style: TextStyle(fontWeight: FontWeight.w700, color: u.active ? null : Colors.grey),
                    ),
                    subtitle: Text(
                      '${u.role.label}${u.active ? '' : ' · موقوف'}${u.id == st.user?.id ? ' · أنت' : ''}',
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (v) => _action(context, u, v),
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'pin', child: Text('تعيين رمز PIN جديد')),
                        PopupMenuItem(value: 'role', child: Text(u.isAdmin ? 'تحويل إلى موظف' : 'تحويل إلى مدير')),
                        PopupMenuItem(value: 'active', child: Text(u.active ? 'إيقاف الحساب' : 'تفعيل الحساب')),
                        const PopupMenuItem(value: 'rename', child: Text('تغيير الاسم')),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _action(BuildContext context, AppUser u, String v) async {
    final st = ref.read(appProvider);
    switch (v) {
      case 'pin':
        final pin = await askReason(context, 'رمز PIN جديد لـ ${u.name}', hint: 'من 4 إلى 6 أرقام', action: 'حفظ');
        if (pin == null || !context.mounted) return;
        if (PinHasher.validate(pin) case final err?) return showError(context, err);
        await guard(context, () => st.services.auth.changePin(u.id, pin), success: 'تم تعيين الرمز');
      case 'role':
        await guard(context, () => st.services.auth.updateUser(u.id, role: u.isAdmin ? Role.employee : Role.admin));
      case 'active':
        await guard(context, () => st.services.auth.updateUser(u.id, active: !u.active));
      case 'rename':
        final n = await askReason(context, 'الاسم الجديد', hint: 'الاسم', action: 'حفظ');
        if (n == null || !context.mounted) return;
        await guard(context, () => st.services.auth.updateUser(u.id, name: n));
    }
    await ref.read(appProvider.notifier).changed();
  }

  Future<void> _create(BuildContext context) async {
    final name = TextEditingController(), pin = TextEditingController();
    var role = Role.employee;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => AlertDialog(
          title: const Text('مستخدم جديد'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'الاسم'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: pin,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(labelText: 'رمز PIN', counterText: ''),
              ),
              const SizedBox(height: 10),
              SegmentedButton<Role>(
                segments: const [
                  ButtonSegment(value: Role.employee, label: Text('موظف')),
                  ButtonSegment(value: Role.admin, label: Text('مدير')),
                ],
                selected: {role},
                onSelectionChanged: (s) => setS(() => role = s.first),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('إضافة')),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    await guard(context, () async {
      await ref.read(appProvider).services.auth.createUser(name.text, role, pin.text);
      await ref.read(appProvider.notifier).changed();
    }, success: 'تمت الإضافة');
  }
}

// ---------------------------------------------------------------- audit

class AuditScreen extends ConsumerWidget {
  const AuditScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(appProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('سجل التدقيق')),
      body: FutureBuilder<List<AuditEntry>>(
        future: st.services.ctx.uow.repos.audit.list(limit: 1000),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final list = snap.data!;
          if (list.isEmpty) return const EmptyView(icon: Icons.policy, title: 'السجل فارغ');
          return ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final a = list[i];
              return ListTile(
                dense: true,
                leading: const Icon(Icons.history_edu, color: BrandColors.navy),
                title: Text(
                  AuditEntry.actionLabels[a.action] ?? a.action,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${displayDate(a.at)} ${displayTime(a.at)} · ${a.userName ?? 'النظام'}'
                  '${a.reason != null ? '\nالسبب: ${a.reason}' : ''}',
                ),
              );
            },
          );
        },
      ),
    );
  }
}
