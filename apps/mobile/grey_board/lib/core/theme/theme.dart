import 'package:collection/collection.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'light_theme.dart';
import 'midnight_nordic_theme.dart';
import 'obsidian_plum_theme.dart';
import 'oled_theme.dart';
import 'warm_espresso_theme.dart';

export 'app_colors.dart';
export 'app_icons.dart';
export 'app_spacing.dart';
export 'app_typography.dart';
export 'glass_theme.dart';
export 'light_theme.dart';
export 'midnight_nordic_theme.dart';
export 'native_theme_bridge.dart';
export 'obsidian_plum_theme.dart';
export 'oled_theme.dart';
export 'warm_espresso_theme.dart';

/// Greyboard theme suite: Light (`apps/web`), pure OLED (`#000000`), and
/// Settings-only signature palettes (`obsidianPlum`, `warmEspresso`, `midnightNordic`).
enum AppThemeMode {
  light,
  dark,
  obsidianPlum,
  warmEspresso,
  midnightNordic;

  /// Alias for [AppThemeMode.dark] (pure `#000000` OLED theme).
  static const AppThemeMode oled = AppThemeMode.dark;

  bool get isCore => this == light || this == dark;
  bool get isSignature => !isCore;
  bool get isDark => this != light;

  /// Canonical key sent to [NativeThemeBridge] for Android cold-start splash sync.
  String get nativeBridgeKey => switch (this) {
    AppThemeMode.light => 'light',
    AppThemeMode.dark => 'oled',
    AppThemeMode.obsidianPlum => 'obsidianPlum',
    AppThemeMode.warmEspresso => 'warmEspresso',
    AppThemeMode.midnightNordic => 'midnightNordic',
  };

  static AppThemeMode fromString(String? value) {
    if (value == null || value.trim().isEmpty) return AppThemeMode.light;
    final normalized = value.trim();
    if (normalized == 'oled') {
      return AppThemeMode.dark;
    }
    if (normalized == 'obsidian_plum') return AppThemeMode.obsidianPlum;
    if (normalized == 'warm_espresso') return AppThemeMode.warmEspresso;
    if (normalized == 'midnight_nordic') return AppThemeMode.midnightNordic;
    return AppThemeMode.values.firstWhereOrNull((e) => e.name == normalized) ??
        AppThemeMode.light;
  }
}

/// Backwards compatibility alias for [AppThemeMode].
typedef AppThemeType = AppThemeMode;

class AppTheme {
  const AppTheme._();

  static void initialize() {
    // Pure bundled Inter, Tajawal, and JetBrainsMono fonts are used offline
    // with zero runtime network fetching.
  }

  /// System UI overlay style ensuring OS status bar and navigation bar match
  /// the active theme across Light, OLED, and signature palettes.
  static SystemUiOverlayStyle getSystemOverlayStyle(AppThemeMode type) {
    if (type == AppThemeMode.light) {
      return const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.lightBackground,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
      );
    }

    final navColor = switch (type) {
      AppThemeMode.light => AppColors.lightBackground,
      AppThemeMode.dark => AppColors.oledBackground,
      AppThemeMode.obsidianPlum => AppColors.obsidianPlumStep1,
      AppThemeMode.warmEspresso => AppColors.warmEspressoStep1,
      AppThemeMode.midnightNordic => AppColors.midnightNordicStep1,
    };

    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: navColor,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarDividerColor: Colors.transparent,
    );
  }

  static ThemeData getThemeData(
    AppThemeMode type, {
    String languageCode = 'en',
  }) {
    switch (type) {
      case AppThemeMode.light:
        return buildLightTheme(languageCode: languageCode);
      case AppThemeMode.dark:
        return buildOledTheme(languageCode: languageCode);
      case AppThemeMode.obsidianPlum:
        return buildObsidianPlumTheme(languageCode: languageCode);
      case AppThemeMode.warmEspresso:
        return buildWarmEspressoTheme(languageCode: languageCode);
      case AppThemeMode.midnightNordic:
        return buildMidnightNordicTheme(languageCode: languageCode);
    }
  }

  static ThemeData getTheme(AppThemeMode type, {String languageCode = 'en'}) =>
      getThemeData(type, languageCode: languageCode);

  static ThemeData get lightTheme => buildLightTheme();
  static ThemeData get darkTheme => buildOledTheme();
  static ThemeData get oledTheme => darkTheme;
  static ThemeData get obsidianPlumTheme => buildObsidianPlumTheme();
  static ThemeData get warmEspressoTheme => buildWarmEspressoTheme();
  static ThemeData get midnightNordicTheme => buildMidnightNordicTheme();
}

/// Theme resolution extensions for [ThemeData].
extension ThemeDataX on ThemeData {
  bool get isDark => brightness == Brightness.dark;
  bool get isOled => scaffoldBackgroundColor == AppColors.oledBackground;

  AppThemeMode get appThemeType {
    if (scaffoldBackgroundColor == AppColors.oledBackground) {
      return AppThemeMode.dark;
    }
    if (scaffoldBackgroundColor == AppColors.obsidianPlumStep1) {
      return AppThemeMode.obsidianPlum;
    }
    if (scaffoldBackgroundColor == AppColors.warmEspressoStep1) {
      return AppThemeMode.warmEspresso;
    }
    if (scaffoldBackgroundColor == AppColors.midnightNordicStep1) {
      return AppThemeMode.midnightNordic;
    }
    return AppThemeMode.light;
  }
}

/// Theme resolution extensions for [BuildContext].
extension ThemeContextX on BuildContext {
  ThemeData get theme => Theme.of(this);
  bool get isDark => theme.isDark;
  bool get isOled => theme.isOled;
  AppThemeMode get appThemeType => theme.appThemeType;

  Color get cardColor => theme.cardColor;
  Color get borderColor => theme.dividerColor;
  Color get subCardColor => theme.colorScheme.surfaceContainerHighest;
}
