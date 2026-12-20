import '../../core/errors.dart';
import '../../core/format.dart';
import 'context.dart';

/// What happens right after an expense is saved.
enum AfterSaveAction {
  ask('اسألني كل مرة'),
  whatsapp('فتح واتساب مباشرة'),
  print('طباعة الوصل مباشرة'),
  none('لا شيء');

  final String label;
  const AfterSaveAction(this.label);
}

class AppSettings {
  final String restaurantName;
  final String? logoPath;
  final String whatsappNumber; // international format without +, e.g. 9647701234567
  final bool whatsappBusiness;
  final CurrencyStyle currency;
  final int autoLockMinutes;
  final AfterSaveAction afterSave;
  final bool notifyOnCancel;
  final String? cloudBackendUrl; // optional server for automatic WhatsApp Cloud API
  final int dayStartHour; // working day starts at this Baghdad hour
  const AppSettings({
    required this.restaurantName,
    required this.logoPath,
    required this.whatsappNumber,
    required this.whatsappBusiness,
    required this.currency,
    required this.autoLockMinutes,
    required this.afterSave,
    required this.notifyOnCancel,
    required this.cloudBackendUrl,
    required this.dayStartHour,
  });
}

class SettingsService {
  final AppContext ctx;
  SettingsService(this.ctx);

  Future<AppSettings> load() async {
    final m = await ctx.uow.repos.settings.all();
    final s = AppSettings(
      restaurantName: (m['restaurant_name']?.trim().isNotEmpty ?? false) ? m['restaurant_name']! : 'مطعم الحجي',
      logoPath: m['logo_path'],
      whatsappNumber: m['whatsapp_number'] ?? '',
      whatsappBusiness: m['whatsapp_business'] == '1',
      currency: CurrencyStyle.values.firstWhere((c) => c.name == m['currency'], orElse: () => CurrencyStyle.short),
      autoLockMinutes: int.tryParse(m['auto_lock_minutes'] ?? '') ?? 5,
      afterSave: AfterSaveAction.values.firstWhere((a) => a.name == m['after_save'], orElse: () => AfterSaveAction.ask),
      notifyOnCancel: m['notify_on_cancel'] != '0',
      cloudBackendUrl: m['cloud_backend_url'],
      dayStartHour: (int.tryParse(m['day_start_hour'] ?? '') ?? 0).clamp(0, 12),
    );
    currencyStyle = s.currency;
    ctx.dayStartHour = s.dayStartHour;
    return s;
  }

  /// Changes when the working day starts and re-assigns existing expenses
  /// (locked days are left untouched). Returns how many expenses moved.
  Future<int> setDayStartHour(int hour) async {
    ctx.requireAdmin('الإعدادات للمدير فقط.');
    if (hour < 0 || hour > 12) throw invalid('اختر ساعة بين 12 منتصف الليل و 12 ظهراً.');
    var moved = 0;
    await ctx.uow.transaction((r) async {
      await r.settings.set('day_start_hour', '$hour', ctx.nowIso);
      moved = await r.expenses.recomputeBusinessDates(hour);
      await ctx.audit(
        r,
        'day.start_hour',
        entity: 'app_settings',
        after: {'day_start_hour': hour, 'expenses_moved': moved},
      );
    });
    await load();
    return moved;
  }

  /// Normalises an Iraqi mobile number to international digits (964…).
  static String? normalizePhone(String input) {
    var d = parseAmount(input.replaceAll('+', ''))?.toString() ?? '';
    if (input.trim().isEmpty) return '';
    if (d.startsWith('00')) d = d.substring(2);
    if (d.startsWith('07') && d.length == 11) d = '964${d.substring(1)}';
    if (d.startsWith('7') && d.length == 10) d = '964$d';
    if (!RegExp(r'^\d{10,15}$').hasMatch(d)) return null;
    return d;
  }

  Future<void> save(Map<String, String?> values) async {
    ctx.requireAdmin('الإعدادات للمدير فقط.');
    final v = Map.of(values);
    if (v.containsKey('whatsapp_number')) {
      final n = normalizePhone(v['whatsapp_number'] ?? '');
      if (n == null) throw invalid('رقم واتساب غير صحيح. مثال: 07701234567');
      v['whatsapp_number'] = n;
    }
    if (v.containsKey('restaurant_name') && (v['restaurant_name']?.trim().length ?? 0) < 2) {
      throw invalid('اكتب اسم المطعم.');
    }
    if (v.containsKey('cloud_backend_url')) {
      final u = v['cloud_backend_url']?.trim() ?? '';
      if (u.isNotEmpty && !u.startsWith('https://')) throw invalid('عنوان الخادم يجب أن يبدأ بـ https://');
      v['cloud_backend_url'] = u.isEmpty ? null : u;
    }
    await ctx.uow.transaction((r) async {
      for (final e in v.entries) {
        await r.settings.set(e.key, e.value, ctx.nowIso);
      }
      await ctx.audit(r, 'settings.update', entity: 'app_settings', after: v);
    });
    await load();
  }
}
