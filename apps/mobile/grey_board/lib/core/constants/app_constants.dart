/// Application-wide constants and default tokens for Greyboard.
class AppConstants {
  const AppConstants._();

  static const String appName = 'Greyboard';
  static const String appNameAr = 'جرايبورد';

  // Search & Pagination Defaults
  static const Duration searchDebounceDuration = Duration(milliseconds: 450);
  static const int searchMinLength = 2;
  static const int defaultPageSize = 10;

  // UI Durations
  static const Duration navigationDockAnimationDuration = Duration(
    milliseconds: 280,
  );

  // Bundled Offline Font Families
  static const String tajawalFontFamily = 'Tajawal';
  static const String interFontFamily = 'Inter';
  static const String jetBrainsMonoFontFamily = 'JetBrainsMono';
}
