import 'package:flutter/material.dart';

/// Brand palette, exactly as specified.
class Brand {
  static const deepNavy = Color(0xFF101C2C);
  static const royalNavy = Color(0xFF17283D);
  static const gold = Color(0xFFC5A46D);
  static const ivory = Color(0xFFF3F0E9);
  static const white = Color(0xFFFFFFFF);
  static const gray = Color(0xFF6B7380);
  static const grayLight = Color(0xFFA3ABB9);
  // Darker gold used for text on light backgrounds (contrast).
  static const goldInk = Color(0xFF7A5F2C);
}

@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.text,
    required this.muted,
    required this.gold,
    required this.goldText,
    required this.onGold,
    required this.hero,
    required this.onHero,
  });

  final Color bg, surface, surfaceAlt, border, text, muted, gold, goldText, onGold, hero, onHero;

  static const light = AppColors(
    bg: Brand.ivory,
    surface: Brand.white,
    surfaceAlt: Color(0xFFEAE5DA),
    border: Color(0xFFDDD6C6),
    text: Brand.deepNavy,
    muted: Brand.gray,
    gold: Brand.gold,
    goldText: Brand.goldInk,
    onGold: Brand.deepNavy,
    hero: Brand.deepNavy,
    onHero: Brand.ivory,
  );

  static const dark = AppColors(
    bg: Brand.deepNavy,
    surface: Brand.royalNavy,
    surfaceAlt: Color(0xFF1E3250),
    border: Color(0xFF2A3F5C),
    text: Brand.ivory,
    muted: Brand.grayLight,
    gold: Brand.gold,
    goldText: Brand.gold,
    onGold: Brand.deepNavy,
    hero: Color(0xFF0B1522),
    onHero: Brand.ivory,
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      surfaceAlt: l(surfaceAlt, other.surfaceAlt),
      border: l(border, other.border),
      text: l(text, other.text),
      muted: l(muted, other.muted),
      gold: l(gold, other.gold),
      goldText: l(goldText, other.goldText),
      onGold: l(onGold, other.onGold),
      hero: l(hero, other.hero),
      onHero: l(onHero, other.onHero),
    );
  }
}

extension AppColorsX on BuildContext {
  AppColors get c => Theme.of(this).extension<AppColors>()!;
}

class AppTheme {
  static const body = 'PlexArabic';
  static const display = 'Amiri';

  static ThemeData light() => _build(Brightness.light, AppColors.light);
  static ThemeData dark() => _build(Brightness.dark, AppColors.dark);

  static ThemeData _build(Brightness b, AppColors c) {
    final scheme = ColorScheme(
      brightness: b,
      primary: b == Brightness.light ? Brand.deepNavy : Brand.gold,
      onPrimary: b == Brightness.light ? Brand.ivory : Brand.deepNavy,
      secondary: Brand.gold,
      onSecondary: Brand.deepNavy,
      error: const Color(0xFFB3423A),
      onError: Brand.white,
      surface: c.surface,
      onSurface: c.text,
    );
    TextStyle s(String f, double size, FontWeight w, {double h = 1.55, Color? color}) =>
        TextStyle(fontFamily: f, fontSize: size, fontWeight: w, height: h, color: color ?? c.text);
    final text = TextTheme(
      displaySmall: s(display, 38, FontWeight.w700, h: 1.3),
      headlineMedium: s(display, 30, FontWeight.w700, h: 1.3),
      headlineSmall: s(display, 24, FontWeight.w700, h: 1.35),
      titleLarge: s(body, 18, FontWeight.w600),
      titleMedium: s(body, 16, FontWeight.w600),
      titleSmall: s(body, 14, FontWeight.w500),
      bodyLarge: s(body, 16, FontWeight.w400, h: 1.7),
      bodyMedium: s(body, 14.5, FontWeight.w400, h: 1.7),
      bodySmall: s(body, 13, FontWeight.w400, h: 1.6, color: c.muted),
      labelLarge: s(body, 14, FontWeight.w600),
      labelMedium: s(body, 13, FontWeight.w500),
      labelSmall: s(body, 12, FontWeight.w500, color: c.muted),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      fontFamily: body,
      textTheme: text,
      dividerColor: c.border,
      splashFactory: InkRipple.splashFactory,
      extensions: [c],
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: Brand.deepNavy, borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontFamily: body, color: Brand.ivory, fontSize: 12.5),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        indicatorColor: Brand.gold.withValues(alpha: 0.28),
        labelTextStyle: WidgetStatePropertyAll(
            TextStyle(fontFamily: body, fontSize: 12, color: c.text, fontWeight: FontWeight.w500)),
        iconTheme: WidgetStatePropertyAll(IconThemeData(color: c.text)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Brand.deepNavy : c.muted),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Brand.gold : c.surfaceAlt),
        trackOutlineColor: WidgetStatePropertyAll(c.border),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll(
              TextStyle(fontFamily: body, fontSize: 13.5, fontWeight: FontWeight.w500)),
          foregroundColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.selected) ? Brand.deepNavy : c.text),
          backgroundColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.selected) ? Brand.gold : Colors.transparent),
          side: WidgetStatePropertyAll(BorderSide(color: c.border)),
        ),
      ),
    );
  }
}
