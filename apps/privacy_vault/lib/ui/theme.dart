import 'package:flutter/material.dart';

/// Design system ported from CalcSafe mobile (`lib/theme/app_theme.dart`):
/// same color presets, dark/light surfaces, 12–20 px radii, filled
/// borderless inputs. Kept in sync by hand — change both together.
///
/// Typography: the platform's system sans-serif (San Francisco on macOS,
/// Segoe UI on Windows, fontconfig's default sans on Linux). `null` lets
/// Flutter pick it; the fallback list covers Linux setups without Roboto.
const String? fontFamily = null;
const fontFallback = <String>['Noto Sans', 'DejaVu Sans', 'Liberation Sans', 'sans-serif'];

/// (primary, primaryContainer) per theme color — identical to mobile.
const themePresets = <String, (Color, Color)>{
  'Teal': (Color(0xFF44DDC1), Color(0xFF00BFA5)),
  'Blue': (Color(0xFF42A5F5), Color(0xFF1976D2)),
  'Purple': (Color(0xFFB29BFF), Color(0xFF7C4DFF)),
  'Orange': (Color(0xFFFF8A65), Color(0xFFFF5722)),
  'Pink': (Color(0xFFEC407A), Color(0xFFC2185B)),
  'Green': (Color(0xFF66BB6A), Color(0xFF388E3C)),
  'Red': (Color(0xFFEF5350), Color(0xFFD32F2F)),
  'Amber': (Color(0xFFFFCA28), Color(0xFFFFA000)),
};

/// Category colors used by mobile's vault home (Pictures / Videos / Files).
const videosColor = Color(0xFF8B2500);
const filesColor = Color(0xFF7B5EA7);

/// Calculator disguise styles — identical to mobile's `CalcStyle.all`.
class CalcStyle {
  const CalcStyle(this.name, this.operatorBg, this.equalsBg, this.equalsText);
  final String name;
  final Color operatorBg;
  final Color equalsBg;
  final Color equalsText;

  static const all = [
    CalcStyle('Classic', Color(0xFF00BFA5), Color(0xFF44DDC1), Color(0xFF131313)),
    CalcStyle('Ocean', Color(0xFF1565C0), Color(0xFF42A5F5), Colors.white),
    CalcStyle('Sunset', Color(0xFFE65100), Color(0xFFFF9800), Colors.white),
    CalcStyle('Berry', Color(0xFF7B1FA2), Color(0xFFBA68C8), Colors.white),
    CalcStyle('Rose', Color(0xFFC2185B), Color(0xFFEC407A), Colors.white),
    CalcStyle('Forest', Color(0xFF2E7D32), Color(0xFF66BB6A), Colors.white),
    CalcStyle('Midnight', Color(0xFF263238), Color(0xFF546E7A), Colors.white),
    CalcStyle('Crimson', Color(0xFFB71C1C), Color(0xFFEF5350), Colors.white),
    CalcStyle('Amber', Color(0xFFF57F17), Color(0xFFFFCA28), Color(0xFF131313)),
    CalcStyle('Slate', Color(0xFF37474F), Color(0xFF90A4AE), Color(0xFF131313)),
    CalcStyle('Coral', Color(0xFFD84315), Color(0xFFFF8A65), Colors.white),
    CalcStyle('Indigo', Color(0xFF283593), Color(0xFF5C6BC0), Colors.white),
  ];

  static CalcStyle byName(String name) =>
      all.firstWhere((s) => s.name == name, orElse: () => all.first);
}

class _Surfaces {
  const _Surfaces(this.dark);
  final bool dark;
  Color get surface => dark ? const Color(0xFF131313) : const Color(0xFFF8F8F8);
  Color get container => dark ? const Color(0xFF201F1F) : const Color(0xFFEFEEEE);
  Color get high => dark ? const Color(0xFF2A2A2A) : const Color(0xFFE6E5E5);
  Color get highest => dark ? const Color(0xFF353534) : const Color(0xFFDDDCDC);
  Color get lowest => dark ? const Color(0xFF0E0E0E) : const Color(0xFFFFFFFF);
  Color get bright => dark ? const Color(0xFF393939) : const Color(0xFFF8F8F8);
  Color get onSurface => dark ? const Color(0xFFE5E2E1) : const Color(0xFF1C1B1B);
  Color get onVariant => dark ? const Color(0xFFBBCAC4) : const Color(0xFF49544F);
  Color get outline => dark ? const Color(0xFF3C4A46) : const Color(0xFFBFC9C4);
  Color get error => dark ? const Color(0xFFFFB4AB) : const Color(0xFFBA1A1A);
  Color get secondary => dark ? const Color(0xFFFFB59E) : const Color(0xFF7F2A0D);
  Color get tertiary => dark ? const Color(0xFFCDBDFF) : const Color(0xFF453778);
}

ThemeData buildTheme(Brightness b, {String themeColor = 'Teal'}) {
  final dark = b == Brightness.dark;
  final s = _Surfaces(dark);
  final (p, pc) = themePresets[themeColor] ?? themePresets['Teal']!;

  final cs = dark
      ? ColorScheme.dark(
          primary: p,
          primaryContainer: pc,
          onPrimary: const Color(0xFF003730),
          onPrimaryContainer: Colors.white,
          secondary: s.secondary,
          secondaryContainer: p.withAlpha(38),
          onSecondaryContainer: p,
          tertiary: s.tertiary,
          error: s.error,
          errorContainer: const Color(0xFF93000A),
          surface: s.surface,
          onSurface: s.onSurface,
          onSurfaceVariant: s.onVariant,
          surfaceContainerLowest: s.lowest,
          surfaceContainerLow: s.container,
          surfaceContainer: s.container,
          surfaceContainerHigh: s.high,
          surfaceContainerHighest: s.highest,
          surfaceBright: s.bright,
          outline: s.outline,
          outlineVariant: s.outline,
          inverseSurface: s.onSurface,
          onInverseSurface: s.surface,
          inversePrimary: pc,
        )
      : ColorScheme.light(
          primary: pc,
          primaryContainer: pc,
          onPrimary: Colors.white,
          onPrimaryContainer: Colors.white,
          secondary: s.secondary,
          secondaryContainer: pc.withAlpha(31),
          onSecondaryContainer: pc,
          tertiary: s.tertiary,
          error: s.error,
          surface: s.surface,
          onSurface: s.onSurface,
          onSurfaceVariant: s.onVariant,
          surfaceContainerLowest: s.lowest,
          surfaceContainerLow: s.container,
          surfaceContainer: s.container,
          surfaceContainerHigh: s.high,
          surfaceContainerHighest: s.highest,
          surfaceBright: s.bright,
          outline: s.outline,
          outlineVariant: s.outline,
          inverseSurface: const Color(0xFF313030),
          onInverseSurface: const Color(0xFFF4F0EF),
          inversePrimary: p,
        );

  final base = ThemeData(useMaterial3: true, brightness: b, fontFamilyFallback: fontFallback);
  final text = base.textTheme.apply(
    fontFamilyFallback: fontFallback,
    bodyColor: s.onSurface,
    displayColor: s.onSurface,
  );
  final radius12 = BorderRadius.circular(12);

  return base.copyWith(
    colorScheme: cs,
    scaffoldBackgroundColor: s.surface,
    textTheme: text,
    primaryTextTheme: text,
    visualDensity: VisualDensity.standard,
    appBarTheme: AppBarTheme(
      backgroundColor: s.surface,
      foregroundColor: s.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
          fontFamily: fontFamily, fontSize: 18, fontWeight: FontWeight.w600, color: s.onSurface),
    ),
    cardTheme: CardThemeData(
      color: s.high,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
    ),
    dividerTheme: DividerThemeData(color: s.outline, thickness: 0.5, space: 16),
    listTileTheme: ListTileThemeData(
      iconColor: s.onVariant,
      textColor: s.onSurface,
      shape: RoundedRectangleBorder(borderRadius: radius12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: s.high,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: TextStyle(
          fontFamily: fontFamily, fontSize: 20, fontWeight: FontWeight.w600, color: s.onSurface),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: s.high,
      isDense: true,
      border: OutlineInputBorder(borderRadius: radius12, borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: radius12, borderSide: BorderSide.none),
      disabledBorder: OutlineInputBorder(borderRadius: radius12, borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: radius12, borderSide: BorderSide(color: p, width: 1.5)),
      errorBorder: OutlineInputBorder(borderRadius: radius12, borderSide: BorderSide(color: s.error)),
      hintStyle: TextStyle(color: s.onVariant, fontSize: 14),
      labelStyle: TextStyle(color: s.onVariant, fontSize: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: pc,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 44),
        shape: RoundedRectangleBorder(borderRadius: radius12),
        textStyle: const TextStyle(fontFamily: fontFamily, fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p,
        minimumSize: const Size(64, 44),
        side: BorderSide(color: s.outline),
        shape: RoundedRectangleBorder(borderRadius: radius12),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: p)),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: pc,
      foregroundColor: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((st) => st.contains(WidgetState.selected) ? Colors.white : s.onVariant),
      trackColor: WidgetStateProperty.resolveWith((st) => st.contains(WidgetState.selected) ? pc : s.highest),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: s.highest,
      contentTextStyle: TextStyle(fontFamily: fontFamily, color: s.onSurface),
      shape: RoundedRectangleBorder(borderRadius: radius12),
      behavior: SnackBarBehavior.floating,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: s.high,
      shape: RoundedRectangleBorder(borderRadius: radius12),
    ),
    tooltipTheme: const TooltipThemeData(waitDuration: Duration(milliseconds: 500)),
  );
}
