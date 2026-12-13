import 'package:material_ui/material_ui.dart';

import '../constants/app_constants.dart';

/// Bundled typography styles utilizing Tajawal for Arabic ('ar')
/// and Inter & JetBrainsMono for English ('en').
class AppTypography {
  const AppTypography._();

  static const String fontFamily = AppConstants.interFontFamily;

  /// Resolves the primary font family based on active locale.
  static String fontFamilyFor(String? languageCode) {
    return languageCode == 'ar'
        ? AppConstants.tajawalFontFamily
        : AppConstants.interFontFamily;
  }

  /// Returns [TextStyle] configured with tabular figures for numbers, OTP, and timers.
  static TextStyle tabularFigures({
    TextStyle? base,
    String languageCode = 'en',
  }) {
    final family = languageCode == 'ar'
        ? AppConstants.tajawalFontFamily
        : AppConstants.jetBrainsMonoFontFamily;
    final style = base ?? TextStyle(fontFamily: family);
    return style.copyWith(
      fontFamily: family,
      fontFeatures: [const FontFeature.tabularFigures()],
    );
  }

  static TextTheme createTextTheme(
    Color primaryText,
    Color secondaryText, {
    String languageCode = 'en',
  }) {
    final family = fontFamilyFor(languageCode);
    final isLatin = languageCode != 'ar';

    return TextTheme(
      headlineLarge: TextStyle(
        fontFamily: family,
        fontSize: 28.0,
        fontWeight: FontWeight.w800,
        color: primaryText,
        letterSpacing: isLatin ? -0.7 : -0.5,
      ),
      headlineMedium: TextStyle(
        fontFamily: family,
        fontSize: 22.0,
        fontWeight: FontWeight.w700,
        color: primaryText,
        letterSpacing: isLatin ? -0.5 : 0.0,
      ),
      headlineSmall: TextStyle(
        fontFamily: family,
        fontSize: 24.0,
        fontWeight: FontWeight.w800,
        color: primaryText,
        letterSpacing: isLatin ? -0.6 : 0.0,
      ),
      titleLarge: TextStyle(
        fontFamily: family,
        fontSize: 18.0,
        fontWeight: FontWeight.w700,
        color: primaryText,
        letterSpacing: isLatin ? -0.4 : 0.0,
      ),
      titleMedium: TextStyle(
        fontFamily: family,
        fontSize: 16.0,
        fontWeight: FontWeight.w600,
        color: primaryText,
        letterSpacing: isLatin ? -0.3 : 0.0,
      ),
      titleSmall: TextStyle(
        fontFamily: family,
        fontSize: 14.0,
        fontWeight: FontWeight.w500,
        color: secondaryText,
        letterSpacing: isLatin ? -0.2 : 0.0,
      ),
      bodyLarge: TextStyle(
        fontFamily: family,
        fontSize: 16.0,
        fontWeight: FontWeight.normal,
        color: primaryText,
        letterSpacing: isLatin ? -0.2 : 0.0,
      ),
      bodyMedium: TextStyle(
        fontFamily: family,
        fontSize: 14.0,
        fontWeight: FontWeight.normal,
        color: secondaryText,
        letterSpacing: isLatin ? -0.2 : 0.0,
      ),
      bodySmall: TextStyle(
        fontFamily: family,
        fontSize: 12.0,
        fontWeight: FontWeight.normal,
        color: secondaryText,
        letterSpacing: isLatin ? -0.1 : 0.0,
      ),
      labelLarge: TextStyle(
        fontFamily: family,
        fontSize: 14.0,
        fontWeight: FontWeight.w700,
        color: primaryText,
        letterSpacing: isLatin ? -0.1 : 0.0,
      ),
      labelMedium: TextStyle(
        fontFamily: family,
        fontSize: 12.0,
        fontWeight: FontWeight.w500,
        color: secondaryText,
      ),
      labelSmall: TextStyle(
        fontFamily: family,
        fontSize: 11.0,
        fontWeight: FontWeight.w500,
        color: secondaryText,
        letterSpacing: isLatin ? 0.5 : 0.0,
      ),
      displayLarge: tabularFigures(
        base: TextStyle(
          fontSize: 40.0,
          fontWeight: FontWeight.w700,
          color: primaryText,
        ),
        languageCode: languageCode,
      ),
    );
  }
}

/// Bridge helper used by the 6 GraphSphere-derived theme builders to resolve
/// locale-aware offline typography from a [ColorScheme].
TextTheme getAppTextTheme(
  ColorScheme colorScheme, {
  String languageCode = 'en',
}) {
  return AppTypography.createTextTheme(
    colorScheme.onSurface,
    colorScheme.onSurfaceVariant,
    languageCode: languageCode,
  );
}
