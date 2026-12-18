import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFF2F6FED);
  static const primaryDark = Color(0xFF1E4FCC);
  static const income = Color(0xFF16A34A);
  static const incomeSoft = Color(0xFFE7F8EF);
  static const expense = Color(0xFFEF4B5B);
  static const expenseSoft = Color(0xFFFDECEE);
  static const navy = Color(0xFF1B3A7A);
  static const gold = Color(0xFFF6C445);
  static const goldSoft = Color(0xFFFFF6E6);
}

@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.card,
    required this.text,
    required this.muted,
    required this.line,
    required this.fieldLine,
    required this.soft,
    required this.field,
    required this.nav,
  });

  final Color background;
  final Color card;
  final Color text;
  final Color muted;
  final Color line;
  final Color fieldLine;
  final Color soft;
  final Color field;
  final Color nav;

  static const light = AppPalette(
    background: Color(0xFFF4F7FB),
    card: Colors.white,
    text: Color(0xFF0F172A),
    muted: Color(0xFF64748B),
    line: Color(0xFFE6EBF2),
    fieldLine: Color(0xFF94A3B8),
    soft: Color(0xFFEEF4FF),
    field: Color(0xFFF3F6FB),
    nav: Colors.white,
  );

  static const dark = AppPalette(
    background: Color(0xFF0B1220),
    card: Color(0xFF162033),
    text: Color(0xFFF8FAFC),
    muted: Color(0xFF94A3B8),
    line: Color(0xFF26344A),
    fieldLine: Color(0xFF7C8BA3),
    soft: Color(0xFF1C2C48),
    field: Color(0xFF1C2940),
    nav: Color(0xFF121A2B),
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? card,
    Color? text,
    Color? muted,
    Color? line,
    Color? fieldLine,
    Color? soft,
    Color? field,
    Color? nav,
  }) {
    return AppPalette(
      background: background ?? this.background,
      card: card ?? this.card,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      line: line ?? this.line,
      fieldLine: fieldLine ?? this.fieldLine,
      soft: soft ?? this.soft,
      field: field ?? this.field,
      nav: nav ?? this.nav,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      card: Color.lerp(card, other.card, t)!,
      text: Color.lerp(text, other.text, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      line: Color.lerp(line, other.line, t)!,
      fieldLine: Color.lerp(fieldLine, other.fieldLine, t)!,
      soft: Color.lerp(soft, other.soft, t)!,
      field: Color.lerp(field, other.field, t)!,
      nav: Color.lerp(nav, other.nav, t)!,
    );
  }
}

extension PaletteContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}

class AppTheme {
  static ThemeData light() => _build(Brightness.light, AppPalette.light);
  static ThemeData dark() => _build(Brightness.dark, AppPalette.dark);

  static ThemeData _build(Brightness brightness, AppPalette palette) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
      primary: AppColors.primary,
      surface: palette.card,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'PlusJakartaSans',
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.background,
      splashColor: AppColors.primary.withValues(alpha: 0.08),
      highlightColor: Colors.transparent,
      dividerColor: palette.line,
      extensions: [palette],
      dialogTheme: DialogThemeData(
        backgroundColor: palette.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: palette.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.field,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        labelStyle: TextStyle(color: palette.muted),
        hintStyle: TextStyle(color: palette.muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.fieldLine, width: 1.4),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.fieldLine, width: 1.4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.expense),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.expense, width: 1.6),
        ),
      ),
    );
  }
}
