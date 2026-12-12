// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Greyboard';

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get confirm => 'Confirm';

  @override
  String get discard => 'Discard';

  @override
  String get retry => 'Retry';

  @override
  String get close => 'Close';

  @override
  String get searchHint => 'Search...';

  @override
  String get backButtonTooltip => 'Back';

  @override
  String get languageToggleTooltip => 'Switch language';

  @override
  String get language => 'Language';

  @override
  String get selectLanguage => 'Select Language';

  @override
  String get appearance => 'Appearance';

  @override
  String get themeMode => 'Theme Mode';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDarkOled => 'OLED';

  @override
  String get signaturePalettes => 'Signature Palettes';

  @override
  String get themeObsidianPlum => 'Obsidian Plum';

  @override
  String get themeObsidianPlumDesc =>
      'Deep plum surfaces with muted lavender contrast';

  @override
  String get themeWarmEspresso => 'Warm Espresso';

  @override
  String get themeWarmEspressoDesc =>
      'Rich roasted espresso tones with warm sand accents';

  @override
  String get themeMidnightNordic => 'Midnight Nordic';

  @override
  String get themeMidnightNordicDesc =>
      'Arctic navy surfaces with crisp slate highlights';

  @override
  String get themeLightTooltip => 'Switch to Light theme';

  @override
  String get themeDarkOledTooltip => 'Switch to OLED Dark theme';

  @override
  String get expandNavBar => 'Expand navigation bar';

  @override
  String get minimizeNavBar => 'Minimize navigation bar';

  @override
  String get collapsibleSectionExpandedSemantic => 'Expanded';

  @override
  String get collapsibleSectionCollapsedSemantic => 'Collapsed';

  @override
  String get emptyDataTitle => 'Nothing here yet';

  @override
  String get emptyDataMessage => 'Items will appear here once available.';

  @override
  String get networkError =>
      'Unable to connect to the server. Please check your internet connection.';

  @override
  String get serverError => 'A server error occurred. Please try again later.';

  @override
  String get serviceUnavailableError =>
      'The server is temporarily unavailable. Please try again shortly.';

  @override
  String get rateLimitError =>
      'Too many requests. Please wait a moment and try again.';

  @override
  String get loginRateLimitError =>
      'Too many login attempts. Please wait a minute and try again.';

  @override
  String get invalidCredentialsError =>
      'Invalid email or password. Please try again.';

  @override
  String get forbiddenError =>
      'You do not have permission to perform this action.';

  @override
  String get notFoundError => 'The requested resource was not found.';

  @override
  String get conflictError => 'This action conflicts with the current state.';

  @override
  String get badRequestError =>
      'Invalid request. Please check your input and try again.';

  @override
  String get validationErrorFallback =>
      'Please review the highlighted fields and try again.';

  @override
  String get sessionExpiredError =>
      'Your session has expired. Please sign in again.';

  @override
  String get accountLockedError =>
      'Your account is temporarily locked. Please try again later.';

  @override
  String get accountInactiveError =>
      'Your account is inactive. Please contact support.';

  @override
  String get unexpectedError =>
      'An unexpected error occurred. Please try again.';

  @override
  String get validationNumberRequired => 'This number is required';

  @override
  String get validationInvalidNumber => 'Please enter a valid number';

  @override
  String validationGreaterThanValue(String value) {
    return 'Must be greater than $value';
  }

  @override
  String validationMinValue(String value) {
    return 'Must be at least $value';
  }

  @override
  String validationLessThanValue(String value) {
    return 'Must be less than $value';
  }

  @override
  String validationMaxValue(String value) {
    return 'Cannot exceed $value';
  }

  @override
  String get biometricLockTitle => 'Biometric App Lock';

  @override
  String get biometricLockDescription =>
      'Require Face ID, fingerprint, or device PIN when reopening the app.';

  @override
  String get biometricNotSupported =>
      'Biometric authentication is not supported on this device.';

  @override
  String get biometricUnsupportedMessage =>
      'Biometric hardware is unavailable on this device.';

  @override
  String get biometricPromptReason => 'Authenticate to continue';

  @override
  String get biometricEnrollmentRequiredMessage =>
      'Please enroll biometrics or a device PIN in system settings first.';

  @override
  String get biometricAuthFailedMessage =>
      'Authentication failed. Please try again.';

  @override
  String get unlockAppPrompt => 'Unlock the app to continue';

  @override
  String get unlockWithBiometrics => 'Unlock with Biometrics';

  @override
  String get appLockedTitle => 'App Locked';

  @override
  String get appLockedSubtitle => 'Verify your identity to continue.';

  @override
  String get accountReSignInUnlock => 'Sign in with another account';

  @override
  String get signInWithAccountTitle => 'Sign out and sign in?';

  @override
  String get signInWithAccountConfirmMessage =>
      'This will clear the current local session and take you to the login screen.';

  @override
  String get signOutAndSignIn => 'Sign Out';

  @override
  String get statusActive => 'Active';

  @override
  String get statusOff => 'Off';

  @override
  String get statusUnavailable => 'Unavailable';

  @override
  String get notifications => 'Notifications';

  @override
  String get notificationsDescription =>
      'Receive alerts and important updates.';

  @override
  String get notificationsPermissionDeniedTitle => 'Notifications Disabled';

  @override
  String get notificationsPermissionDeniedMessage =>
      'Enable notifications in your device settings to receive updates.';

  @override
  String get notificationsOpenSettingsAction => 'Open Settings';

  @override
  String get login => 'Sign In';

  @override
  String get profileExclusive => 'Signature';

  @override
  String get navHome => 'Home';

  @override
  String get navSettings => 'Settings';

  @override
  String get sidebarMenuTooltip => 'Open menu';

  @override
  String get offline => 'Offline';

  @override
  String get search => 'Search';

  @override
  String get loading => 'Loading...';
}
