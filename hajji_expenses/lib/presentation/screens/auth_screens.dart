import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/pin_hasher.dart';
import '../../domain/models.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'backup_screen.dart';

class _BrandHeader extends StatelessWidget {
  final String subtitle;
  const _BrandHeader(this.subtitle);
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          color: BrandColors.gold,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(color: BrandColors.gold.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 6)),
          ],
        ),
        child: const Icon(Icons.restaurant_rounded, color: BrandColors.navy, size: 42),
      ),
      const SizedBox(height: 14),
      const Text(
        'صرفيات الحجي',
        style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 4),
      Text(subtitle, style: TextStyle(color: Colors.white.withValues(alpha: 0.75))),
    ],
  );
}

class _NavyScaffold extends StatelessWidget {
  final Widget child;
  const _NavyScaffold({required this.child});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [BrandColors.navy, BrandColors.navy2],
        ),
      ),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: child),
          ),
        ),
      ),
    ),
  );
}

class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key});
  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  final _form = GlobalKey<FormState>();
  final _restaurant = TextEditingController(text: 'مطعم الحجي');
  final _name = TextEditingController();
  final _pin = TextEditingController();
  final _pin2 = TextEditingController();
  bool _busy = false;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final st = ref.read(appProvider);
    final ok = await guard(context, () async {
      final u = await st.services.auth.createFirstAdmin(_name.text, _pin.text, restaurantName: _restaurant.text);
      await ref.read(appProvider.notifier).loggedIn(u);
    });
    if (!ok && mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => _NavyScaffold(
    child: Column(
      children: [
        const _BrandHeader('الإعداد الأول — حساب المدير'),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _form,
              child: Column(
                children: [
                  TextFormField(
                    controller: _restaurant,
                    decoration: const InputDecoration(labelText: 'اسم المطعم', prefixIcon: Icon(Icons.storefront)),
                    validator: (v) => (v ?? '').trim().length < 2 ? 'اكتب اسم المطعم' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(labelText: 'اسم المدير', prefixIcon: Icon(Icons.person)),
                    validator: (v) => (v ?? '').trim().length < 2 ? 'اكتب الاسم' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _pin,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: 'رمز PIN (4–6 أرقام)',
                      prefixIcon: Icon(Icons.lock),
                      counterText: '',
                    ),
                    validator: (v) => PinHasher.validate(v ?? ''),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _pin2,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: 'تأكيد الرمز',
                      prefixIcon: Icon(Icons.lock_outline),
                      counterText: '',
                    ),
                    validator: (v) => v != _pin.text ? 'الرمزان غير متطابقين' : null,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _save,
                      icon: const Icon(Icons.check),
                      label: const Text('بدء الاستخدام'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _busy
                        ? null
                        : () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const BackupScreen(fromSetup: true)),
                          ),
                    icon: const Icon(Icons.restore),
                    label: const Text('لدي نسخة احتياطية — استعادة'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});
  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  List<AppUser> _users = const [];
  String? _selected;
  String _pin = '';
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final users = await ref.read(appProvider).services.auth.loginChoices();
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getString('last_user');
    if (!mounted) return;
    setState(() {
      _users = users;
      _selected = users.any((u) => u.id == last) ? last : (users.isEmpty ? null : users.first.id);
    });
  }

  Future<void> _submit() async {
    if (_selected == null || _pin.length < 4 || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final u = await ref.read(appProvider).services.auth.login(_selected!, _pin);
      await ref.read(appProvider.notifier).loggedIn(u);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = errorText(e);
        _pin = '';
        _busy = false;
      });
    }
  }

  void _tap(String d) {
    if (_busy) return;
    setState(() {
      _error = null;
      if (d == '⌫') {
        if (_pin.isNotEmpty) _pin = _pin.substring(0, _pin.length - 1);
      } else if (_pin.length < 6) {
        _pin += d;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final restaurant = ref.watch(appProvider).settings.restaurantName;
    return _NavyScaffold(
      child: Column(
        children: [
          _BrandHeader(restaurant),
          const SizedBox(height: 22),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final u in _users)
                Material(
                  color: _selected == u.id ? BrandColors.gold : Colors.white.withValues(alpha: 0.10),
                  shape: StadiumBorder(
                    side: BorderSide(color: Colors.white.withValues(alpha: _selected == u.id ? 0 : 0.25)),
                  ),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => setState(() {
                      _selected = u.id;
                      _pin = '';
                      _error = null;
                    }),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            u.isAdmin ? Icons.admin_panel_settings_rounded : Icons.person_rounded,
                            size: 18,
                            color: _selected == u.id ? BrandColors.navy : Colors.white70,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${u.name} · ${u.role.label}',
                            style: TextStyle(
                              color: _selected == u.id ? BrandColors.navy : Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 6; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < _pin.length ? BrandColors.gold : Colors.white.withValues(alpha: i < 4 ? 0.25 : 0.1),
                  ),
                ),
            ],
          ),
          SizedBox(
            height: 34,
            child: Center(
              child: _error == null
                  ? null
                  : Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFFFFB4A8), fontWeight: FontWeight.w600),
                    ),
            ),
          ),
          Directionality(
            textDirection: TextDirection.ltr,
            child: GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.6,
              children: [
                for (final d in ['1', '2', '3', '4', '5', '6', '7', '8', '9', '⌫', '0', '✓'])
                  Material(
                    color: d == '✓' ? BrandColors.gold : Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => d == '✓' ? _submit() : _tap(d),
                      child: Center(
                        child: d == '✓'
                            ? (_busy
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(strokeWidth: 2.5, color: BrandColors.navy),
                                    )
                                  : const Icon(Icons.login_rounded, color: BrandColors.navy, size: 28))
                            : d == '⌫'
                            ? const Icon(Icons.backspace_outlined, color: Colors.white)
                            : Text(
                                d,
                                style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700),
                              ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
