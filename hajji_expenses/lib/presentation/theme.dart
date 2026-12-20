import 'package:flutter/material.dart';

/// Brand: deep navy with elegant gold accents on clean light surfaces.
class BrandColors {
  static const navy = Color(0xFF0F1E3D);
  static const navy2 = Color(0xFF1B2F5B);
  static const gold = Color(0xFFC9A227);
  static const goldSoft = Color(0xFFF4E9C6);
  static const background = Color(0xFFF5F6FA);
  static const success = Color(0xFF1E8E5A);
  static const danger = Color(0xFFC0392B);
  static const warning = Color(0xFFD9822B);
  static const ink = Color(0xFF1A2233);
  static const muted = Color(0xFF6B7385);

  // Validated categorical chart slots (blue / orange) — light & dark steps.
  static const chartSales = Color(0xFF2A78D6);
  static const chartExpenses = Color(0xFFEB6834);
  static const chartSalesDark = Color(0xFF3987E5);
  static const chartExpensesDark = Color(0xFFD95926);
}

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: BrandColors.navy,
    brightness: b,
    primary: dark ? const Color(0xFF9DB4E8) : BrandColors.navy,
    secondary: BrandColors.gold,
    surface: dark ? const Color(0xFF141A26) : Colors.white,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: 'Tajawal');
  final r14 = BorderRadius.circular(16);
  return base.copyWith(
    scaffoldBackgroundColor: dark ? const Color(0xFF0C111B) : BrandColors.background,
    textTheme: base.textTheme.apply(
      bodyColor: dark ? const Color(0xFFE6E9F0) : BrandColors.ink,
      displayColor: dark ? const Color(0xFFE6E9F0) : BrandColors.ink,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? const Color(0xFF141A26) : BrandColors.navy,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: const TextStyle(
        fontFamily: 'Tajawal',
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: dark ? const Color(0xFF161D2B) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: r14,
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.45)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF1B2333) : const Color(0xFFF8F9FC),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: BrandColors.gold, width: 1.6),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: dark ? BrandColors.gold : BrandColors.navy,
        foregroundColor: dark ? BrandColors.navy : Colors.white,
        minimumSize: const Size(64, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.w600),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? const Color(0xFF141A26) : Colors.white,
      indicatorColor: BrandColors.goldSoft,
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontFamily: 'Tajawal', fontSize: 12, fontWeight: FontWeight.w600),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant.withValues(alpha: 0.5), space: 1),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
    ),
  );
}

/// Icons for category keys stored in the database.
IconData categoryIcon(String key) => switch (key) {
  'workers' => Icons.engineering_rounded,
  'bread' => Icons.bakery_dining_rounded,
  'bakery' => Icons.breakfast_dining_rounded,
  'gas' => Icons.local_fire_department_rounded,
  'meat' => Icons.set_meal_rounded,
  'chicken' => Icons.egg_alt_rounded,
  'vegetables' => Icons.eco_rounded,
  'oil' => Icons.water_drop_rounded,
  'water' => Icons.local_drink_rounded,
  'cleaning' => Icons.cleaning_services_rounded,
  'transport' => Icons.local_shipping_rounded,
  'electricity' => Icons.bolt_rounded,
  'rent' => Icons.home_work_rounded,
  'maintenance' => Icons.build_rounded,
  'shopping' => Icons.shopping_basket_rounded,
  _ => Icons.receipt_long_rounded,
};
