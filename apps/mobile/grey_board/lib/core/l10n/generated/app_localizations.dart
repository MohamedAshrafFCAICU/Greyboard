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

  /// No description provided for @appearanceAndLanguage.
  ///
  /// In en, this message translates to:
  /// **'Appearance & Language'**
  String get appearanceAndLanguage;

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
  /// **'Invalid username or password. Please try again.'**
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

  /// No description provided for @navCourses.
  ///
  /// In en, this message translates to:
  /// **'Courses'**
  String get navCourses;

  /// No description provided for @navArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get navArchived;

  /// No description provided for @navCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get navCalendar;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @navAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get navAdmin;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @logoutConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get logoutConfirmTitle;

  /// No description provided for @logoutConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'This will end your current session and clear local offline data on this device.'**
  String get logoutConfirmMessage;

  /// No description provided for @adminShellTitle.
  ///
  /// In en, this message translates to:
  /// **'Greyboard Admin'**
  String get adminShellTitle;

  /// No description provided for @adminShellSubtitle.
  ///
  /// In en, this message translates to:
  /// **'System Management'**
  String get adminShellSubtitle;

  /// No description provided for @adminPlaceholderTitle.
  ///
  /// In en, this message translates to:
  /// **'Admin Workspace'**
  String get adminPlaceholderTitle;

  /// No description provided for @adminPlaceholderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Analytics, user sessions, course oversight, activity logs, and system announcements will be built in Stage 2 Feature 5.'**
  String get adminPlaceholderSubtitle;

  /// No description provided for @coursesPlaceholderTitle.
  ///
  /// In en, this message translates to:
  /// **'My Courses'**
  String get coursesPlaceholderTitle;

  /// No description provided for @coursesPlaceholderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enrolled courses, join/create flows, and course workspaces will appear here in Feature 2.'**
  String get coursesPlaceholderSubtitle;

  /// No description provided for @archivedPlaceholderTitle.
  ///
  /// In en, this message translates to:
  /// **'Archived Courses'**
  String get archivedPlaceholderTitle;

  /// No description provided for @archivedPlaceholderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Archived courses and completed terms will appear here in Feature 2.'**
  String get archivedPlaceholderSubtitle;

  /// No description provided for @calendarPlaceholderTitle.
  ///
  /// In en, this message translates to:
  /// **'Personal Calendar'**
  String get calendarPlaceholderTitle;

  /// No description provided for @calendarPlaceholderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Aggregated course deadlines and personal events will appear here in Feature 2.'**
  String get calendarPlaceholderSubtitle;

  /// No description provided for @profilePlaceholderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Full profile editing, avatar upload, and email/password management will appear here in Feature 2.'**
  String get profilePlaceholderSubtitle;

  /// No description provided for @openSettingsAction.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get openSettingsAction;

  /// No description provided for @accountSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountSectionTitle;

  /// No description provided for @signedInAsLabel.
  ///
  /// In en, this message translates to:
  /// **'Signed in as'**
  String get signedInAsLabel;

  /// No description provided for @roleLabel.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get roleLabel;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to your account'**
  String get signInTitle;

  /// No description provided for @signInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome back to Greyboard LMS'**
  String get signInSubtitle;

  /// No description provided for @usernameLabel.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get usernameLabel;

  /// No description provided for @usernameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your username'**
  String get usernameHint;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @passwordHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get passwordHint;

  /// No description provided for @rememberMeLabel.
  ///
  /// In en, this message translates to:
  /// **'Remember me'**
  String get rememberMeLabel;

  /// No description provided for @forgotPasswordLink.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPasswordLink;

  /// No description provided for @signingIn.
  ///
  /// In en, this message translates to:
  /// **'Signing in...'**
  String get signingIn;

  /// No description provided for @orContinueWith.
  ///
  /// In en, this message translates to:
  /// **'Or continue with'**
  String get orContinueWith;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @continueWithMicrosoft.
  ///
  /// In en, this message translates to:
  /// **'Continue with Microsoft'**
  String get continueWithMicrosoft;

  /// No description provided for @noAccountPrompt.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get noAccountPrompt;

  /// No description provided for @signUpAction.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get signUpAction;

  /// No description provided for @haveCodeAction.
  ///
  /// In en, this message translates to:
  /// **'Have a confirmation or reset code?'**
  String get haveCodeAction;

  /// No description provided for @createAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get createAccountTitle;

  /// No description provided for @createAccountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Join Greyboard and start learning'**
  String get createAccountSubtitle;

  /// No description provided for @firstNameLabel.
  ///
  /// In en, this message translates to:
  /// **'First Name'**
  String get firstNameLabel;

  /// No description provided for @lastNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Last Name'**
  String get lastNameLabel;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get emailLabel;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPasswordLabel;

  /// No description provided for @titleOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Title (Optional)'**
  String get titleOptionalLabel;

  /// No description provided for @titleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Student, TA, Dr.'**
  String get titleHint;

  /// No description provided for @phoneOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone Number (Optional)'**
  String get phoneOptionalLabel;

  /// No description provided for @phoneCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get phoneCodeLabel;

  /// No description provided for @phoneNumberHint.
  ///
  /// In en, this message translates to:
  /// **'1012345678'**
  String get phoneNumberHint;

  /// No description provided for @dateOfBirthLabel.
  ///
  /// In en, this message translates to:
  /// **'Date of Birth'**
  String get dateOfBirthLabel;

  /// No description provided for @selectDateHint.
  ///
  /// In en, this message translates to:
  /// **'Select date (YYYY-MM-DD)'**
  String get selectDateHint;

  /// No description provided for @countryLabel.
  ///
  /// In en, this message translates to:
  /// **'Country of Residence'**
  String get countryLabel;

  /// No description provided for @selectCountryHint.
  ///
  /// In en, this message translates to:
  /// **'Select a country'**
  String get selectCountryHint;

  /// No description provided for @createAccountAction.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createAccountAction;

  /// No description provided for @creatingAccount.
  ///
  /// In en, this message translates to:
  /// **'Creating account...'**
  String get creatingAccount;

  /// No description provided for @alreadyHaveAccountPrompt.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get alreadyHaveAccountPrompt;

  /// No description provided for @checkYourEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get checkYourEmailTitle;

  /// No description provided for @registrationSuccessBody.
  ///
  /// In en, this message translates to:
  /// **'We sent a confirmation link to ⁦{email}⁩. Open the link or paste the code below to activate your account.'**
  String registrationSuccessBody(String email);

  /// No description provided for @enterConfirmationCodeAction.
  ///
  /// In en, this message translates to:
  /// **'Enter Confirmation Code'**
  String get enterConfirmationCodeAction;

  /// No description provided for @backToLoginAction.
  ///
  /// In en, this message translates to:
  /// **'Back to Login'**
  String get backToLoginAction;

  /// No description provided for @passwordRequirementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Password requirements'**
  String get passwordRequirementsTitle;

  /// No description provided for @passwordRuleMinLength.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get passwordRuleMinLength;

  /// No description provided for @passwordRuleUppercase.
  ///
  /// In en, this message translates to:
  /// **'One uppercase letter (A-Z)'**
  String get passwordRuleUppercase;

  /// No description provided for @passwordRuleLowercase.
  ///
  /// In en, this message translates to:
  /// **'One lowercase letter (a-z)'**
  String get passwordRuleLowercase;

  /// No description provided for @passwordRuleDigit.
  ///
  /// In en, this message translates to:
  /// **'One number (0-9)'**
  String get passwordRuleDigit;

  /// No description provided for @passwordRuleSpecial.
  ///
  /// In en, this message translates to:
  /// **'One special character'**
  String get passwordRuleSpecial;

  /// No description provided for @confirmEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Email'**
  String get confirmEmailTitle;

  /// No description provided for @confirmEmailChangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Email Change'**
  String get confirmEmailChangeTitle;

  /// No description provided for @verifyingEmail.
  ///
  /// In en, this message translates to:
  /// **'Verifying your email...'**
  String get verifyingEmail;

  /// No description provided for @emailConfirmedTitle.
  ///
  /// In en, this message translates to:
  /// **'Email Confirmed'**
  String get emailConfirmedTitle;

  /// No description provided for @emailChangeConfirmedTitle.
  ///
  /// In en, this message translates to:
  /// **'Email Address Updated'**
  String get emailChangeConfirmedTitle;

  /// No description provided for @confirmationFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirmation Failed'**
  String get confirmationFailedTitle;

  /// No description provided for @redirectingToLoginIn.
  ///
  /// In en, this message translates to:
  /// **'Redirecting to login in {seconds}s...'**
  String redirectingToLoginIn(int seconds);

  /// No description provided for @pasteCodeInstruction.
  ///
  /// In en, this message translates to:
  /// **'Paste the confirmation code from your email link below.'**
  String get pasteCodeInstruction;

  /// No description provided for @verificationCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Verification Code'**
  String get verificationCodeLabel;

  /// No description provided for @verificationCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Paste code from email link'**
  String get verificationCodeHint;

  /// No description provided for @pasteFromClipboardTooltip.
  ///
  /// In en, this message translates to:
  /// **'Paste from clipboard'**
  String get pasteFromClipboardTooltip;

  /// No description provided for @verifyCodeAction.
  ///
  /// In en, this message translates to:
  /// **'Verify Code'**
  String get verifyCodeAction;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get forgotPasswordTitle;

  /// No description provided for @forgotPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address and we\'ll send you a link to reset your password.'**
  String get forgotPasswordSubtitle;

  /// No description provided for @sendResetLinkAction.
  ///
  /// In en, this message translates to:
  /// **'Send Reset Link'**
  String get sendResetLinkAction;

  /// No description provided for @sendingResetLink.
  ///
  /// In en, this message translates to:
  /// **'Sending...'**
  String get sendingResetLink;

  /// No description provided for @resetEmailSentBody.
  ///
  /// In en, this message translates to:
  /// **'We sent a password reset link to ⁦{email}⁩.'**
  String resetEmailSentBody(String email);

  /// No description provided for @didntReceiveEmailPrompt.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t receive the email? Check your spam folder or try again.'**
  String get didntReceiveEmailPrompt;

  /// No description provided for @tryAnotherEmailAction.
  ///
  /// In en, this message translates to:
  /// **'Try another email'**
  String get tryAnotherEmailAction;

  /// No description provided for @haveResetCodeAction.
  ///
  /// In en, this message translates to:
  /// **'I have a reset code'**
  String get haveResetCodeAction;

  /// No description provided for @resetPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Set new password'**
  String get resetPasswordTitle;

  /// No description provided for @resetPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a strong password for your account.'**
  String get resetPasswordSubtitle;

  /// No description provided for @newPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get newPasswordLabel;

  /// No description provided for @confirmNewPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm New Password'**
  String get confirmNewPasswordLabel;

  /// No description provided for @resetPasswordAction.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get resetPasswordAction;

  /// No description provided for @resettingPassword.
  ///
  /// In en, this message translates to:
  /// **'Resetting...'**
  String get resettingPassword;

  /// No description provided for @passwordResetSuccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Password changed successfully'**
  String get passwordResetSuccessTitle;

  /// No description provided for @completeProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete Your Profile'**
  String get completeProfileTitle;

  /// No description provided for @completeProfileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A few more details to finish setting up your account'**
  String get completeProfileSubtitle;

  /// No description provided for @completeProfileAction.
  ///
  /// In en, this message translates to:
  /// **'Complete Profile'**
  String get completeProfileAction;

  /// No description provided for @completingProfile.
  ///
  /// In en, this message translates to:
  /// **'Completing...'**
  String get completingProfile;

  /// No description provided for @checkingProfile.
  ///
  /// In en, this message translates to:
  /// **'Checking your profile...'**
  String get checkingProfile;

  /// No description provided for @useAnotherAccountAction.
  ///
  /// In en, this message translates to:
  /// **'Sign out & use another account'**
  String get useAnotherAccountAction;

  /// No description provided for @validationFirstNameRequired.
  ///
  /// In en, this message translates to:
  /// **'First name is required.'**
  String get validationFirstNameRequired;

  /// No description provided for @validationLastNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Last name is required.'**
  String get validationLastNameRequired;

  /// No description provided for @validationNameMax.
  ///
  /// In en, this message translates to:
  /// **'Must not exceed 100 characters.'**
  String get validationNameMax;

  /// No description provided for @validationUsernameRequired.
  ///
  /// In en, this message translates to:
  /// **'Username is required.'**
  String get validationUsernameRequired;

  /// No description provided for @validationUsernameRules.
  ///
  /// In en, this message translates to:
  /// **'3–50 characters: letters, numbers, and underscores only.'**
  String get validationUsernameRules;

  /// No description provided for @validationEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Email address is required.'**
  String get validationEmailRequired;

  /// No description provided for @validationEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address.'**
  String get validationEmailInvalid;

  /// No description provided for @validationPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Password is required.'**
  String get validationPasswordRequired;

  /// No description provided for @validationPasswordPolicy.
  ///
  /// In en, this message translates to:
  /// **'Password must satisfy all 5 requirements below.'**
  String get validationPasswordPolicy;

  /// No description provided for @validationConfirmPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Please confirm your password.'**
  String get validationConfirmPasswordRequired;

  /// No description provided for @validationPasswordsMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get validationPasswordsMismatch;

  /// No description provided for @validationPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter 6–14 digits without spaces.'**
  String get validationPhoneInvalid;

  /// No description provided for @validationDobRequired.
  ///
  /// In en, this message translates to:
  /// **'Date of birth is required.'**
  String get validationDobRequired;

  /// No description provided for @validationDobTooYoung.
  ///
  /// In en, this message translates to:
  /// **'You must be at least 13 years old.'**
  String get validationDobTooYoung;

  /// No description provided for @validationDobInvalidRange.
  ///
  /// In en, this message translates to:
  /// **'Please select a valid date of birth.'**
  String get validationDobInvalidRange;

  /// No description provided for @validationCountryRequired.
  ///
  /// In en, this message translates to:
  /// **'Country of residence is required.'**
  String get validationCountryRequired;

  /// No description provided for @validationCodeRequired.
  ///
  /// In en, this message translates to:
  /// **'Verification code is required.'**
  String get validationCodeRequired;

  /// No description provided for @firstNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Omar'**
  String get firstNameHint;

  /// No description provided for @lastNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Hassan'**
  String get lastNameHint;

  /// No description provided for @emailHint.
  ///
  /// In en, this message translates to:
  /// **'you@example.com'**
  String get emailHint;

  /// No description provided for @confirmPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Re-enter your password'**
  String get confirmPasswordHint;

  /// No description provided for @newPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Create a strong password'**
  String get newPasswordHint;

  /// No description provided for @confirmNewPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Re-enter new password'**
  String get confirmNewPasswordHint;

  /// No description provided for @passwordStrengthWeak.
  ///
  /// In en, this message translates to:
  /// **'Weak'**
  String get passwordStrengthWeak;

  /// No description provided for @passwordStrengthFair.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get passwordStrengthFair;

  /// No description provided for @passwordStrengthGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get passwordStrengthGood;

  /// No description provided for @passwordStrengthStrong.
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get passwordStrengthStrong;

  /// No description provided for @passwordChipMinLength.
  ///
  /// In en, this message translates to:
  /// **'8+ chars'**
  String get passwordChipMinLength;

  /// No description provided for @passwordChipUppercase.
  ///
  /// In en, this message translates to:
  /// **'A-Z'**
  String get passwordChipUppercase;

  /// No description provided for @passwordChipLowercase.
  ///
  /// In en, this message translates to:
  /// **'a-z'**
  String get passwordChipLowercase;

  /// No description provided for @passwordChipDigit.
  ///
  /// In en, this message translates to:
  /// **'0-9'**
  String get passwordChipDigit;

  /// No description provided for @passwordChipSpecial.
  ///
  /// In en, this message translates to:
  /// **'Symbol'**
  String get passwordChipSpecial;

  /// No description provided for @emailNotConfirmedToast.
  ///
  /// In en, this message translates to:
  /// **'Your email isn\'t confirmed yet. Enter your confirmation code to activate your account.'**
  String get emailNotConfirmedToast;

  /// No description provided for @confirmYourAccountAction.
  ///
  /// In en, this message translates to:
  /// **'Confirm your email'**
  String get confirmYourAccountAction;

  /// No description provided for @unverifiedAccountPrompt.
  ///
  /// In en, this message translates to:
  /// **'Account not activated yet?'**
  String get unverifiedAccountPrompt;

  /// No description provided for @ssoGoogleShort.
  ///
  /// In en, this message translates to:
  /// **'Google'**
  String get ssoGoogleShort;

  /// No description provided for @ssoMicrosoftShort.
  ///
  /// In en, this message translates to:
  /// **'Microsoft'**
  String get ssoMicrosoftShort;

  /// No description provided for @signupStepIndicator.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String signupStepIndicator(int current, int total);

  /// No description provided for @signupStep1Title.
  ///
  /// In en, this message translates to:
  /// **'Account credentials'**
  String get signupStep1Title;

  /// No description provided for @signupStep2Title.
  ///
  /// In en, this message translates to:
  /// **'Personal details'**
  String get signupStep2Title;

  /// No description provided for @continueAction.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueAction;

  /// No description provided for @backStepAction.
  ///
  /// In en, this message translates to:
  /// **'Previous step'**
  String get backStepAction;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @personalInfoSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Personal Information'**
  String get personalInfoSectionTitle;

  /// No description provided for @editProfileAction.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editProfileAction;

  /// No description provided for @editProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get editProfileTitle;

  /// No description provided for @saveChangesAction.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get saveChangesAction;

  /// No description provided for @savingChanges.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get savingChanges;

  /// No description provided for @profileUpdatedToast.
  ///
  /// In en, this message translates to:
  /// **'Profile updated successfully.'**
  String get profileUpdatedToast;

  /// No description provided for @avatarUploadSuccessToast.
  ///
  /// In en, this message translates to:
  /// **'Profile photo updated.'**
  String get avatarUploadSuccessToast;

  /// No description provided for @avatarDeleteSuccessToast.
  ///
  /// In en, this message translates to:
  /// **'Profile photo removed.'**
  String get avatarDeleteSuccessToast;

  /// No description provided for @avatarSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile Photo'**
  String get avatarSheetTitle;

  /// No description provided for @chooseFromGalleryAction.
  ///
  /// In en, this message translates to:
  /// **'Choose from Gallery'**
  String get chooseFromGalleryAction;

  /// No description provided for @takePhotoAction.
  ///
  /// In en, this message translates to:
  /// **'Take a Photo'**
  String get takePhotoAction;

  /// No description provided for @removePhotoAction.
  ///
  /// In en, this message translates to:
  /// **'Remove Photo'**
  String get removePhotoAction;

  /// No description provided for @removePhotoConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove profile photo?'**
  String get removePhotoConfirmTitle;

  /// No description provided for @removePhotoConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Your profile will revert to your initials avatar.'**
  String get removePhotoConfirmMessage;

  /// No description provided for @changeAvatarTooltip.
  ///
  /// In en, this message translates to:
  /// **'Change profile photo'**
  String get changeAvatarTooltip;

  /// No description provided for @accountSecurityTitle.
  ///
  /// In en, this message translates to:
  /// **'Account Security'**
  String get accountSecurityTitle;

  /// No description provided for @changeEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Change Email'**
  String get changeEmailTitle;

  /// No description provided for @changeEmailSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Update the email address linked to your account'**
  String get changeEmailSubtitle;

  /// No description provided for @changeEmailDescription.
  ///
  /// In en, this message translates to:
  /// **'Enter your new email address. We\'ll send a verification link and code to confirm it.'**
  String get changeEmailDescription;

  /// No description provided for @newEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'New Email Address'**
  String get newEmailLabel;

  /// No description provided for @sendVerificationEmailAction.
  ///
  /// In en, this message translates to:
  /// **'Send Verification Email'**
  String get sendVerificationEmailAction;

  /// No description provided for @sendingVerificationEmail.
  ///
  /// In en, this message translates to:
  /// **'Sending...'**
  String get sendingVerificationEmail;

  /// No description provided for @verificationEmailSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Verification email sent'**
  String get verificationEmailSentTitle;

  /// No description provided for @verificationEmailSentBody.
  ///
  /// In en, this message translates to:
  /// **'Check ⁦{email}⁩ for your confirmation link, or paste the verification code now.'**
  String verificationEmailSentBody(String email);

  /// No description provided for @enterEmailChangeCodeAction.
  ///
  /// In en, this message translates to:
  /// **'Enter Confirmation Code'**
  String get enterEmailChangeCodeAction;

  /// No description provided for @changePasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get changePasswordTitle;

  /// No description provided for @changePasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Update your password to keep your account secure'**
  String get changePasswordSubtitle;

  /// No description provided for @changePasswordDescription.
  ///
  /// In en, this message translates to:
  /// **'Enter your current password and choose a strong new password.'**
  String get changePasswordDescription;

  /// No description provided for @currentPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Current Password'**
  String get currentPasswordLabel;

  /// No description provided for @currentPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Enter current password'**
  String get currentPasswordHint;

  /// No description provided for @updatePasswordAction.
  ///
  /// In en, this message translates to:
  /// **'Update Password'**
  String get updatePasswordAction;

  /// No description provided for @updatingPassword.
  ///
  /// In en, this message translates to:
  /// **'Updating...'**
  String get updatingPassword;

  /// No description provided for @passwordChangedToast.
  ///
  /// In en, this message translates to:
  /// **'Your password has been changed.'**
  String get passwordChangedToast;

  /// No description provided for @doneAction.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get doneAction;

  /// No description provided for @validationCurrentPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Current password is required.'**
  String get validationCurrentPasswordRequired;

  /// No description provided for @validationNewPasswordSameAsCurrent.
  ///
  /// In en, this message translates to:
  /// **'New password must differ from current password.'**
  String get validationNewPasswordSameAsCurrent;

  /// No description provided for @notSetLabel.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSetLabel;

  /// No description provided for @phoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get phoneLabel;

  /// No description provided for @titleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get titleLabel;

  /// No description provided for @profileLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load profile'**
  String get profileLoadErrorTitle;

  /// No description provided for @mediaErrorTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Image exceeds the 5 MB limit. Please choose a smaller photo.'**
  String get mediaErrorTooLarge;

  /// No description provided for @mediaErrorInvalidFormat.
  ///
  /// In en, this message translates to:
  /// **'Unsupported or invalid image file. Please select a JPG, PNG, or WebP photo.'**
  String get mediaErrorInvalidFormat;

  /// No description provided for @mediaErrorUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the selected photo. Please try another image.'**
  String get mediaErrorUnreadable;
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
