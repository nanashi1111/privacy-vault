import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Custom color extension for colors not in the standard ColorScheme.
@immutable
class AppColorsExtension extends ThemeExtension<AppColorsExtension> {
  const AppColorsExtension({
    required this.surfaceContainerLowest,
    required this.surfaceBright,
  });

  final Color surfaceContainerLowest;
  final Color surfaceBright;

  @override
  AppColorsExtension copyWith({
    Color? surfaceContainerLowest,
    Color? surfaceBright,
  }) {
    return AppColorsExtension(
      surfaceContainerLowest:
          surfaceContainerLowest ?? this.surfaceContainerLowest,
      surfaceBright: surfaceBright ?? this.surfaceBright,
    );
  }

  @override
  AppColorsExtension lerp(covariant ThemeExtension<AppColorsExtension>? other, double t) {
    if (other is! AppColorsExtension) return this;
    return AppColorsExtension(
      surfaceContainerLowest:
          Color.lerp(surfaceContainerLowest, other.surfaceContainerLowest, t)!,
      surfaceBright: Color.lerp(surfaceBright, other.surfaceBright, t)!,
    );
  }
}

class AppTheme {
  AppTheme._();

  // ── Locale-aware font ─────────────────────────────────────────────────
  static String _currentLocale = 'en';

  static void setLocale(String languageCode) {
    _currentLocale = languageCode;
  }

  /// Returns a [TextStyle] using Lato for most locales but falls back to the
  /// system default font for Vietnamese (and other complex-script locales)
  /// whose diacritics render poorly with Lato.
  static TextStyle appFont({
    double? fontSize,
    FontWeight? fontWeight,
    FontStyle? fontStyle,
    Color? color,
    double? height,
    double? letterSpacing,
    TextDecoration? decoration,
  }) {
    if (_useSystemFont) {
      return TextStyle(
        fontSize: fontSize,
        fontWeight: fontWeight,
        fontStyle: fontStyle,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
        decoration: decoration,
      );
    }
    return GoogleFonts.lato(
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontStyle: fontStyle,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      decoration: decoration,
    );
  }

  static bool get _useSystemFont =>
      _currentLocale == 'vi' ||
      _currentLocale == 'th' ||
      _currentLocale == 'hi' ||
      _currentLocale == 'ar';

  // ── Theme color presets ───────────────────────────────────────────────
  static const Map<String, (Color primary, Color container)> themePresets = {
    'Teal':   (Color(0xFF44DDC1), Color(0xFF00BFA5)),
    'Blue':   (Color(0xFF42A5F5), Color(0xFF1976D2)),
    'Purple': (Color(0xFFB29BFF), Color(0xFF7C4DFF)),
    'Orange': (Color(0xFFFF8A65), Color(0xFFFF5722)),
    'Pink':   (Color(0xFFEC407A), Color(0xFFC2185B)),
    'Green':  (Color(0xFF66BB6A), Color(0xFF388E3C)),
    'Red':    (Color(0xFFEF5350), Color(0xFFD32F2F)),
    'Amber':  (Color(0xFFFFCA28), Color(0xFFFFA000)),
  };

  /// Returns the primary color for a given theme name.
  static Color primaryFor(String themeName) =>
      themePresets[themeName]?.$1 ?? themePresets['Teal']!.$1;

  /// Returns the primary container color for a given theme name.
  static Color primaryContainerFor(String themeName) =>
      themePresets[themeName]?.$2 ?? themePresets['Teal']!.$2;

  // ── Current theme tracking ─────────────────────────────────────────────
  static String _currentTheme = 'Teal';
  static bool _isDarkMode = true;

  /// Call this whenever the theme color changes so that static references
  /// like [primary] and [primaryContainer] return the correct color.
  static void setCurrentTheme(String themeName) {
    _currentTheme = themeName;
  }

  static void setDarkMode(bool isDark) {
    _isDarkMode = isDark;
  }

  static bool get isDarkMode => _isDarkMode;

  // ── Design system colors (dynamic — follow current theme & mode) ─────
  static Color get primary => primaryFor(_currentTheme);
  static Color get primaryContainer => primaryContainerFor(_currentTheme);
  static Color get secondary => _isDarkMode ? const Color(0xFFFFB59E) : const Color(0xFF7F2A0D);
  static Color get tertiary => _isDarkMode ? const Color(0xFFCDBDFF) : const Color(0xFF453778);

  static Color get surface => _isDarkMode ? const Color(0xFF131313) : const Color(0xFFF8F8F8);
  static Color get surfaceContainer => _isDarkMode ? const Color(0xFF201F1F) : const Color(0xFFEFEEEE);
  static Color get surfaceContainerHigh => _isDarkMode ? const Color(0xFF2A2A2A) : const Color(0xFFE6E5E5);
  static Color get surfaceContainerHighest => _isDarkMode ? const Color(0xFF353534) : const Color(0xFFDDDCDC);
  static Color get surfaceContainerLowest => _isDarkMode ? const Color(0xFF0E0E0E) : const Color(0xFFFFFFFF);
  static Color get surfaceBright => _isDarkMode ? const Color(0xFF393939) : const Color(0xFFF8F8F8);

  static Color get onSurface => _isDarkMode ? const Color(0xFFE5E2E1) : const Color(0xFF1C1B1B);
  static Color get onSurfaceVariant => _isDarkMode ? const Color(0xFFBBCAC4) : const Color(0xFF49544F);
  static Color get outlineVariant => _isDarkMode ? const Color(0xFF3C4A46) : const Color(0xFFBFC9C4);
  static Color get error => _isDarkMode ? const Color(0xFFFFB4AB) : const Color(0xFFBA1A1A);

  // ── ColorScheme ───────────────────────────────────────────────────────
  static ColorScheme _buildColorScheme(Color p, Color pc) {
    if (_isDarkMode) {
      return ColorScheme.dark(
        primary: p,
        primaryContainer: pc,
        onPrimary: const Color(0xFF003730),
        onPrimaryContainer: const Color(0xFFBBFFEE),
        secondary: secondary,
        onSecondary: const Color(0xFF3D1E10),
        secondaryContainer: const Color(0xFF5C3828),
        onSecondaryContainer: const Color(0xFFFFDBCF),
        tertiary: tertiary,
        onTertiary: const Color(0xFF2E2060),
        tertiaryContainer: const Color(0xFF453778),
        onTertiaryContainer: const Color(0xFFE8DEFF),
        error: error,
        onError: const Color(0xFF690005),
        errorContainer: const Color(0xFF93000A),
        onErrorContainer: const Color(0xFFFFDAD6),
        surface: surface,
        onSurface: onSurface,
        onSurfaceVariant: onSurfaceVariant,
        surfaceContainerLowest: surfaceContainerLowest,
        surfaceContainerLow: surfaceContainer,
        surfaceContainer: surfaceContainer,
        surfaceContainerHigh: surfaceContainerHigh,
        surfaceContainerHighest: surfaceContainerHighest,
        surfaceBright: surfaceBright,
        outline: outlineVariant,
        outlineVariant: outlineVariant,
        inverseSurface: onSurface,
        onInverseSurface: surface,
        inversePrimary: pc,
        shadow: Colors.black,
        scrim: Colors.black,
      );
    } else {
      return ColorScheme.light(
        primary: p,
        primaryContainer: pc,
        onPrimary: Colors.white,
        onPrimaryContainer: const Color(0xFF003730),
        secondary: secondary,
        onSecondary: Colors.white,
        secondaryContainer: const Color(0xFFFFDBCF),
        onSecondaryContainer: const Color(0xFF3D1E10),
        tertiary: tertiary,
        onTertiary: Colors.white,
        tertiaryContainer: const Color(0xFFE8DEFF),
        onTertiaryContainer: const Color(0xFF2E2060),
        error: error,
        onError: Colors.white,
        errorContainer: const Color(0xFFFFDAD6),
        onErrorContainer: const Color(0xFF410002),
        surface: surface,
        onSurface: onSurface,
        onSurfaceVariant: onSurfaceVariant,
        surfaceContainerLowest: surfaceContainerLowest,
        surfaceContainerLow: surfaceContainer,
        surfaceContainer: surfaceContainer,
        surfaceContainerHigh: surfaceContainerHigh,
        surfaceContainerHighest: surfaceContainerHighest,
        surfaceBright: surfaceBright,
        outline: outlineVariant,
        outlineVariant: outlineVariant,
        inverseSurface: const Color(0xFF313030),
        onInverseSurface: const Color(0xFFF4F0EF),
        inversePrimary: pc,
        shadow: Colors.black,
        scrim: Colors.black,
      );
    }
  }

  // ── ThemeData ─────────────────────────────────────────────────────────
  static ThemeData themeFor(String themeName) {
    final p = primaryFor(themeName);
    final pc = primaryContainerFor(themeName);
    return _buildTheme(p, pc);
  }

  /// Keep old name working for compatibility.
  static ThemeData darkThemeFor(String themeName) => themeFor(themeName);

  static ThemeData get darkTheme => _buildTheme(primary, primaryContainer);

  static ThemeData _buildTheme(Color p, Color pc) {
    final base = _isDarkMode
        ? ThemeData.dark(useMaterial3: true)
        : ThemeData.light(useMaterial3: true);
    final textTheme = _useSystemFont
        ? base.textTheme.apply(bodyColor: onSurface, displayColor: onSurface)
        : GoogleFonts.latoTextTheme(base.textTheme).apply(
            bodyColor: onSurface,
            displayColor: onSurface,
          );

    final cs = _buildColorScheme(p, pc);

    return base.copyWith(
      colorScheme: cs,
      scaffoldBackgroundColor: surface,
      textTheme: textTheme,
      primaryTextTheme: textTheme,

      // ── AppBar ──────────────────────────────────────────────────────
      appBarTheme: AppBarTheme(
        backgroundColor: surface.withAlpha(220),
        foregroundColor: onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: appFont(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: onSurface,
        ),
        iconTheme: IconThemeData(color: onSurface),
      ),

      // ── Drawer ────────────────────────────────────────────────────
      drawerTheme: DrawerThemeData(
        backgroundColor: surfaceContainer,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
        ),
      ),

      // ── Card — no border (No-Line rule) ───────────────────────────
      cardTheme: CardThemeData(
        color: surfaceContainerHigh,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
      ),

      // ── NavigationDrawer ──────────────────────────────────────────
      navigationDrawerTheme: NavigationDrawerThemeData(
        backgroundColor: surfaceContainer,
        elevation: 0,
        indicatorColor: p.withAlpha(26), // ~10%
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return appFont(
              color: p,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            );
          }
          return appFont(
            color: onSurfaceVariant,
            fontWeight: FontWeight.w400,
            fontSize: 14,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: p, size: 22);
          }
          return IconThemeData(color: onSurfaceVariant, size: 22);
        }),
      ),

      // ── Divider ───────────────────────────────────────────────────
      dividerTheme: DividerThemeData(
        color: outlineVariant,
        thickness: 0.5,
        space: 16,
      ),

      // ── ListTile ──────────────────────────────────────────────────
      listTileTheme: ListTileThemeData(
        iconColor: onSurfaceVariant,
        textColor: onSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      ),

      // ── Bottom Navigation ─────────────────────────────────────────
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surfaceContainer,
        selectedItemColor: p,
        unselectedItemColor: onSurfaceVariant,
        elevation: 0,
      ),

      // ── Dialog ────────────────────────────────────────────────────
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceContainerHigh,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide.none,
        ),
        titleTextStyle: appFont(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: onSurface,
        ),
      ),

      // ── Input Decoration ──────────────────────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceContainerHigh,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p, width: 1.5),
        ),
        hintStyle: appFont(color: onSurfaceVariant, fontSize: 14),
        labelStyle: appFont(color: onSurfaceVariant, fontSize: 14),
      ),

      // ── Elevated Button ───────────────────────────────────────────
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: pc,
          foregroundColor: const Color(0xFF003730),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: appFont(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // ── Icon ──────────────────────────────────────────────────────
      iconTheme: IconThemeData(color: onSurfaceVariant, size: 24),

      // ── Extensions ────────────────────────────────────────────────
      extensions: <ThemeExtension<dynamic>>[
        AppColorsExtension(
          surfaceContainerLowest: surfaceContainerLowest,
          surfaceBright: surfaceBright,
        ),
      ],
    );
  }
}
