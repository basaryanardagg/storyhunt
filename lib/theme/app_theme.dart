import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  AppSettings._();

  static final ValueNotifier<bool> darkMode = ValueNotifier<bool>(false);
  static final ValueNotifier<String> localeCode = ValueNotifier<String>('tr');
  static final ValueNotifier<bool> soundEnabled = ValueNotifier<bool>(true);
  static final ValueNotifier<bool> hapticsEnabled = ValueNotifier<bool>(true);

  static bool get isDarkMode => darkMode.value;
  static bool get isEnglish => localeCode.value == 'en';
  static bool get isSoundEnabled => soundEnabled.value;
  static bool get isHapticsEnabled => hapticsEnabled.value;

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    darkMode.value = prefs.getBool('night_mode') ?? false;
    localeCode.value = prefs.getString('locale_code') ?? 'tr';
    soundEnabled.value = prefs.getBool('sound_enabled') ?? true;
    hapticsEnabled.value = prefs.getBool('haptics_enabled') ?? true;
  }

  static Future<void> setDarkMode(bool value) async {
    darkMode.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('night_mode', value);
  }

  static Future<void> setLocale(String value) async {
    localeCode.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('locale_code', value);
  }

  static Future<void> setSoundEnabled(bool value) async {
    soundEnabled.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sound_enabled', value);
  }

  static Future<void> setHapticsEnabled(bool value) async {
    hapticsEnabled.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('haptics_enabled', value);
  }

  static String t(String turkish, String english) =>
      isEnglish ? english : turkish;
}

class AppTheme {
  AppTheme._();

  // StoryHunt Paleti: Gece Laciverti - Kraliyet Çiviti - Altın - Büyüteç Mavisi - Parşömen
  static const Color midnight = Color(0xFF0B1328);
  static const Color midnightSurface = Color(0xFF121C38);
  static const Color midnightHigh = Color(0xFF18254A);
  static const Color midnightHighest = Color(0xFF20305E);
  static const Color indigoDeep = Color(0xFF1B1F4B);
  static const Color indigoMid = Color(0xFF2B2266);

  static const Color parchment = Color(0xFFF7F3EA);
  static const Color ivory = Color(0xFFFFFDF8);
  static const Color ink = Color(0xFF141933);

  static const Color gold = Color(0xFFF4C44E);
  static const Color goldRich = Color(0xFFD4941F);
  static const Color goldDeep = Color(0xFF7A4F04);
  static const Color goldTintLight = Color(0xFFFBF0D2);
  static const Color goldTintDark = Color(0xFF28224A);

  static const Color cyanGlow = Color(0xFF5AC8FA);
  static const Color steelBlue = Color(0xFF2E74B5);

  static const Color headerForeground = ivory;

  static const Color successLight = Color(0xFF15803D);
  static const Color successDark = Color(0xFF4ADE80);
  static const Color amber = Color(0xFFF59E0B);
  static const Color error = Color(0xFFE5484D);

  static ThemeData light() => _theme(Brightness.light);
  static ThemeData dark() => _theme(Brightness.dark);

  static ThemeData _theme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final base = ColorScheme.fromSeed(
      seedColor: indigoMid,
      brightness: brightness,
    );

    final colorScheme = base.copyWith(
      primary: isDark ? gold : indigoDeep,
      onPrimary: isDark ? midnight : ivory,
      primaryContainer: isDark ? goldTintDark : goldTintLight,
      onPrimaryContainer: isDark ? gold : goldDeep,
      secondary: isDark ? cyanGlow : goldRich,
      onSecondary: midnight,
      secondaryContainer: isDark
          ? const Color(0xFF163154)
          : const Color(0xFFE1EEF9),
      onSecondaryContainer: isDark ? cyanGlow : const Color(0xFF1A436B),
      tertiary: isDark ? cyanGlow : steelBlue,
      onTertiary: isDark ? midnight : ivory,
      surface: isDark ? midnight : parchment,
      onSurface: isDark ? const Color(0xFFF5F1E6) : ink,
      onSurfaceVariant: isDark
          ? const Color(0xFFA0AAC8)
          : const Color(0xFF545C78),
      surfaceContainerLow: isDark ? midnightSurface : ivory,
      surfaceContainer: isDark ? midnightSurface : const Color(0xFFF0EAE0),
      surfaceContainerHigh: isDark ? midnightHigh : const Color(0xFFE7DFD2),
      surfaceContainerHighest: isDark
          ? midnightHighest
          : const Color(0xFFEDE6D9),
      error: error,
      onError: ivory,
      outline: isDark ? const Color(0xFF2E3D6B) : const Color(0xFFCEC5B4),
      outlineVariant: isDark
          ? const Color(0xFF212E54)
          : const Color(0xFFE2D9C8),
      shadow: midnight,
      scrim: midnight,
    );

    final baseText = GoogleFonts.interTextTheme(
      ThemeData(brightness: brightness, colorScheme: colorScheme).textTheme,
    );
    final display = GoogleFonts.spaceGroteskTextTheme(baseText).copyWith(
      displayLarge: GoogleFonts.spaceGrotesk(
        fontSize: 52,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.0,
        color: colorScheme.onSurface,
      ),
      headlineLarge: GoogleFonts.spaceGrotesk(
        fontSize: 34,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.7,
        color: colorScheme.onSurface,
      ),
      headlineMedium: GoogleFonts.spaceGrotesk(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: colorScheme.onSurface,
      ),
      titleLarge: GoogleFonts.spaceGrotesk(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: colorScheme.onSurface,
      ),
      titleMedium: GoogleFonts.spaceGrotesk(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.25,
        color: colorScheme.onSurface,
      ),
      titleSmall: GoogleFonts.spaceGrotesk(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: colorScheme.onSurface,
      ),
    );
    final textTheme = display.copyWith(
      bodyLarge: GoogleFonts.inter(
        fontSize: 16,
        height: 1.5,
        color: colorScheme.onSurface,
      ),
      bodyMedium: GoogleFonts.inter(
        fontSize: 14,
        height: 1.45,
        color: colorScheme.onSurface,
      ),
      bodySmall: GoogleFonts.inter(
        fontSize: 12,
        height: 1.35,
        color: colorScheme.onSurfaceVariant,
      ),
      labelLarge: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: colorScheme.onSurface,
      ),
      labelMedium: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: colorScheme.onSurface,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      textTheme: textTheme,
      cardTheme: CardThemeData(
        color: colorScheme.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          foregroundColor: colorScheme.onSurface,
          side: BorderSide(color: colorScheme.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: isDark ? gold : indigoDeep,
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        hintStyle: TextStyle(
          color: colorScheme.onSurfaceVariant,
          fontFamily: GoogleFonts.inter().fontFamily,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isDark ? gold : steelBlue,
            width: 2,
          ),
        ),
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        titleTextStyle: GoogleFonts.spaceGrotesk(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: colorScheme.onSurface,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
      ),
    );
  }
}
