import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'presentation/providers.dart';
import 'presentation/screens/auth_screens.dart';
import 'presentation/screens/home_shell.dart';
import 'presentation/theme.dart';

class AlHajjiApp extends ConsumerStatefulWidget {
  const AlHajjiApp({super.key});
  @override
  ConsumerState<AlHajjiApp> createState() => _AlHajjiAppState();
}

class _AlHajjiAppState extends ConsumerState<AlHajjiApp> with WidgetsBindingObserver {
  Timer? _idle;
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _idle?.cancel();
    super.dispose();
  }

  Duration get _lockAfter => Duration(minutes: ref.read(appProvider).settings.autoLockMinutes);

  void _resetIdle() {
    _idle?.cancel();
    if (ref.read(appProvider).user == null || _lockAfter == Duration.zero) return;
    _idle = Timer(_lockAfter, () => ref.read(appProvider.notifier).lock());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused) _pausedAt = DateTime.now();
    if (s == AppLifecycleState.resumed && _pausedAt != null) {
      if (_lockAfter > Duration.zero && DateTime.now().difference(_pausedAt!) >= _lockAfter) {
        ref.read(appProvider.notifier).lock();
      }
      _pausedAt = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(appProvider);
    if (st.user != null) _resetIdle();
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _resetIdle(),
      child: MaterialApp(
        title: 'صرفيات الحجي',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar', 'IQ'),
        supportedLocales: const [Locale('ar', 'IQ'), Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: ThemeMode.light,
        home: !st.setUp
            ? const SetupScreen()
            : st.user == null
            ? const LockScreen()
            : const HomeShell(),
      ),
    );
  }
}
