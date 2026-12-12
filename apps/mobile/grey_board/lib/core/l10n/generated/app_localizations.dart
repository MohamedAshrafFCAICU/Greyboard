import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Greyboard'**
  String get appName;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search...'**
  String get searchHint;

  /// No description provided for @backButtonTooltip.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get backButtonTooltip;

  /// No description provided for @languageToggleTooltip.
  ///
  /// In en, this message translates to:
  /// **'Switch language'**
  String get languageToggleTooltip;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @selectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Select Language'**
  String get selectLanguage;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @themeMode.
  ///
  /// In en, this message translates to:
  /// **'Theme Mode'**
  String get themeMode;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDarkOled.
  ///
  /// In en, this message translates to:
  /// **'OLED'**
  String get themeDarkOled;

  /// No description provided for @signaturePalettes.
  ///
  /// In en, this message translates to:
  /// **'Signature Palettes'**
  String get signaturePalettes;

  /// No description provided for @themeObsidianPlum.
  ///
  /// In en, this message translates to:
  /// **'Obsidian Plum'**
  String get themeObsidianPlum;

  /// No description provided for @themeObsidianPlumDesc.
  ///
  /// In en, this message translates to:
  /// **'Deep plum surfaces with muted lavender contrast'**
  String get themeObsidianPlumDesc;

  /// No description provided for @themeWarmEspresso.
  ///
  /// In en, this message translates to:
  /// **'Warm Espresso'**
  String get themeWarmEspresso;

  /// No description provided for @themeWarmEspressoDesc.
  ///
  /// In en, this message translates to:
  /// **'Rich roasted espresso tones with warm sand accents'**
  String get themeWarmEspressoDesc;

  /// No description provided for @themeMidnightNordic.
  ///
  /// In en, this message translates to:
  /// **'Midnight Nordic'**
  String get themeMidnightNordic;

  /// No description provided for @themeMidnightNordicDesc.
  ///
  /// In en, this message translates to:
  /// **'Arctic navy surfaces with crisp slate highlights'**
  String get themeMidnightNordicDesc;

  /// No description provided for @themeLightTooltip.
  ///
  /// In en, this message translates to:
  /// **'Switch to Light theme'**
  String get themeLightTooltip;

  /// No description provided for @themeDarkOledTooltip.
  ///
  /// In en, this message translates to:
  /// **'Switch to OLED Dark theme'**
  String get themeDarkOledTooltip;

  /// No description provided for @expandNavBar.
  ///
  /// In en, this message translates to:
  /// **'Expand navigation bar'**
  String get expandNavBar;

  /// No description provided for @minimizeNavBar.
  ///
  /// In en, this message translates to:
  /// **'Minimize navigation bar'**
  String get minimizeNavBar;

  /// No description provided for @collapsibleSectionExpandedSemantic.
  ///
  /// In en, this message translates to:
  /// **'Expanded'**
  String get collapsibleSectionExpandedSemantic;

  /// No description provided for @collapsibleSectionCollapsedSemantic.
  ///
  /// In en, this message translates to:
  /// **'Collapsed'**
  String get collapsibleSectionCollapsedSemantic;

  /// No description provided for @emptyDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get emptyDataTitle;

  /// No description provided for @emptyDataMessage.
  ///
  /// In en, this message translates to:
  /// **'Items will appear here once available.'**
  String get emptyDataMessage;

  /// No description provided for @networkError.
  ///
  /// In en, this message translates to:
  /// **'Unable to connect to the server. Please check your internet connection.'**
  String get networkError;

  /// No description provided for @serverError.
  ///
  /// In en, this message translates to:
  /// **'A server error occurred. Please try again later.'**
  String get serverError;

  /// No description provided for @serviceUnavailableError.
  ///
  /// In en, this message translates to:
  /// **'The server is temporarily unavailable. Please try again shortly.'**
  String get serviceUnavailableError;

  /// No description provided for @rateLimitError.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Please wait a moment and try again.'**
  String get rateLimitError;

  /// No description provided for @loginRateLimitError.
  ///
  /// In en, this message translates to:
  /// **'Too many login attempts. Please wait a minute and try again.'**
  String get loginRateLimitError;

  /// No description provided for @invalidCredentialsError.
  ///
  /// In en, this message translates to:
  /// **'Invalid email or password. Please try again.'**
  String get invalidCredentialsError;

  /// No description provided for @forbiddenError.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to perform this action.'**
  String get forbiddenError;

  /// No description provided for @notFoundError.
  ///
  /// In en, this message translates to:
  /// **'The requested resource was not found.'**
  String get notFoundError;

  /// No description provided for @conflictError.
  ///
  /// In en, this message translates to:
  /// **'This action conflicts with the current state.'**
  String get conflictError;

  /// No description provided for @badRequestError.
  ///
  /// In en, this message translates to:
  /// **'Invalid request. Please check your input and try again.'**
  String get badRequestError;

  /// No description provided for @validationErrorFallback.
  ///
  /// In en, this message translates to:
  /// **'Please review the highlighted fields and try again.'**
  String get validationErrorFallback;

  /// No description provided for @sessionExpiredError.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please sign in again.'**
  String get sessionExpiredError;

  /// No description provided for @accountLockedError.
  ///
  /// In en, this message translates to:
  /// **'Your account is temporarily locked. Please try again later.'**
  String get accountLockedError;

  /// No description provided for @accountInactiveError.
  ///
  /// In en, this message translates to:
  /// **'Your account is inactive. Please contact support.'**
  String get accountInactiveError;

  /// No description provided for @unexpectedError.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred. Please try again.'**
  String get unexpectedError;

  /// No description provided for @validationNumberRequired.
  ///
  /// In en, this message translates to:
  /// **'This number is required'**
  String get validationNumberRequired;

  /// No description provided for @validationInvalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid number'**
  String get validationInvalidNumber;

  /// No description provided for @validationGreaterThanValue.
  ///
  /// In en, this message translates to:
  /// **'Must be greater than {value}'**
  String validationGreaterThanValue(String value);

  /// No description provided for @validationMinValue.
  ///
  /// In en, this message translates to:
  /// **'Must be at least {value}'**
  String validationMinValue(String value);

  /// No description provided for @validationLessThanValue.
  ///
  /// In en, this message translates to:
  /// **'Must be less than {value}'**
  String validationLessThanValue(String value);

  /// No description provided for @validationMaxValue.
  ///
  /// In en, this message translates to:
  /// **'Cannot exceed {value}'**
  String validationMaxValue(String value);

  /// No description provided for @biometricLockTitle.
  ///
  /// In en, this message translates to:
  /// **'Biometric App Lock'**
  String get biometricLockTitle;

  /// No description provided for @biometricLockDescription.
  ///
  /// In en, this message translates to:
  /// **'Require Face ID, fingerprint, or device PIN when reopening the app.'**
  String get biometricLockDescription;

  /// No description provided for @biometricNotSupported.
  ///
  /// In en, this message translates to:
  /// **'Biometric authentication is not supported on this device.'**
  String get biometricNotSupported;

  /// No description provided for @biometricUnsupportedMessage.
  ///
  /// In en, this message translates to:
  /// **'Biometric hardware is unavailable on this device.'**
  String get biometricUnsupportedMessage;

  /// No description provided for @biometricPromptReason.
  ///
  /// In en, this message translates to:
  /// **'Authenticate to continue'**
  String get biometricPromptReason;

  /// No description provided for @biometricEnrollmentRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Please enroll biometrics or a device PIN in system settings first.'**
  String get biometricEnrollmentRequiredMessage;

  /// No description provided for @biometricAuthFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Authentication failed. Please try again.'**
  String get biometricAuthFailedMessage;

  /// No description provided for @unlockAppPrompt.
  ///
  /// In en, this message translates to:
  /// **'Unlock the app to continue'**
  String get unlockAppPrompt;

  /// No description provided for @unlockWithBiometrics.
  ///
  /// In en, this message translates to:
  /// **'Unlock with Biometrics'**
  String get unlockWithBiometrics;

  /// No description provided for @appLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'App Locked'**
  String get appLockedTitle;

  /// No description provided for @appLockedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your identity to continue.'**
  String get appLockedSubtitle;

  /// No description provided for @accountReSignInUnlock.
  ///
  /// In en, this message translates to:
  /// **'Sign in with another account'**
  String get accountReSignInUnlock;

  /// No description provided for @signInWithAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out and sign in?'**
  String get signInWithAccountTitle;

  /// No description provided for @signInWithAccountConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'This will clear the current local session and take you to the login screen.'**
  String get signInWithAccountConfirmMessage;

  /// No description provided for @signOutAndSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOutAndSignIn;

  /// No description provided for @statusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get statusActive;

  /// No description provided for @statusOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get statusOff;

  /// No description provided for @statusUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get statusUnavailable;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @notificationsDescription.
  ///
  /// In en, this message translates to:
  /// **'Receive alerts and important updates.'**
  String get notificationsDescription;

  /// No description provided for @notificationsPermissionDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications Disabled'**
  String get notificationsPermissionDeniedTitle;

  /// No description provided for @notificationsPermissionDeniedMessage.
  ///
  /// In en, this message translates to:
  /// **'Enable notifications in your device settings to receive updates.'**
  String get notificationsPermissionDeniedMessage;

  /// No description provided for @notificationsOpenSettingsAction.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get notificationsOpenSettingsAction;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get login;

  /// No description provided for @profileExclusive.
  ///
  /// In en, this message translates to:
  /// **'Signature'**
  String get profileExclusive;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @sidebarMenuTooltip.
  ///
  /// In en, this message translates to:
  /// **'Open menu'**
  String get sidebarMenuTooltip;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offline;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
