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

  /// No description provided for @coursesTitle.
  ///
  /// In en, this message translates to:
  /// **'Courses'**
  String get coursesTitle;

  /// No description provided for @coursesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search enrolled courses...'**
  String get coursesSearchHint;

  /// No description provided for @archivedCoursesTitle.
  ///
  /// In en, this message translates to:
  /// **'Archived Courses'**
  String get archivedCoursesTitle;

  /// No description provided for @archivedCoursesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search archived courses...'**
  String get archivedCoursesSearchHint;

  /// No description provided for @coursesAddTooltip.
  ///
  /// In en, this message translates to:
  /// **'Create or join a course'**
  String get coursesAddTooltip;

  /// No description provided for @courseActionsSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Course Actions'**
  String get courseActionsSheetTitle;

  /// No description provided for @createCourseAction.
  ///
  /// In en, this message translates to:
  /// **'Create Course'**
  String get createCourseAction;

  /// No description provided for @createCourseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Set up a new course and share a join code'**
  String get createCourseSubtitle;

  /// No description provided for @joinCourseAction.
  ///
  /// In en, this message translates to:
  /// **'Join Course'**
  String get joinCourseAction;

  /// No description provided for @joinCourseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter a join code or browse public courses'**
  String get joinCourseSubtitle;

  /// No description provided for @coursesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No courses yet'**
  String get coursesEmptyTitle;

  /// No description provided for @coursesEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Create a new course or join one using a code or the public catalog.'**
  String get coursesEmptyMessage;

  /// No description provided for @coursesSearchEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching courses'**
  String get coursesSearchEmptyTitle;

  /// No description provided for @coursesSearchEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Try a different course name, code, or instructor.'**
  String get coursesSearchEmptyMessage;

  /// No description provided for @archivedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No archived courses'**
  String get archivedEmptyTitle;

  /// No description provided for @archivedEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Your completed or archived courses will appear here.'**
  String get archivedEmptyMessage;

  /// No description provided for @coursesLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load courses'**
  String get coursesLoadErrorTitle;

  /// No description provided for @courseRoleCreator.
  ///
  /// In en, this message translates to:
  /// **'Creator'**
  String get courseRoleCreator;

  /// No description provided for @courseRoleInstructor.
  ///
  /// In en, this message translates to:
  /// **'Instructor'**
  String get courseRoleInstructor;

  /// No description provided for @courseRoleStudent.
  ///
  /// In en, this message translates to:
  /// **'Student'**
  String get courseRoleStudent;

  /// No description provided for @courseStatusArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get courseStatusArchived;

  /// No description provided for @courseStudentsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No students} =1{⁦1⁩ student} other{⁦{count}⁩ students}}'**
  String courseStudentsCount(int count);

  /// No description provided for @courseInstructorLabel.
  ///
  /// In en, this message translates to:
  /// **'Instructor: {name}'**
  String courseInstructorLabel(String name);

  /// No description provided for @courseStepIndicator.
  ///
  /// In en, this message translates to:
  /// **'Step ⁦{current}⁩ of ⁦{total}⁩'**
  String courseStepIndicator(int current, int total);

  /// No description provided for @createCourseStep1Title.
  ///
  /// In en, this message translates to:
  /// **'Basics & Cover'**
  String get createCourseStep1Title;

  /// No description provided for @createCourseStep2Title.
  ///
  /// In en, this message translates to:
  /// **'Enrollment & Policies'**
  String get createCourseStep2Title;

  /// No description provided for @courseNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Course Name'**
  String get courseNameLabel;

  /// No description provided for @courseNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Introduction to Computer Science'**
  String get courseNameHint;

  /// No description provided for @courseCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Course Code (Optional)'**
  String get courseCodeLabel;

  /// No description provided for @courseCodeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., CS 101'**
  String get courseCodeHint;

  /// No description provided for @courseDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description (Optional)'**
  String get courseDescriptionLabel;

  /// No description provided for @courseDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Brief overview of topics and goals...'**
  String get courseDescriptionHint;

  /// No description provided for @courseCoverLabel.
  ///
  /// In en, this message translates to:
  /// **'Cover Photo (Optional)'**
  String get courseCoverLabel;

  /// No description provided for @courseCoverHint.
  ///
  /// In en, this message translates to:
  /// **'Recommended 1200×400px • Max ⁦5 MB⁩'**
  String get courseCoverHint;

  /// No description provided for @coverModeUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload File'**
  String get coverModeUpload;

  /// No description provided for @coverModeUrl.
  ///
  /// In en, this message translates to:
  /// **'Paste URL'**
  String get coverModeUrl;

  /// No description provided for @chooseCoverImageAction.
  ///
  /// In en, this message translates to:
  /// **'Choose Cover Image'**
  String get chooseCoverImageAction;

  /// No description provided for @changeCoverImageAction.
  ///
  /// In en, this message translates to:
  /// **'Change Image'**
  String get changeCoverImageAction;

  /// No description provided for @removeCoverImageAction.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeCoverImageAction;

  /// No description provided for @coverUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'Cover Image URL'**
  String get coverUrlLabel;

  /// No description provided for @coverUrlHint.
  ///
  /// In en, this message translates to:
  /// **'https://example.com/cover.jpg'**
  String get coverUrlHint;

  /// No description provided for @maxStudentsLabel.
  ///
  /// In en, this message translates to:
  /// **'Max Students (Optional)'**
  String get maxStudentsLabel;

  /// No description provided for @maxStudentsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., 50 (leave blank for unlimited)'**
  String get maxStudentsHint;

  /// No description provided for @specifiedDomainLabel.
  ///
  /// In en, this message translates to:
  /// **'Allowed Email Domain (Optional)'**
  String get specifiedDomainLabel;

  /// No description provided for @specifiedDomainHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., fcai.cu.edu.eg'**
  String get specifiedDomainHint;

  /// No description provided for @coursePolicyLabel.
  ///
  /// In en, this message translates to:
  /// **'Course Policy (Optional)'**
  String get coursePolicyLabel;

  /// No description provided for @coursePolicyHint.
  ///
  /// In en, this message translates to:
  /// **'Attendance, late submission rules...'**
  String get coursePolicyHint;

  /// No description provided for @gradingPolicyLabel.
  ///
  /// In en, this message translates to:
  /// **'Grading Policy (Optional)'**
  String get gradingPolicyLabel;

  /// No description provided for @gradingPolicyHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Midterm 30%, Final 40%, Assignments 30%'**
  String get gradingPolicyHint;

  /// No description provided for @courseVisibilityLabel.
  ///
  /// In en, this message translates to:
  /// **'Visibility'**
  String get courseVisibilityLabel;

  /// No description provided for @visibilityPublic.
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get visibilityPublic;

  /// No description provided for @visibilityPrivate.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get visibilityPrivate;

  /// No description provided for @autoStudentIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Auto-generate Student IDs'**
  String get autoStudentIdLabel;

  /// No description provided for @autoStudentIdSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Assign sequential IDs automatically on join'**
  String get autoStudentIdSubtitle;

  /// No description provided for @allowWaitlistLabel.
  ///
  /// In en, this message translates to:
  /// **'Allow Waitlist'**
  String get allowWaitlistLabel;

  /// No description provided for @allowWaitlistSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Hold new join requests for instructor approval'**
  String get allowWaitlistSubtitle;

  /// No description provided for @creatingCourse.
  ///
  /// In en, this message translates to:
  /// **'Creating...'**
  String get creatingCourse;

  /// No description provided for @validationCourseNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Course name is required.'**
  String get validationCourseNameRequired;

  /// No description provided for @validationCourseNameMax.
  ///
  /// In en, this message translates to:
  /// **'Course name must not exceed ⁦256⁩ characters.'**
  String get validationCourseNameMax;

  /// No description provided for @validationCourseCodeMax.
  ///
  /// In en, this message translates to:
  /// **'Course code must not exceed ⁦50⁩ characters.'**
  String get validationCourseCodeMax;

  /// No description provided for @validationDescriptionMax.
  ///
  /// In en, this message translates to:
  /// **'Description must not exceed ⁦2000⁩ characters.'**
  String get validationDescriptionMax;

  /// No description provided for @validationDomainInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid domain (e.g., cu.edu.eg).'**
  String get validationDomainInvalid;

  /// No description provided for @validationCoverUrlInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid http/https image URL.'**
  String get validationCoverUrlInvalid;

  /// No description provided for @validationMaxStudentsPositive.
  ///
  /// In en, this message translates to:
  /// **'Must be at least ⁦1⁩.'**
  String get validationMaxStudentsPositive;

  /// No description provided for @courseCreatedTitle.
  ///
  /// In en, this message translates to:
  /// **'Course Created!'**
  String get courseCreatedTitle;

  /// No description provided for @courseCreatedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share this join code with students to let them enroll in {courseName}.'**
  String courseCreatedSubtitle(String courseName);

  /// No description provided for @joinCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Join Code'**
  String get joinCodeLabel;

  /// No description provided for @copyCodeAction.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyCodeAction;

  /// No description provided for @copiedToast.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get copiedToast;

  /// No description provided for @goToCourseAction.
  ///
  /// In en, this message translates to:
  /// **'Go to Course'**
  String get goToCourseAction;

  /// No description provided for @joinByCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Join with Entry Code'**
  String get joinByCodeLabel;

  /// No description provided for @joinByCodeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., ABC123XY'**
  String get joinByCodeHint;

  /// No description provided for @joinButtonAction.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get joinButtonAction;

  /// No description provided for @joiningAction.
  ///
  /// In en, this message translates to:
  /// **'Joining...'**
  String get joiningAction;

  /// No description provided for @validationJoinCodeRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a course entry code.'**
  String get validationJoinCodeRequired;

  /// No description provided for @validationJoinCodeMax.
  ///
  /// In en, this message translates to:
  /// **'Entry code must not exceed ⁦8⁩ characters.'**
  String get validationJoinCodeMax;

  /// No description provided for @browsePublicCoursesDivider.
  ///
  /// In en, this message translates to:
  /// **'Or browse public courses'**
  String get browsePublicCoursesDivider;

  /// No description provided for @publicCatalogSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search public courses...'**
  String get publicCatalogSearchHint;

  /// No description provided for @publicCatalogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No public courses found.'**
  String get publicCatalogEmpty;

  /// No description provided for @loadMoreAction.
  ///
  /// In en, this message translates to:
  /// **'Load More'**
  String get loadMoreAction;

  /// No description provided for @studentIdDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter Your Student ID'**
  String get studentIdDialogTitle;

  /// No description provided for @studentIdDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'This course requires your student ID to enroll.'**
  String get studentIdDialogMessage;

  /// No description provided for @studentIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Student ID'**
  String get studentIdLabel;

  /// No description provided for @studentIdHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., 20210001'**
  String get studentIdHint;

  /// No description provided for @validationStudentIdRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your student ID.'**
  String get validationStudentIdRequired;

  /// No description provided for @entryCodeDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter Course Entry Code'**
  String get entryCodeDialogTitle;

  /// No description provided for @entryCodeDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter the entry code for {courseName}.'**
  String entryCodeDialogMessage(String courseName);

  /// No description provided for @waitlistDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re on the Waitlist'**
  String get waitlistDialogTitle;

  /// No description provided for @waitlistDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'Your request to join {courseName} is pending instructor approval.'**
  String waitlistDialogMessage(String courseName);

  /// No description provided for @gotItAction.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get gotItAction;

  /// No description provided for @joinedCourseSuccessToast.
  ///
  /// In en, this message translates to:
  /// **'Joined {courseName} successfully.'**
  String joinedCourseSuccessToast(String courseName);

  /// No description provided for @courseWorkspaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Course Workspace'**
  String get courseWorkspaceTitle;

  /// No description provided for @courseWorkspaceStubSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Announcements, content, classwork, people, grades, and attendance for course ⁦{courseId}⁩ will arrive in Feature 3B+.'**
  String courseWorkspaceStubSubtitle(String courseId);

  /// No description provided for @otpConfirmInstruction.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit verification code sent to your email.'**
  String get otpConfirmInstruction;

  /// No description provided for @otpConfirmSentToInstruction.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code sent to ⁦{identifier}⁩.'**
  String otpConfirmSentToInstruction(String identifier);

  /// No description provided for @otpResetInstruction.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code from your email and choose a new password.'**
  String get otpResetInstruction;

  /// No description provided for @otpResetSentToInstruction.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code sent to ⁦{email}⁩ and choose a new password.'**
  String otpResetSentToInstruction(String email);

  /// No description provided for @identifierEmailOrUsernameLabel.
  ///
  /// In en, this message translates to:
  /// **'Email or Username'**
  String get identifierEmailOrUsernameLabel;

  /// No description provided for @identifierEmailOrUsernameHint.
  ///
  /// In en, this message translates to:
  /// **'you@example.com or username'**
  String get identifierEmailOrUsernameHint;

  /// No description provided for @validationIdentifierRequired.
  ///
  /// In en, this message translates to:
  /// **'Email or username is required.'**
  String get validationIdentifierRequired;

  /// No description provided for @validationSixDigitOtpRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter all 6 digits of your verification code.'**
  String get validationSixDigitOtpRequired;

  /// No description provided for @resendCodeAction.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get resendCodeAction;

  /// No description provided for @resendingCodeAction.
  ///
  /// In en, this message translates to:
  /// **'Sending...'**
  String get resendingCodeAction;

  /// No description provided for @resendCodeInSeconds.
  ///
  /// In en, this message translates to:
  /// **'Resend code in ⁦{seconds}s⁩'**
  String resendCodeInSeconds(int seconds);

  /// No description provided for @resendCodeSuccessToast.
  ///
  /// In en, this message translates to:
  /// **'A new verification code has been sent to your email.'**
  String get resendCodeSuccessToast;

  /// No description provided for @otpLockoutNotice.
  ///
  /// In en, this message translates to:
  /// **'Too many incorrect attempts. Please request a new code to continue.'**
  String get otpLockoutNotice;

  /// No description provided for @verificationLinkReadyBanner.
  ///
  /// In en, this message translates to:
  /// **'Reset link detected. Choose your new password below.'**
  String get verificationLinkReadyBanner;

  /// No description provided for @otpPasteSuccessToast.
  ///
  /// In en, this message translates to:
  /// **'6-digit code pasted.'**
  String get otpPasteSuccessToast;

  /// No description provided for @otpNoCodeInClipboardToast.
  ///
  /// In en, this message translates to:
  /// **'No 6-digit code found in clipboard.'**
  String get otpNoCodeInClipboardToast;

  /// No description provided for @courseTabAnnouncements.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get courseTabAnnouncements;

  /// No description provided for @courseTabClasswork.
  ///
  /// In en, this message translates to:
  /// **'Classwork'**
  String get courseTabClasswork;

  /// No description provided for @courseTabContent.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get courseTabContent;

  /// No description provided for @courseTabPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get courseTabPeople;

  /// No description provided for @courseTabCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get courseTabCalendar;

  /// No description provided for @courseTabGrades.
  ///
  /// In en, this message translates to:
  /// **'Grades'**
  String get courseTabGrades;

  /// No description provided for @courseTabAttendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get courseTabAttendance;

  /// No description provided for @courseWorkspaceLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load course'**
  String get courseWorkspaceLoadErrorTitle;

  /// No description provided for @courseArchivedReadOnlyBanner.
  ///
  /// In en, this message translates to:
  /// **'This course is archived and in read-only mode.'**
  String get courseArchivedReadOnlyBanner;

  /// No description provided for @courseAccessRevokedToast.
  ///
  /// In en, this message translates to:
  /// **'You no longer have access to this course.'**
  String get courseAccessRevokedToast;

  /// No description provided for @courseJoinCodeChipLabel.
  ///
  /// In en, this message translates to:
  /// **'Code: ⁦{code}⁩'**
  String courseJoinCodeChipLabel(String code);

  /// No description provided for @courseStudentIdChipLabel.
  ///
  /// In en, this message translates to:
  /// **'ID: ⁦{studentId}⁩'**
  String courseStudentIdChipLabel(String studentId);

  /// No description provided for @courseCapacityUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get courseCapacityUnlimited;

  /// No description provided for @courseCapacityLimited.
  ///
  /// In en, this message translates to:
  /// **'⁦{enrolled}⁩ / ⁦{max}⁩ students'**
  String courseCapacityLimited(int enrolled, int max);

  /// No description provided for @courseInfoAction.
  ///
  /// In en, this message translates to:
  /// **'Course Info & Policies'**
  String get courseInfoAction;

  /// No description provided for @courseSettingsAction.
  ///
  /// In en, this message translates to:
  /// **'Course Settings'**
  String get courseSettingsAction;

  /// No description provided for @leaveCourseAction.
  ///
  /// In en, this message translates to:
  /// **'Leave Course'**
  String get leaveCourseAction;

  /// No description provided for @removeCourseAction.
  ///
  /// In en, this message translates to:
  /// **'Remove Course'**
  String get removeCourseAction;

  /// No description provided for @courseInfoSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Course Information'**
  String get courseInfoSheetTitle;

  /// No description provided for @coursePolicySectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Course Policy'**
  String get coursePolicySectionTitle;

  /// No description provided for @gradingPolicySectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Grading Policy'**
  String get gradingPolicySectionTitle;

  /// No description provided for @noCoursePolicyProvided.
  ///
  /// In en, this message translates to:
  /// **'No course policy provided.'**
  String get noCoursePolicyProvided;

  /// No description provided for @noGradingPolicyProvided.
  ///
  /// In en, this message translates to:
  /// **'No grading policy provided.'**
  String get noGradingPolicyProvided;

  /// No description provided for @courseDetailsSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Enrollment & Access'**
  String get courseDetailsSectionTitle;

  /// No description provided for @courseCapacityLabel.
  ///
  /// In en, this message translates to:
  /// **'Capacity'**
  String get courseCapacityLabel;

  /// No description provided for @courseWaitlistStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Waitlist'**
  String get courseWaitlistStatusLabel;

  /// No description provided for @courseWaitlistEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get courseWaitlistEnabled;

  /// No description provided for @courseWaitlistDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get courseWaitlistDisabled;

  /// No description provided for @courseDomainValue.
  ///
  /// In en, this message translates to:
  /// **'@⁦{domain}⁩'**
  String courseDomainValue(String domain);

  /// No description provided for @courseSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Course Settings'**
  String get courseSettingsTitle;

  /// No description provided for @savingChangesAction.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get savingChangesAction;

  /// No description provided for @courseUpdatedToast.
  ///
  /// In en, this message translates to:
  /// **'Course settings updated.'**
  String get courseUpdatedToast;

  /// No description provided for @currentCoverImageLabel.
  ///
  /// In en, this message translates to:
  /// **'Current Cover Image'**
  String get currentCoverImageLabel;

  /// No description provided for @keepExistingCoverHint.
  ///
  /// In en, this message translates to:
  /// **'Existing cover image will be kept unless replaced or removed.'**
  String get keepExistingCoverHint;

  /// No description provided for @leaveCourseConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave Course'**
  String get leaveCourseConfirmTitle;

  /// No description provided for @leaveCourseConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to leave {courseName}? You will lose access to its materials and announcements.'**
  String leaveCourseConfirmMessage(String courseName);

  /// No description provided for @leftCourseSuccessToast.
  ///
  /// In en, this message translates to:
  /// **'You have left {courseName}.'**
  String leftCourseSuccessToast(String courseName);

  /// No description provided for @removeCourseSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove Course / Data'**
  String get removeCourseSheetTitle;

  /// No description provided for @removeCourseWarning.
  ///
  /// In en, this message translates to:
  /// **'Choose whether to remove the entire course, specific course data sections, or both. This action cannot be undone.'**
  String get removeCourseWarning;

  /// No description provided for @deleteEntireCourseLabel.
  ///
  /// In en, this message translates to:
  /// **'Delete entire course'**
  String get deleteEntireCourseLabel;

  /// No description provided for @deleteEntireCourseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Removes the course and all access from your courses list.'**
  String get deleteEntireCourseSubtitle;

  /// No description provided for @specificCourseDataLabel.
  ///
  /// In en, this message translates to:
  /// **'Specific Course Data'**
  String get specificCourseDataLabel;

  /// No description provided for @selectAllAction.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAllAction;

  /// No description provided for @clearAllAction.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get clearAllAction;

  /// No description provided for @removeSectionAnnouncements.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get removeSectionAnnouncements;

  /// No description provided for @removeSectionClasswork.
  ///
  /// In en, this message translates to:
  /// **'Classwork (Assignments & Quizzes)'**
  String get removeSectionClasswork;

  /// No description provided for @removeSectionContent.
  ///
  /// In en, this message translates to:
  /// **'Content (Modules & Materials)'**
  String get removeSectionContent;

  /// No description provided for @removeSectionPeople.
  ///
  /// In en, this message translates to:
  /// **'People (Enrollments & Waitlist)'**
  String get removeSectionPeople;

  /// No description provided for @removeSectionCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar Events'**
  String get removeSectionCalendar;

  /// No description provided for @removeSectionGrades.
  ///
  /// In en, this message translates to:
  /// **'Grades'**
  String get removeSectionGrades;

  /// No description provided for @removeSectionAttendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get removeSectionAttendance;

  /// No description provided for @validationRemoveSelectionRequired.
  ///
  /// In en, this message translates to:
  /// **'Select the course or at least one data section to remove.'**
  String get validationRemoveSelectionRequired;

  /// No description provided for @deleteCourseConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Entire Course?'**
  String get deleteCourseConfirmTitle;

  /// No description provided for @deleteCourseConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Deleting {courseName} permanently removes the course for all members and cannot be undone.'**
  String deleteCourseConfirmMessage(String courseName);

  /// No description provided for @deleteCourseAction.
  ///
  /// In en, this message translates to:
  /// **'Delete Course'**
  String get deleteCourseAction;

  /// No description provided for @removeSelectedDataAction.
  ///
  /// In en, this message translates to:
  /// **'Remove Selected Data'**
  String get removeSelectedDataAction;

  /// No description provided for @removingCourseDataAction.
  ///
  /// In en, this message translates to:
  /// **'Removing...'**
  String get removingCourseDataAction;

  /// No description provided for @courseDeletedSuccessToast.
  ///
  /// In en, this message translates to:
  /// **'Course deleted successfully.'**
  String get courseDeletedSuccessToast;

  /// No description provided for @courseDataClearedSuccessToast.
  ///
  /// In en, this message translates to:
  /// **'Selected course data removed successfully.'**
  String get courseDataClearedSuccessToast;

  /// No description provided for @courseTabAnnouncementsReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Announcements Stream'**
  String get courseTabAnnouncementsReadyTitle;

  /// No description provided for @courseTabAnnouncementsReadyBody.
  ///
  /// In en, this message translates to:
  /// **'Course announcements, multi-file attachments, and threaded comments arrive in the next update.'**
  String get courseTabAnnouncementsReadyBody;

  /// No description provided for @courseTabPendingBodyInstructor.
  ///
  /// In en, this message translates to:
  /// **'{tabName} management tools for instructors will appear here.'**
  String courseTabPendingBodyInstructor(String tabName);

  /// No description provided for @courseTabPendingBodyStudent.
  ///
  /// In en, this message translates to:
  /// **'Your {tabName} updates and items for this course will appear here.'**
  String courseTabPendingBodyStudent(String tabName);

  /// No description provided for @courseTabArchivedReadOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Read-only archive view'**
  String get courseTabArchivedReadOnlyHint;

  /// No description provided for @attachmentPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Attach Files'**
  String get attachmentPickerTitle;

  /// No description provided for @attachmentPickerTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take Photo'**
  String get attachmentPickerTakePhoto;

  /// No description provided for @attachmentPickerTakePhotoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Capture a document or board photo with camera'**
  String get attachmentPickerTakePhotoSubtitle;

  /// No description provided for @attachmentPickerPhotoLibrary.
  ///
  /// In en, this message translates to:
  /// **'Photo Library'**
  String get attachmentPickerPhotoLibrary;

  /// No description provided for @attachmentPickerPhotoLibrarySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select one or more images from gallery'**
  String get attachmentPickerPhotoLibrarySubtitle;

  /// No description provided for @attachmentPickerChooseFiles.
  ///
  /// In en, this message translates to:
  /// **'Choose Files'**
  String get attachmentPickerChooseFiles;

  /// No description provided for @attachmentPickerChooseFilesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick PDFs, documents, code, or archives (up to 50 MB)'**
  String get attachmentPickerChooseFilesSubtitle;

  /// No description provided for @attachmentPickerPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Camera or photo permission denied. Enable it in Settings.'**
  String get attachmentPickerPermissionDenied;

  /// No description provided for @announcementAttachmentLimitReached.
  ///
  /// In en, this message translates to:
  /// **'You can attach up to {maxCount} files at a time.'**
  String announcementAttachmentLimitReached(int maxCount);

  /// No description provided for @attachmentViewerLoadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Loading secure preview...'**
  String get attachmentViewerLoadingTitle;

  /// No description provided for @attachmentViewerLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Unable to open attachment'**
  String get attachmentViewerLoadFailedTitle;

  /// No description provided for @attachmentViewerLoadFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Could not load this file safely. Check your connection and try again.'**
  String get attachmentViewerLoadFailedBody;

  /// No description provided for @attachmentViewerRestrictedTitle.
  ///
  /// In en, this message translates to:
  /// **'In-App Preview Unavailable'**
  String get attachmentViewerRestrictedTitle;

  /// No description provided for @attachmentViewerRestrictedBody.
  ///
  /// In en, this message translates to:
  /// **'File {fileName} cannot be previewed in-app, and saving files to device storage is disabled by course policy.'**
  String attachmentViewerRestrictedBody(String fileName);

  /// No description provided for @attachmentDownloadsDisabledBadge.
  ///
  /// In en, this message translates to:
  /// **'Protected Course File'**
  String get attachmentDownloadsDisabledBadge;

  /// No description provided for @announcementPinnedBadge.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get announcementPinnedBadge;

  /// No description provided for @announcementCommentsOffBadge.
  ///
  /// In en, this message translates to:
  /// **'Comments off'**
  String get announcementCommentsOffBadge;

  /// No description provided for @announcementEditedTag.
  ///
  /// In en, this message translates to:
  /// **'(edited)'**
  String get announcementEditedTag;

  /// No description provided for @announcementActionsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Announcement options'**
  String get announcementActionsTooltip;

  /// No description provided for @announcementPinAction.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get announcementPinAction;

  /// No description provided for @announcementUnpinAction.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get announcementUnpinAction;

  /// No description provided for @announcementEditAction.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get announcementEditAction;

  /// No description provided for @announcementAttachmentsHeader.
  ///
  /// In en, this message translates to:
  /// **'Attachments ({count})'**
  String announcementAttachmentsHeader(String count);

  /// No description provided for @announcementPreviewAttachmentTooltip.
  ///
  /// In en, this message translates to:
  /// **'Preview securely in app'**
  String get announcementPreviewAttachmentTooltip;

  /// No description provided for @announcementCommentsDisabledLabel.
  ///
  /// In en, this message translates to:
  /// **'Comments are disabled'**
  String get announcementCommentsDisabledLabel;

  /// No description provided for @announcementCommentsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 comment} other{{count} comments}}'**
  String announcementCommentsCount(int count);

  /// No description provided for @announcementViewCommentsAction.
  ///
  /// In en, this message translates to:
  /// **'View comments'**
  String get announcementViewCommentsAction;

  /// No description provided for @announcementAddCommentHint.
  ///
  /// In en, this message translates to:
  /// **'Add a comment...'**
  String get announcementAddCommentHint;

  /// No description provided for @announcementNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New Announcement'**
  String get announcementNewTitle;

  /// No description provided for @announcementEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Announcement'**
  String get announcementEditTitle;

  /// No description provided for @announcementTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get announcementTitleLabel;

  /// No description provided for @announcementTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Enter announcement title...'**
  String get announcementTitleHint;

  /// No description provided for @announcementTitleRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Title is required.'**
  String get announcementTitleRequiredError;

  /// No description provided for @announcementTitleMaxLengthError.
  ///
  /// In en, this message translates to:
  /// **'Title must not exceed {maxLength} characters.'**
  String announcementTitleMaxLengthError(int maxLength);

  /// No description provided for @announcementContentLabel.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get announcementContentLabel;

  /// No description provided for @announcementContentHint.
  ///
  /// In en, this message translates to:
  /// **'Write your announcement...'**
  String get announcementContentHint;

  /// No description provided for @announcementContentRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Content is required.'**
  String get announcementContentRequiredError;

  /// No description provided for @announcementContentMaxLengthError.
  ///
  /// In en, this message translates to:
  /// **'Content must not exceed {maxLength} characters.'**
  String announcementContentMaxLengthError(int maxLength);

  /// No description provided for @announcementAttachmentsOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Attachments (optional)'**
  String get announcementAttachmentsOptionalLabel;

  /// No description provided for @announcementRestoreFilesAction.
  ///
  /// In en, this message translates to:
  /// **'Restore removed'**
  String get announcementRestoreFilesAction;

  /// No description provided for @announcementAddFilesAction.
  ///
  /// In en, this message translates to:
  /// **'Add files'**
  String get announcementAddFilesAction;

  /// No description provided for @announcementPinOptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Pin announcement'**
  String get announcementPinOptionLabel;

  /// No description provided for @announcementAllowCommentsOptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Enable comments'**
  String get announcementAllowCommentsOptionLabel;

  /// No description provided for @announcementPostAction.
  ///
  /// In en, this message translates to:
  /// **'Post Announcement'**
  String get announcementPostAction;

  /// No description provided for @announcementPostingAction.
  ///
  /// In en, this message translates to:
  /// **'Posting...'**
  String get announcementPostingAction;

  /// No description provided for @announcementDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Announcement?'**
  String get announcementDeleteConfirmTitle;

  /// No description provided for @announcementDeleteConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{title}\"? This cannot be undone.'**
  String announcementDeleteConfirmMessage(String title);

  /// No description provided for @announcementNewAction.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get announcementNewAction;

  /// No description provided for @announcementsLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Failed to load announcements'**
  String get announcementsLoadErrorTitle;

  /// No description provided for @announcementsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No announcements yet'**
  String get announcementsEmptyTitle;

  /// No description provided for @announcementsEmptyInstructorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share course updates, schedules, or files with your students.'**
  String get announcementsEmptyInstructorSubtitle;

  /// No description provided for @announcementsEmptyStudentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Course updates from your instructors will appear here.'**
  String get announcementsEmptyStudentSubtitle;

  /// No description provided for @announcementCommentsSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get announcementCommentsSheetTitle;

  /// No description provided for @announcementCommentsDisabledNotice.
  ///
  /// In en, this message translates to:
  /// **'New comments are disabled. Showing existing comments.'**
  String get announcementCommentsDisabledNotice;

  /// No description provided for @announcementCommentsLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Failed to load comments'**
  String get announcementCommentsLoadErrorTitle;

  /// No description provided for @announcementNoCommentsTitle.
  ///
  /// In en, this message translates to:
  /// **'No comments yet'**
  String get announcementNoCommentsTitle;

  /// No description provided for @announcementNoCommentsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start the discussion with a comment.'**
  String get announcementNoCommentsSubtitle;

  /// No description provided for @announcementCommentActionsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Comment options'**
  String get announcementCommentActionsTooltip;

  /// No description provided for @announcementReplyingToLabel.
  ///
  /// In en, this message translates to:
  /// **'Replying to {authorName}'**
  String announcementReplyingToLabel(String authorName);

  /// No description provided for @announcementReplyAction.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get announcementReplyAction;

  /// No description provided for @announcementShowRepliesAction.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show ⁦1⁩ reply} other{Show ⁦{count}⁩ replies}}'**
  String announcementShowRepliesAction(int count);

  /// No description provided for @announcementShowMoreRepliesAction.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show ⁦1⁩ more reply} other{Show ⁦{count}⁩ more replies}}'**
  String announcementShowMoreRepliesAction(int count);

  /// No description provided for @attachmentErrorTooLarge.
  ///
  /// In en, this message translates to:
  /// **'File exceeds the ⁦50 MB⁩ limit. Please choose a smaller file.'**
  String get attachmentErrorTooLarge;

  /// No description provided for @attachmentErrorInvalidFormat.
  ///
  /// In en, this message translates to:
  /// **'Unsupported or invalid file format. Check allowed file types and try again.'**
  String get attachmentErrorInvalidFormat;

  /// No description provided for @attachmentErrorUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the selected file. Please choose another file.'**
  String get attachmentErrorUnreadable;

  /// No description provided for @attachmentPickerStageFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not prepare the selected file for upload. Please try again.'**
  String get attachmentPickerStageFailed;

  /// No description provided for @pdfViewerPluginUnavailableNotice.
  ///
  /// In en, this message translates to:
  /// **'PDF viewer plugin is not active in this build yet. Run a full app rebuild and reinstall.'**
  String get pdfViewerPluginUnavailableNotice;

  /// No description provided for @pdfJumpToPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Go to page'**
  String get pdfJumpToPageTitle;

  /// No description provided for @pdfJumpToPageHint.
  ///
  /// In en, this message translates to:
  /// **'Page (⁦1–{totalPages}⁩)'**
  String pdfJumpToPageHint(int totalPages);

  /// No description provided for @pdfJumpToPageAction.
  ///
  /// In en, this message translates to:
  /// **'Go'**
  String get pdfJumpToPageAction;

  /// No description provided for @pdfJumpToPageInvalidError.
  ///
  /// In en, this message translates to:
  /// **'Enter a page between ⁦1⁩ and ⁦{totalPages}⁩.'**
  String pdfJumpToPageInvalidError(int totalPages);

  /// No description provided for @pdfPageIndicatorTooltip.
  ///
  /// In en, this message translates to:
  /// **'Jump to page'**
  String get pdfPageIndicatorTooltip;

  /// No description provided for @pdfZoomInTooltip.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get pdfZoomInTooltip;

  /// No description provided for @pdfZoomOutTooltip.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get pdfZoomOutTooltip;

  /// No description provided for @pdfZoomResetTooltip.
  ///
  /// In en, this message translates to:
  /// **'Reset zoom to 100%'**
  String get pdfZoomResetTooltip;

  /// No description provided for @announcementHideRepliesAction.
  ///
  /// In en, this message translates to:
  /// **'Hide replies'**
  String get announcementHideRepliesAction;

  /// No description provided for @announcementWriteReplyHint.
  ///
  /// In en, this message translates to:
  /// **'Write a reply...'**
  String get announcementWriteReplyHint;

  /// No description provided for @announcementSendCommentTooltip.
  ///
  /// In en, this message translates to:
  /// **'Send comment'**
  String get announcementSendCommentTooltip;

  /// No description provided for @announcementDeleteCommentConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Comment?'**
  String get announcementDeleteCommentConfirmTitle;

  /// No description provided for @announcementDeleteCommentConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this comment and any replies? This cannot be undone.'**
  String get announcementDeleteCommentConfirmMessage;

  /// No description provided for @contentSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Course Materials'**
  String get contentSectionTitle;

  /// No description provided for @contentAddModuleAction.
  ///
  /// In en, this message translates to:
  /// **'Add Module'**
  String get contentAddModuleAction;

  /// No description provided for @contentAddContentAction.
  ///
  /// In en, this message translates to:
  /// **'Add Content'**
  String get contentAddContentAction;

  /// No description provided for @contentEditModuleAction.
  ///
  /// In en, this message translates to:
  /// **'Edit module'**
  String get contentEditModuleAction;

  /// No description provided for @contentDeleteModuleAction.
  ///
  /// In en, this message translates to:
  /// **'Delete module'**
  String get contentDeleteModuleAction;

  /// No description provided for @contentDeleteMaterialAction.
  ///
  /// In en, this message translates to:
  /// **'Delete file'**
  String get contentDeleteMaterialAction;

  /// No description provided for @contentViewMaterialAction.
  ///
  /// In en, this message translates to:
  /// **'View file'**
  String get contentViewMaterialAction;

  /// No description provided for @contentMoveUpAction.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get contentMoveUpAction;

  /// No description provided for @contentMoveDownAction.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get contentMoveDownAction;

  /// No description provided for @contentDragReorderTooltip.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder'**
  String get contentDragReorderTooltip;

  /// No description provided for @contentModuleOptionsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Module options'**
  String get contentModuleOptionsTooltip;

  /// No description provided for @contentMaterialOptionsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Material options'**
  String get contentMaterialOptionsTooltip;

  /// No description provided for @contentLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Failed to load course materials'**
  String get contentLoadErrorTitle;

  /// No description provided for @contentEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No modules yet'**
  String get contentEmptyTitle;

  /// No description provided for @contentEmptyInstructorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create a module to organize lecture slides, documents, and course media.'**
  String get contentEmptyInstructorSubtitle;

  /// No description provided for @contentEmptyStudentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Course modules and study materials from your instructors will appear here.'**
  String get contentEmptyStudentSubtitle;

  /// No description provided for @contentModuleEmptyInstructor.
  ///
  /// In en, this message translates to:
  /// **'No materials in this module yet. Add content to share files.'**
  String get contentModuleEmptyInstructor;

  /// No description provided for @contentModuleEmptyStudent.
  ///
  /// In en, this message translates to:
  /// **'No materials available in this module yet.'**
  String get contentModuleEmptyStudent;

  /// No description provided for @contentMaterialsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{⁦1⁩ item} other{⁦{count}⁩ items}}'**
  String contentMaterialsCount(int count);

  /// No description provided for @contentNewModuleTitle.
  ///
  /// In en, this message translates to:
  /// **'New Module'**
  String get contentNewModuleTitle;

  /// No description provided for @contentEditModuleTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Module'**
  String get contentEditModuleTitle;

  /// No description provided for @contentModuleNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Module Name'**
  String get contentModuleNameLabel;

  /// No description provided for @contentModuleNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Week 5: Database Normalization'**
  String get contentModuleNameHint;

  /// No description provided for @contentModuleNameRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Module name is required.'**
  String get contentModuleNameRequiredError;

  /// No description provided for @contentModuleNameMaxLengthError.
  ///
  /// In en, this message translates to:
  /// **'Module name must not exceed ⁦{maxLength}⁩ characters.'**
  String contentModuleNameMaxLengthError(int maxLength);

  /// No description provided for @contentModuleDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get contentModuleDescriptionLabel;

  /// No description provided for @contentModuleDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Enter module description...'**
  String get contentModuleDescriptionHint;

  /// No description provided for @contentModuleDescriptionMaxLengthError.
  ///
  /// In en, this message translates to:
  /// **'Description must not exceed ⁦{maxLength}⁩ characters.'**
  String contentModuleDescriptionMaxLengthError(int maxLength);

  /// No description provided for @contentCreateModuleButton.
  ///
  /// In en, this message translates to:
  /// **'Create Module'**
  String get contentCreateModuleButton;

  /// No description provided for @contentCreatingModuleButton.
  ///
  /// In en, this message translates to:
  /// **'Creating...'**
  String get contentCreatingModuleButton;

  /// No description provided for @contentUpdateModuleButton.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get contentUpdateModuleButton;

  /// No description provided for @contentUpdatingModuleButton.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get contentUpdatingModuleButton;

  /// No description provided for @contentModuleCreatedToast.
  ///
  /// In en, this message translates to:
  /// **'Module created successfully.'**
  String get contentModuleCreatedToast;

  /// No description provided for @contentModuleUpdatedToast.
  ///
  /// In en, this message translates to:
  /// **'Module updated successfully.'**
  String get contentModuleUpdatedToast;

  /// No description provided for @contentModuleDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Module deleted successfully.'**
  String get contentModuleDeletedToast;

  /// No description provided for @contentMaterialUploadedToast.
  ///
  /// In en, this message translates to:
  /// **'Content uploaded successfully.'**
  String get contentMaterialUploadedToast;

  /// No description provided for @contentMaterialDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'File deleted successfully.'**
  String get contentMaterialDeletedToast;

  /// No description provided for @contentModuleDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Module?'**
  String get contentModuleDeleteConfirmTitle;

  /// No description provided for @contentModuleDeleteConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\" and all materials inside it? This cannot be undone.'**
  String contentModuleDeleteConfirmMessage(String name);

  /// No description provided for @contentMaterialDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete File?'**
  String get contentMaterialDeleteConfirmTitle;

  /// No description provided for @contentMaterialDeleteConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{fileName}\"? This cannot be undone.'**
  String contentMaterialDeleteConfirmMessage(String fileName);

  /// No description provided for @contentUploadTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Content'**
  String get contentUploadTitle;

  /// No description provided for @contentSelectModuleLabel.
  ///
  /// In en, this message translates to:
  /// **'Target Module'**
  String get contentSelectModuleLabel;

  /// No description provided for @contentSelectModuleHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a module...'**
  String get contentSelectModuleHint;

  /// No description provided for @contentSelectModuleRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Please select a module.'**
  String get contentSelectModuleRequiredError;

  /// No description provided for @contentMaterialFileLabel.
  ///
  /// In en, this message translates to:
  /// **'Material File'**
  String get contentMaterialFileLabel;

  /// No description provided for @contentChooseFileAction.
  ///
  /// In en, this message translates to:
  /// **'Choose file'**
  String get contentChooseFileAction;

  /// No description provided for @contentReplaceFileAction.
  ///
  /// In en, this message translates to:
  /// **'Change file'**
  String get contentReplaceFileAction;

  /// No description provided for @contentNoFileChosenLabel.
  ///
  /// In en, this message translates to:
  /// **'No file chosen'**
  String get contentNoFileChosenLabel;

  /// No description provided for @contentFilePickerHint.
  ///
  /// In en, this message translates to:
  /// **'Docs up to ⁦30 MB⁩, images/audio up to ⁦10 MB⁩, videos up to ⁦500 MB⁩.'**
  String get contentFilePickerHint;

  /// No description provided for @contentFileRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Please select a file to upload.'**
  String get contentFileRequiredError;

  /// No description provided for @contentUploadButton.
  ///
  /// In en, this message translates to:
  /// **'Upload Content'**
  String get contentUploadButton;

  /// No description provided for @contentUploadingButton.
  ///
  /// In en, this message translates to:
  /// **'Uploading...'**
  String get contentUploadingButton;

  /// No description provided for @contentUploadProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'Uploading ⁦{percent}%⁩'**
  String contentUploadProgressLabel(int percent);

  /// No description provided for @contentUploadTooLargeError.
  ///
  /// In en, this message translates to:
  /// **'File exceeds the maximum allowed upload size.'**
  String get contentUploadTooLargeError;

  /// No description provided for @contentReorderModulesError.
  ///
  /// In en, this message translates to:
  /// **'Failed to reorder modules. Order reverted.'**
  String get contentReorderModulesError;

  /// No description provided for @contentReorderMaterialsError.
  ///
  /// In en, this message translates to:
  /// **'Failed to reorder materials. Order reverted.'**
  String get contentReorderMaterialsError;

  /// No description provided for @contentMediaPlaybackPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'In-App Media Playback Coming Next'**
  String get contentMediaPlaybackPendingTitle;

  /// No description provided for @contentMediaPlaybackPendingBody.
  ///
  /// In en, this message translates to:
  /// **'\"⁦{fileName}⁩\" is a protected audio/video file. Protected media playback and offline vault support arrive in the next update.'**
  String contentMediaPlaybackPendingBody(String fileName);

  /// No description provided for @contentFileTooLargePreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'File Exceeds Quick Preview Limit'**
  String get contentFileTooLargePreviewTitle;

  /// No description provided for @contentFileTooLargePreviewBody.
  ///
  /// In en, this message translates to:
  /// **'\"⁦{fileName}⁩\" (⁦{size}⁩) is larger than the ⁦50 MB⁩ in-memory preview limit. Offline vault viewing arrives in the next update.'**
  String contentFileTooLargePreviewBody(String fileName, String size);

  /// No description provided for @contentGotItAction.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get contentGotItAction;

  /// No description provided for @contentFabTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add module or content'**
  String get contentFabTooltip;

  /// No description provided for @contentAddContentRequiresModuleHint.
  ///
  /// In en, this message translates to:
  /// **'Add a module first'**
  String get contentAddContentRequiresModuleHint;

  /// No description provided for @mediaPlayerLoadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Preparing secure playback...'**
  String get mediaPlayerLoadingTitle;

  /// No description provided for @mediaPlayerLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Unable to play media'**
  String get mediaPlayerLoadFailedTitle;

  /// No description provided for @mediaPlayerLoadFailedBody.
  ///
  /// In en, this message translates to:
  /// **'This media file could not be loaded. Check your connection and try again.'**
  String get mediaPlayerLoadFailedBody;

  /// No description provided for @mediaPlayerCodecUnsupportedTitle.
  ///
  /// In en, this message translates to:
  /// **'Unsupported Media Format'**
  String get mediaPlayerCodecUnsupportedTitle;

  /// No description provided for @mediaPlayerCodecUnsupportedBody.
  ///
  /// In en, this message translates to:
  /// **'\"⁦{fileName}⁩\" cannot be decoded by this device. Protected files cannot be exported outside Greyboard.'**
  String mediaPlayerCodecUnsupportedBody(String fileName);

  /// No description provided for @mediaPlayerPlayTooltip.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get mediaPlayerPlayTooltip;

  /// No description provided for @mediaPlayerPauseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get mediaPlayerPauseTooltip;

  /// No description provided for @mediaPlayerReplay10Tooltip.
  ///
  /// In en, this message translates to:
  /// **'Rewind 10 seconds'**
  String get mediaPlayerReplay10Tooltip;

  /// No description provided for @mediaPlayerForward10Tooltip.
  ///
  /// In en, this message translates to:
  /// **'Forward 10 seconds'**
  String get mediaPlayerForward10Tooltip;

  /// No description provided for @mediaPlayerMuteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get mediaPlayerMuteTooltip;

  /// No description provided for @mediaPlayerUnmuteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get mediaPlayerUnmuteTooltip;

  /// No description provided for @mediaPlayerSpeedTooltip.
  ///
  /// In en, this message translates to:
  /// **'Playback speed'**
  String get mediaPlayerSpeedTooltip;

  /// No description provided for @mediaPlayerFullscreenTooltip.
  ///
  /// In en, this message translates to:
  /// **'Fullscreen'**
  String get mediaPlayerFullscreenTooltip;

  /// No description provided for @mediaPlayerExitFullscreenTooltip.
  ///
  /// In en, this message translates to:
  /// **'Exit fullscreen'**
  String get mediaPlayerExitFullscreenTooltip;

  /// No description provided for @mediaPlayerProtectedNotice.
  ///
  /// In en, this message translates to:
  /// **'Recording protected'**
  String get mediaPlayerProtectedNotice;

  /// No description provided for @offlineBannerActionOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offlineBannerActionOffline;

  /// No description provided for @offlineBannerActionSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get offlineBannerActionSaved;

  /// No description provided for @offlineBannerActionProgress.
  ///
  /// In en, this message translates to:
  /// **'⁦{percent}%⁩'**
  String offlineBannerActionProgress(int percent);

  /// No description provided for @offlineBannerActionTooltip.
  ///
  /// In en, this message translates to:
  /// **'Manage offline course copy'**
  String get offlineBannerActionTooltip;

  /// No description provided for @offlineVaultSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Save Course for Offline'**
  String get offlineVaultSheetTitle;

  /// No description provided for @offlineVaultSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Files stay AES-256 encrypted inside Greyboard for offline viewing and playback without exporting to device storage.'**
  String get offlineVaultSheetSubtitle;

  /// No description provided for @offlineVaultScopeAllTitle.
  ///
  /// In en, this message translates to:
  /// **'All available tabs'**
  String get offlineVaultScopeAllTitle;

  /// No description provided for @offlineVaultScopeAllSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Announcements, Classwork (Assignments & Quizzes), Course Content & schedule'**
  String get offlineVaultScopeAllSubtitle;

  /// No description provided for @offlineVaultScopeCustomTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose specific tabs'**
  String get offlineVaultScopeCustomTitle;

  /// No description provided for @offlineVaultScopeCustomSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select which tabs to encrypt on this device'**
  String get offlineVaultScopeCustomSubtitle;

  /// No description provided for @offlineVaultTabAnnouncementsDesc.
  ///
  /// In en, this message translates to:
  /// **'Announcement file attachments'**
  String get offlineVaultTabAnnouncementsDesc;

  /// No description provided for @offlineVaultTabClassworkDesc.
  ///
  /// In en, this message translates to:
  /// **'Assignment briefs, attachments & quiz schedule'**
  String get offlineVaultTabClassworkDesc;

  /// No description provided for @offlineVaultTabContentDesc.
  ///
  /// In en, this message translates to:
  /// **'Lecture PDFs, slides, videos & audio'**
  String get offlineVaultTabContentDesc;

  /// No description provided for @offlineVaultTabSavedCount.
  ///
  /// In en, this message translates to:
  /// **'⁦{count}⁩ saved'**
  String offlineVaultTabSavedCount(int count);

  /// No description provided for @offlineVaultTabMetadataSaved.
  ///
  /// In en, this message translates to:
  /// **'Metadata synced (⁦{count}⁩)'**
  String offlineVaultTabMetadataSaved(int count);

  /// No description provided for @offlineVaultProgressItems.
  ///
  /// In en, this message translates to:
  /// **'⁦{completed} / {total}⁩ items'**
  String offlineVaultProgressItems(int completed, int total);

  /// No description provided for @offlineVaultProgressPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing offline files...'**
  String get offlineVaultProgressPreparing;

  /// No description provided for @offlineVaultProgressBytes.
  ///
  /// In en, this message translates to:
  /// **'⁦{received} / {total}⁩'**
  String offlineVaultProgressBytes(String received, String total);

  /// No description provided for @offlineVaultCancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get offlineVaultCancelAction;

  /// No description provided for @offlineVaultSaveAction.
  ///
  /// In en, this message translates to:
  /// **'Save for Offline'**
  String get offlineVaultSaveAction;

  /// No description provided for @offlineVaultSyncAction.
  ///
  /// In en, this message translates to:
  /// **'Update / Sync Offline Copy'**
  String get offlineVaultSyncAction;

  /// No description provided for @offlineVaultRemoveAction.
  ///
  /// In en, this message translates to:
  /// **'Remove Offline Copy'**
  String get offlineVaultRemoveAction;

  /// No description provided for @offlineVaultRemoveConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove offline copy?'**
  String get offlineVaultRemoveConfirmTitle;

  /// No description provided for @offlineVaultRemoveConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Encrypted offline files for \"⁦{courseName}⁩\" will be deleted from this device. You can download them again anytime.'**
  String offlineVaultRemoveConfirmMessage(String courseName);

  /// No description provided for @offlineVaultStorageSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Encrypted Vault Storage'**
  String get offlineVaultStorageSummaryTitle;

  /// No description provided for @offlineVaultCourseSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Course size: ⁦{size}⁩'**
  String offlineVaultCourseSizeLabel(String size);

  /// No description provided for @offlineVaultTotalUsageLabel.
  ///
  /// In en, this message translates to:
  /// **'Device vault: ⁦{used} / {limit}⁩'**
  String offlineVaultTotalUsageLabel(String used, String limit);

  /// No description provided for @offlineVaultNearQuotaWarning.
  ///
  /// In en, this message translates to:
  /// **'Offline storage is above ⁦1.5 GB⁩. Consider clearing older courses soon.'**
  String get offlineVaultNearQuotaWarning;

  /// No description provided for @offlineVaultQuotaExceededError.
  ///
  /// In en, this message translates to:
  /// **'Cannot save: offline vault would exceed the ⁦2 GB⁩ device cap. Remove an offline course to free space.'**
  String get offlineVaultQuotaExceededError;

  /// No description provided for @offlineVaultSyncSuccessToast.
  ///
  /// In en, this message translates to:
  /// **'Offline copy ready (⁦{count}⁩ items saved).'**
  String offlineVaultSyncSuccessToast(int count);

  /// No description provided for @offlineVaultPartialErrorToast.
  ///
  /// In en, this message translates to:
  /// **'Saved with ⁦{count}⁩ item(s) skipped due to validation or server error.'**
  String offlineVaultPartialErrorToast(int count);

  /// No description provided for @offlineVaultCancelledToast.
  ///
  /// In en, this message translates to:
  /// **'Offline download cancelled.'**
  String get offlineVaultCancelledToast;

  /// No description provided for @offlineVaultRemovedToast.
  ///
  /// In en, this message translates to:
  /// **'Offline copy removed.'**
  String get offlineVaultRemovedToast;

  /// No description provided for @peopleMembersSegment.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get peopleMembersSegment;

  /// No description provided for @peopleRequestsTabLabel.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get peopleRequestsTabLabel;

  /// No description provided for @peopleRequestsSegment.
  ///
  /// In en, this message translates to:
  /// **'Requests (⁦{count}⁩)'**
  String peopleRequestsSegment(int count);

  /// No description provided for @peopleSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name, email, or student ID...'**
  String get peopleSearchHint;

  /// No description provided for @peopleInstructorsSection.
  ///
  /// In en, this message translates to:
  /// **'Instructors'**
  String get peopleInstructorsSection;

  /// No description provided for @peopleStudentsSection.
  ///
  /// In en, this message translates to:
  /// **'Students'**
  String get peopleStudentsSection;

  /// No description provided for @peopleWaitlistSection.
  ///
  /// In en, this message translates to:
  /// **'Waitlist Requests'**
  String get peopleWaitlistSection;

  /// No description provided for @peopleYouTag.
  ///
  /// In en, this message translates to:
  /// **'(You)'**
  String get peopleYouTag;

  /// No description provided for @peopleStudentIdLabel.
  ///
  /// In en, this message translates to:
  /// **'ID: ⁦{id}⁩'**
  String peopleStudentIdLabel(String id);

  /// No description provided for @peopleRequestedOnLabel.
  ///
  /// In en, this message translates to:
  /// **'Requested ⁦{date}⁩'**
  String peopleRequestedOnLabel(String date);

  /// No description provided for @peopleSelectModeAction.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get peopleSelectModeAction;

  /// No description provided for @peopleSelectAllAction.
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get peopleSelectAllAction;

  /// No description provided for @peopleClearSelectionAction.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get peopleClearSelectionAction;

  /// No description provided for @peopleSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'⁦{count}⁩ selected'**
  String peopleSelectedCount(int count);

  /// No description provided for @peopleAcceptAction.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get peopleAcceptAction;

  /// No description provided for @peopleRejectAction.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get peopleRejectAction;

  /// No description provided for @peopleAcceptSelectedAction.
  ///
  /// In en, this message translates to:
  /// **'Accept Selected'**
  String get peopleAcceptSelectedAction;

  /// No description provided for @peopleRejectSelectedAction.
  ///
  /// In en, this message translates to:
  /// **'Reject Selected'**
  String get peopleRejectSelectedAction;

  /// No description provided for @peoplePromoteToInstructorAction.
  ///
  /// In en, this message translates to:
  /// **'Promote to Instructor'**
  String get peoplePromoteToInstructorAction;

  /// No description provided for @peopleRemoveMemberAction.
  ///
  /// In en, this message translates to:
  /// **'Remove from Course'**
  String get peopleRemoveMemberAction;

  /// No description provided for @peoplePromoteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Promote to Instructor?'**
  String get peoplePromoteConfirmTitle;

  /// No description provided for @peoplePromoteConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'⁦{name}⁩ will gain instructor permissions to manage announcements, content, classwork, grades, attendance, and student requests.'**
  String peoplePromoteConfirmMessage(String name);

  /// No description provided for @peopleRemoveStudentConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove Student?'**
  String get peopleRemoveStudentConfirmTitle;

  /// No description provided for @peopleRemoveInstructorConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove Instructor?'**
  String get peopleRemoveInstructorConfirmTitle;

  /// No description provided for @peopleRemoveMemberConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'⁦{name}⁩ (⁦{email}⁩) will lose access to this course immediately.'**
  String peopleRemoveMemberConfirmMessage(String name, String email);

  /// No description provided for @peopleRejectRequestConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Reject Join Request?'**
  String get peopleRejectRequestConfirmTitle;

  /// No description provided for @peopleRejectRequestConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Reject enrollment request from ⁦{name}⁩ (⁦{email}⁩)?'**
  String peopleRejectRequestConfirmMessage(String name, String email);

  /// No description provided for @peopleBulkAcceptConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Accept Selected Requests?'**
  String get peopleBulkAcceptConfirmTitle;

  /// No description provided for @peopleBulkAcceptConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Accept ⁦{count}⁩ pending join request(s)? Requests exceeding course capacity will be rejected automatically.'**
  String peopleBulkAcceptConfirmMessage(int count);

  /// No description provided for @peopleBulkRejectConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Reject Selected Requests?'**
  String get peopleBulkRejectConfirmTitle;

  /// No description provided for @peopleBulkRejectConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Reject ⁦{count}⁩ pending join request(s)?'**
  String peopleBulkRejectConfirmMessage(int count);

  /// No description provided for @peopleLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load course people'**
  String get peopleLoadErrorTitle;

  /// No description provided for @peopleEmptyMembersTitle.
  ///
  /// In en, this message translates to:
  /// **'No members yet'**
  String get peopleEmptyMembersTitle;

  /// No description provided for @peopleEmptyMembersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share the course join code so students can enroll.'**
  String get peopleEmptyMembersSubtitle;

  /// No description provided for @peopleEmptyRequestsTitle.
  ///
  /// In en, this message translates to:
  /// **'No pending requests'**
  String get peopleEmptyRequestsTitle;

  /// No description provided for @peopleEmptyRequestsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'New student join requests awaiting approval will appear here.'**
  String get peopleEmptyRequestsSubtitle;

  /// No description provided for @peopleNoSearchResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching people'**
  String get peopleNoSearchResultsTitle;

  /// No description provided for @peopleNoSearchResultsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try a different name, email, or student ID.'**
  String get peopleNoSearchResultsSubtitle;

  /// No description provided for @peopleAcceptedToast.
  ///
  /// In en, this message translates to:
  /// **'Request accepted.'**
  String get peopleAcceptedToast;

  /// No description provided for @peopleRejectedToast.
  ///
  /// In en, this message translates to:
  /// **'Request rejected.'**
  String get peopleRejectedToast;

  /// No description provided for @peoplePromotedToast.
  ///
  /// In en, this message translates to:
  /// **'Member promoted to instructor.'**
  String get peoplePromotedToast;

  /// No description provided for @peopleRemovedToast.
  ///
  /// In en, this message translates to:
  /// **'Member removed from course.'**
  String get peopleRemovedToast;

  /// No description provided for @peopleBulkAcceptedToast.
  ///
  /// In en, this message translates to:
  /// **'Accepted ⁦{accepted}⁩ request(s).'**
  String peopleBulkAcceptedToast(int accepted);

  /// No description provided for @peopleBulkAcceptedPartialToast.
  ///
  /// In en, this message translates to:
  /// **'Accepted ⁦{accepted}⁩ request(s); ⁦{rejectedCapacity}⁩ rejected due to course capacity.'**
  String peopleBulkAcceptedPartialToast(int accepted, int rejectedCapacity);

  /// No description provided for @peopleBulkRejectedToast.
  ///
  /// In en, this message translates to:
  /// **'Rejected ⁦{rejected}⁩ request(s).'**
  String peopleBulkRejectedToast(int rejected);

  /// No description provided for @peopleBulkRejectedCapacityOnlyToast.
  ///
  /// In en, this message translates to:
  /// **'⁦{rejectedCapacity}⁩ request(s) could not be accepted because the course is full.'**
  String peopleBulkRejectedCapacityOnlyToast(int rejectedCapacity);

  /// No description provided for @peopleCourseFullError.
  ///
  /// In en, this message translates to:
  /// **'Cannot accept: this course has reached its maximum number of students.'**
  String get peopleCourseFullError;

  /// No description provided for @peopleCreatorOnlyActionError.
  ///
  /// In en, this message translates to:
  /// **'Only the course creator can perform this action.'**
  String get peopleCreatorOnlyActionError;

  /// No description provided for @peopleAlreadyInstructorError.
  ///
  /// In en, this message translates to:
  /// **'This member is already an instructor.'**
  String get peopleAlreadyInstructorError;

  /// No description provided for @peopleEnrollmentNotPendingError.
  ///
  /// In en, this message translates to:
  /// **'This request is no longer pending.'**
  String get peopleEnrollmentNotPendingError;

  /// No description provided for @peopleWaitlistDisabledError.
  ///
  /// In en, this message translates to:
  /// **'Waitlist is not enabled for this course.'**
  String get peopleWaitlistDisabledError;

  /// No description provided for @attendanceGenerateQrAction.
  ///
  /// In en, this message translates to:
  /// **'Generate QR Code'**
  String get attendanceGenerateQrAction;

  /// No description provided for @attendanceCheckInAction.
  ///
  /// In en, this message translates to:
  /// **'Check In'**
  String get attendanceCheckInAction;

  /// No description provided for @attendanceEnterCodeAction.
  ///
  /// In en, this message translates to:
  /// **'Enter Code'**
  String get attendanceEnterCodeAction;

  /// No description provided for @attendanceLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load attendance'**
  String get attendanceLoadErrorTitle;

  /// No description provided for @attendanceEmptyInstructorTitle.
  ///
  /// In en, this message translates to:
  /// **'No attendance topics yet'**
  String get attendanceEmptyInstructorTitle;

  /// No description provided for @attendanceEmptyInstructorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Generate a QR code to start your first attendance session.'**
  String get attendanceEmptyInstructorSubtitle;

  /// No description provided for @attendanceEmptyStudentTitle.
  ///
  /// In en, this message translates to:
  /// **'No published attendance records'**
  String get attendanceEmptyStudentTitle;

  /// No description provided for @attendanceEmptyStudentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Published attendance sessions will appear here. Use Check In when your instructor shares an active code.'**
  String get attendanceEmptyStudentSubtitle;

  /// No description provided for @attendanceAttendedCountBadge.
  ///
  /// In en, this message translates to:
  /// **'⁦{count}⁩ attended'**
  String attendanceAttendedCountBadge(int count);

  /// No description provided for @attendancePointsBadge.
  ///
  /// In en, this message translates to:
  /// **'⁦{points}⁩ pts'**
  String attendancePointsBadge(String points);

  /// No description provided for @attendanceStudentScoreBadge.
  ///
  /// In en, this message translates to:
  /// **'⁦{score}⁩ / ⁦{total}⁩ pts'**
  String attendanceStudentScoreBadge(String score, String total);

  /// No description provided for @attendanceStatusAttended.
  ///
  /// In en, this message translates to:
  /// **'Attended'**
  String get attendanceStatusAttended;

  /// No description provided for @attendanceStatusNotAttended.
  ///
  /// In en, this message translates to:
  /// **'Not Attended'**
  String get attendanceStatusNotAttended;

  /// No description provided for @attendanceNoScansYet.
  ///
  /// In en, this message translates to:
  /// **'No students have checked in for this topic yet.'**
  String get attendanceNoScansYet;

  /// No description provided for @attendanceAddStudentAction.
  ///
  /// In en, this message translates to:
  /// **'Add Student'**
  String get attendanceAddStudentAction;

  /// No description provided for @attendancePublishGradesAction.
  ///
  /// In en, this message translates to:
  /// **'Publish Grades'**
  String get attendancePublishGradesAction;

  /// No description provided for @attendanceDeleteTopicAction.
  ///
  /// In en, this message translates to:
  /// **'Delete Topic'**
  String get attendanceDeleteTopicAction;

  /// No description provided for @attendanceRemoveScanAction.
  ///
  /// In en, this message translates to:
  /// **'Remove Record'**
  String get attendanceRemoveScanAction;

  /// No description provided for @attendanceReissueQrAction.
  ///
  /// In en, this message translates to:
  /// **'New QR Code'**
  String get attendanceReissueQrAction;

  /// No description provided for @attendanceGenerateQrSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Generate QR Code'**
  String get attendanceGenerateQrSheetTitle;

  /// No description provided for @attendanceExistingTopicsLabel.
  ///
  /// In en, this message translates to:
  /// **'Existing Topics'**
  String get attendanceExistingTopicsLabel;

  /// No description provided for @attendanceTopicNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Topic Name'**
  String get attendanceTopicNameLabel;

  /// No description provided for @attendanceTopicNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Lecture 1, Lab 3'**
  String get attendanceTopicNameHint;

  /// No description provided for @attendanceDurationLabel.
  ///
  /// In en, this message translates to:
  /// **'Duration (minutes)'**
  String get attendanceDurationLabel;

  /// No description provided for @attendanceDurationHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 15'**
  String get attendanceDurationHint;

  /// No description provided for @attendanceExpectedStudentsLabel.
  ///
  /// In en, this message translates to:
  /// **'Expected Students'**
  String get attendanceExpectedStudentsLabel;

  /// No description provided for @attendanceExpectedStudentsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 40'**
  String get attendanceExpectedStudentsHint;

  /// No description provided for @attendancePointsLabel.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get attendancePointsLabel;

  /// No description provided for @attendancePointsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 5'**
  String get attendancePointsHint;

  /// No description provided for @attendancePointsRequiredHint.
  ///
  /// In en, this message translates to:
  /// **'Required for new topics (⁦0.01⁩–⁦100⁩).'**
  String get attendancePointsRequiredHint;

  /// No description provided for @attendanceGenerateSubmitAction.
  ///
  /// In en, this message translates to:
  /// **'Generate'**
  String get attendanceGenerateSubmitAction;

  /// No description provided for @attendanceGeneratingLabel.
  ///
  /// In en, this message translates to:
  /// **'Generating...'**
  String get attendanceGeneratingLabel;

  /// No description provided for @attendanceValidationTopicRequired.
  ///
  /// In en, this message translates to:
  /// **'Topic name is required.'**
  String get attendanceValidationTopicRequired;

  /// No description provided for @attendanceValidationTopicMaxLength.
  ///
  /// In en, this message translates to:
  /// **'Topic name must not exceed ⁦256⁩ characters.'**
  String get attendanceValidationTopicMaxLength;

  /// No description provided for @attendanceValidationDurationInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid duration between ⁦1⁩ and ⁦1440⁩ minutes.'**
  String get attendanceValidationDurationInvalid;

  /// No description provided for @attendanceValidationExpectedInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number of students (⁦1⁩ or more).'**
  String get attendanceValidationExpectedInvalid;

  /// No description provided for @attendanceValidationPointsRequired.
  ///
  /// In en, this message translates to:
  /// **'Points are required for a new topic.'**
  String get attendanceValidationPointsRequired;

  /// No description provided for @attendanceValidationPointsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter points between ⁦0.01⁩ and ⁦100⁩.'**
  String get attendanceValidationPointsInvalid;

  /// No description provided for @attendanceQrCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get attendanceQrCodeLabel;

  /// No description provided for @attendanceQrExpiresLabel.
  ///
  /// In en, this message translates to:
  /// **'Expires'**
  String get attendanceQrExpiresLabel;

  /// No description provided for @attendanceQrRemainingLabel.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get attendanceQrRemainingLabel;

  /// No description provided for @attendanceQrExpiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get attendanceQrExpiredLabel;

  /// No description provided for @attendanceQrCopyCodeAction.
  ///
  /// In en, this message translates to:
  /// **'Copy Code'**
  String get attendanceQrCopyCodeAction;

  /// No description provided for @attendanceQrCodeCopiedToast.
  ///
  /// In en, this message translates to:
  /// **'Attendance code copied.'**
  String get attendanceQrCodeCopiedToast;

  /// No description provided for @attendanceQrRegenerateAction.
  ///
  /// In en, this message translates to:
  /// **'Generate New Code'**
  String get attendanceQrRegenerateAction;

  /// No description provided for @attendanceAddStudentSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Student Manually'**
  String get attendanceAddStudentSheetTitle;

  /// No description provided for @attendanceStudentIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Student ID in Course'**
  String get attendanceStudentIdLabel;

  /// No description provided for @attendanceStudentIdHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. S2021001'**
  String get attendanceStudentIdHint;

  /// No description provided for @attendanceValidationStudentIdRequired.
  ///
  /// In en, this message translates to:
  /// **'Student ID in course is required.'**
  String get attendanceValidationStudentIdRequired;

  /// No description provided for @attendanceValidationStudentIdPattern.
  ///
  /// In en, this message translates to:
  /// **'Student ID must contain only letters, numbers, or hyphens.'**
  String get attendanceValidationStudentIdPattern;

  /// No description provided for @attendanceAddingStudentLabel.
  ///
  /// In en, this message translates to:
  /// **'Adding...'**
  String get attendanceAddingStudentLabel;

  /// No description provided for @attendanceCheckInSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Attendance Check-In'**
  String get attendanceCheckInSheetTitle;

  /// No description provided for @attendanceCheckInCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Attendance Code'**
  String get attendanceCheckInCodeLabel;

  /// No description provided for @attendanceCheckInCodeHint.
  ///
  /// In en, this message translates to:
  /// **'8-character code'**
  String get attendanceCheckInCodeHint;

  /// No description provided for @attendanceCheckInCodeHelper.
  ///
  /// In en, this message translates to:
  /// **'Enter the ⁦8⁩-character code shown by your instructor.'**
  String get attendanceCheckInCodeHelper;

  /// No description provided for @attendanceCheckInSubmitAction.
  ///
  /// In en, this message translates to:
  /// **'Submit Code'**
  String get attendanceCheckInSubmitAction;

  /// No description provided for @attendanceCheckInSubmittingLabel.
  ///
  /// In en, this message translates to:
  /// **'Recording...'**
  String get attendanceCheckInSubmittingLabel;

  /// No description provided for @attendanceValidationCodeRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter an attendance code.'**
  String get attendanceValidationCodeRequired;

  /// No description provided for @attendanceValidationCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Code must be ⁦8⁩ letters or numbers.'**
  String get attendanceValidationCodeInvalid;

  /// No description provided for @attendanceModeScanQr.
  ///
  /// In en, this message translates to:
  /// **'Scan QR'**
  String get attendanceModeScanQr;

  /// No description provided for @attendanceModeEnterCode.
  ///
  /// In en, this message translates to:
  /// **'Enter Code'**
  String get attendanceModeEnterCode;

  /// No description provided for @attendanceScannerAlignHint.
  ///
  /// In en, this message translates to:
  /// **'Point your camera at the instructor\'s QR code.'**
  String get attendanceScannerAlignHint;

  /// No description provided for @attendanceScannerFlashOnTooltip.
  ///
  /// In en, this message translates to:
  /// **'Flash on'**
  String get attendanceScannerFlashOnTooltip;

  /// No description provided for @attendanceScannerFlashOffTooltip.
  ///
  /// In en, this message translates to:
  /// **'Flash off'**
  String get attendanceScannerFlashOffTooltip;

  /// No description provided for @attendanceScannerPermissionDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera permission required'**
  String get attendanceScannerPermissionDeniedTitle;

  /// No description provided for @attendanceScannerPermissionDeniedBody.
  ///
  /// In en, this message translates to:
  /// **'Allow camera access in your device settings to scan attendance QR codes, or enter the ⁦8⁩-character code manually.'**
  String get attendanceScannerPermissionDeniedBody;

  /// No description provided for @attendanceScannerUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera unavailable'**
  String get attendanceScannerUnavailableTitle;

  /// No description provided for @attendanceScannerUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'Camera scanning is unavailable on this device right now. Enter the ⁦8⁩-character attendance code manually instead.'**
  String get attendanceScannerUnavailableBody;

  /// No description provided for @attendanceScannerEnterCodeManuallyAction.
  ///
  /// In en, this message translates to:
  /// **'Enter code manually'**
  String get attendanceScannerEnterCodeManuallyAction;

  /// No description provided for @attendanceScannerInvalidQrFormat.
  ///
  /// In en, this message translates to:
  /// **'That QR code is not a valid ⁦8⁩-character attendance code.'**
  String get attendanceScannerInvalidQrFormat;

  /// No description provided for @attendancePublishConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Publish Attendance Grades?'**
  String get attendancePublishConfirmTitle;

  /// No description provided for @attendancePublishConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Publish attendance grades for \"⁦{topicName}⁩\"? Students will see their grades in the gradebook and attendance history.'**
  String attendancePublishConfirmMessage(String topicName);

  /// No description provided for @attendanceDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Attendance Topic?'**
  String get attendanceDeleteConfirmTitle;

  /// No description provided for @attendanceDeleteConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete \"⁦{topicName}⁩\"? This permanently removes all check-in records and linked attendance grades.'**
  String attendanceDeleteConfirmMessage(String topicName);

  /// No description provided for @attendanceRemoveScanConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove Attendance Record?'**
  String get attendanceRemoveScanConfirmTitle;

  /// No description provided for @attendanceRemoveScanConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Remove attendance record for ⁦{studentName}⁩? Their linked grade for this topic will also be removed.'**
  String attendanceRemoveScanConfirmMessage(String studentName);

  /// No description provided for @attendanceStudentAddedToast.
  ///
  /// In en, this message translates to:
  /// **'Student added to attendance.'**
  String get attendanceStudentAddedToast;

  /// No description provided for @attendanceScanRemovedToast.
  ///
  /// In en, this message translates to:
  /// **'Attendance record removed.'**
  String get attendanceScanRemovedToast;

  /// No description provided for @attendanceTopicDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Attendance topic deleted.'**
  String get attendanceTopicDeletedToast;

  /// No description provided for @attendanceGradesPublishedToast.
  ///
  /// In en, this message translates to:
  /// **'Attendance grades published.'**
  String get attendanceGradesPublishedToast;

  /// No description provided for @attendanceCheckInSuccessToast.
  ///
  /// In en, this message translates to:
  /// **'Attendance recorded. It will appear in your history once published by your instructor.'**
  String get attendanceCheckInSuccessToast;

  /// No description provided for @attendanceErrorPointsRequired.
  ///
  /// In en, this message translates to:
  /// **'Points are required when creating a new attendance topic.'**
  String get attendanceErrorPointsRequired;

  /// No description provided for @attendanceErrorNoQrCode.
  ///
  /// In en, this message translates to:
  /// **'No QR code exists for this topic yet. Generate a QR code first.'**
  String get attendanceErrorNoQrCode;

  /// No description provided for @attendanceErrorAlreadyAttended.
  ///
  /// In en, this message translates to:
  /// **'This student is already recorded for this topic.'**
  String get attendanceErrorAlreadyAttended;

  /// No description provided for @attendanceErrorAlreadyScanned.
  ///
  /// In en, this message translates to:
  /// **'You have already recorded attendance for this topic.'**
  String get attendanceErrorAlreadyScanned;

  /// No description provided for @attendanceErrorInvalidQrCode.
  ///
  /// In en, this message translates to:
  /// **'This attendance code is invalid or does not exist.'**
  String get attendanceErrorInvalidQrCode;

  /// No description provided for @attendanceErrorQrExpired.
  ///
  /// In en, this message translates to:
  /// **'This attendance code has expired.'**
  String get attendanceErrorQrExpired;

  /// No description provided for @attendanceErrorQrCapacityReached.
  ///
  /// In en, this message translates to:
  /// **'This session has reached the maximum number of check-ins.'**
  String get attendanceErrorQrCapacityReached;

  /// No description provided for @attendanceErrorStudentNotFound.
  ///
  /// In en, this message translates to:
  /// **'No accepted student found with that ID in this course.'**
  String get attendanceErrorStudentNotFound;

  /// No description provided for @attendanceErrorTopicDeleted.
  ///
  /// In en, this message translates to:
  /// **'This attendance topic has already been deleted.'**
  String get attendanceErrorTopicDeleted;

  /// No description provided for @attendanceErrorScanNotRelated.
  ///
  /// In en, this message translates to:
  /// **'This record does not belong to the selected topic.'**
  String get attendanceErrorScanNotRelated;

  /// No description provided for @attendancePublishedBadge.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get attendancePublishedBadge;

  /// No description provided for @attendanceErrorAlreadyPublished.
  ///
  /// In en, this message translates to:
  /// **'Grades for this attendance topic have already been published.'**
  String get attendanceErrorAlreadyPublished;

  /// No description provided for @calendarTodayAction.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get calendarTodayAction;

  /// No description provided for @calendarTomorrowLabel.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get calendarTomorrowLabel;

  /// No description provided for @calendarYesterdayLabel.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get calendarYesterdayLabel;

  /// No description provided for @calendarPrevMonthTooltip.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get calendarPrevMonthTooltip;

  /// No description provided for @calendarNextMonthTooltip.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get calendarNextMonthTooltip;

  /// No description provided for @calendarToggleWeekStartTooltip.
  ///
  /// In en, this message translates to:
  /// **'Switch week start (Sat / Sun)'**
  String get calendarToggleWeekStartTooltip;

  /// No description provided for @calendarSelectMonthYearTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Month & Year'**
  String get calendarSelectMonthYearTitle;

  /// No description provided for @calendarEventsCount.
  ///
  /// In en, this message translates to:
  /// **'⁦{count}⁩ event(s)'**
  String calendarEventsCount(int count);

  /// No description provided for @calendarNoEventsDayTitle.
  ///
  /// In en, this message translates to:
  /// **'No events on this day'**
  String get calendarNoEventsDayTitle;

  /// No description provided for @calendarNoEventsDaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select another day on the calendar or check back later.'**
  String get calendarNoEventsDaySubtitle;

  /// No description provided for @calendarEmptyCourseTitle.
  ///
  /// In en, this message translates to:
  /// **'No course events yet'**
  String get calendarEmptyCourseTitle;

  /// No description provided for @calendarEmptyInstructorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Schedule lectures, labs, exams, or meetings for your students.'**
  String get calendarEmptyInstructorSubtitle;

  /// No description provided for @calendarEmptyStudentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Scheduled lectures, labs, exams, and quiz/assignment dates will appear here.'**
  String get calendarEmptyStudentSubtitle;

  /// No description provided for @calendarLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load calendar'**
  String get calendarLoadErrorTitle;

  /// No description provided for @calendarAddEventAction.
  ///
  /// In en, this message translates to:
  /// **'Add Event'**
  String get calendarAddEventAction;

  /// No description provided for @calendarCreateEventTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Calendar Event'**
  String get calendarCreateEventTitle;

  /// No description provided for @calendarEditEventTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Calendar Event'**
  String get calendarEditEventTitle;

  /// No description provided for @calendarSavingLabel.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get calendarSavingLabel;

  /// No description provided for @calendarEventTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get calendarEventTitleLabel;

  /// No description provided for @calendarEventTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Guest Lecture, Lab Session'**
  String get calendarEventTitleHint;

  /// No description provided for @calendarEventDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get calendarEventDescriptionLabel;

  /// No description provided for @calendarEventDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Brief details about this event'**
  String get calendarEventDescriptionHint;

  /// No description provided for @calendarEventTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Event Type'**
  String get calendarEventTypeLabel;

  /// No description provided for @calendarStartDateTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Start Date & Time'**
  String get calendarStartDateTimeLabel;

  /// No description provided for @calendarEndDateTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'End Date & Time'**
  String get calendarEndDateTimeLabel;

  /// No description provided for @calendarRecurringToggleLabel.
  ///
  /// In en, this message translates to:
  /// **'Repeat weekly'**
  String get calendarRecurringToggleLabel;

  /// No description provided for @calendarRecurringToggleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Creates weekly occurrences up to the end date.'**
  String get calendarRecurringToggleSubtitle;

  /// No description provided for @calendarRecurrenceEndLabel.
  ///
  /// In en, this message translates to:
  /// **'Repeat Until'**
  String get calendarRecurrenceEndLabel;

  /// No description provided for @calendarSelectDateHint.
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get calendarSelectDateHint;

  /// No description provided for @calendarRecurringUpdateScopeLabel.
  ///
  /// In en, this message translates to:
  /// **'Recurring Event Scope'**
  String get calendarRecurringUpdateScopeLabel;

  /// No description provided for @calendarEditSingleTitle.
  ///
  /// In en, this message translates to:
  /// **'This event only'**
  String get calendarEditSingleTitle;

  /// No description provided for @calendarEditSingleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Update title, type, and times for this occurrence only.'**
  String get calendarEditSingleSubtitle;

  /// No description provided for @calendarEditSeriesTitle.
  ///
  /// In en, this message translates to:
  /// **'This and future events'**
  String get calendarEditSeriesTitle;

  /// No description provided for @calendarEditSeriesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Update title, description, and type for upcoming occurrences in this series.'**
  String get calendarEditSeriesSubtitle;

  /// No description provided for @calendarEditSeriesTimePreservedNote.
  ///
  /// In en, this message translates to:
  /// **'Series updates preserve each occurrence\'s existing date and time.'**
  String get calendarEditSeriesTimePreservedNote;

  /// No description provided for @calendarDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Event?'**
  String get calendarDeleteConfirmTitle;

  /// No description provided for @calendarDeleteConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete \"⁦{eventTitle}⁩\"? This action cannot be undone.'**
  String calendarDeleteConfirmMessage(String eventTitle);

  /// No description provided for @calendarDeleteSingleTitle.
  ///
  /// In en, this message translates to:
  /// **'This event only'**
  String get calendarDeleteSingleTitle;

  /// No description provided for @calendarDeleteSingleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Remove only this occurrence from the calendar.'**
  String get calendarDeleteSingleSubtitle;

  /// No description provided for @calendarDeleteSeriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Entire recurring series'**
  String get calendarDeleteSeriesTitle;

  /// No description provided for @calendarDeleteSeriesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Remove all past and upcoming occurrences in this series.'**
  String get calendarDeleteSeriesSubtitle;

  /// No description provided for @calendarEventCreatedToast.
  ///
  /// In en, this message translates to:
  /// **'Calendar event added.'**
  String get calendarEventCreatedToast;

  /// No description provided for @calendarEventUpdatedToast.
  ///
  /// In en, this message translates to:
  /// **'Calendar event updated.'**
  String get calendarEventUpdatedToast;

  /// No description provided for @calendarEventDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Calendar event deleted.'**
  String get calendarEventDeletedToast;

  /// No description provided for @calendarTypeLecture.
  ///
  /// In en, this message translates to:
  /// **'Lecture'**
  String get calendarTypeLecture;

  /// No description provided for @calendarTypeLab.
  ///
  /// In en, this message translates to:
  /// **'Lab'**
  String get calendarTypeLab;

  /// No description provided for @calendarTypeExam.
  ///
  /// In en, this message translates to:
  /// **'Exam'**
  String get calendarTypeExam;

  /// No description provided for @calendarTypeMeeting.
  ///
  /// In en, this message translates to:
  /// **'Meeting'**
  String get calendarTypeMeeting;

  /// No description provided for @calendarTypeAssignment.
  ///
  /// In en, this message translates to:
  /// **'Assignment'**
  String get calendarTypeAssignment;

  /// No description provided for @calendarTypeQuiz.
  ///
  /// In en, this message translates to:
  /// **'Quiz'**
  String get calendarTypeQuiz;

  /// No description provided for @calendarTypeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get calendarTypeOther;

  /// No description provided for @calendarAutoSyncedBadge.
  ///
  /// In en, this message translates to:
  /// **'Auto-synced'**
  String get calendarAutoSyncedBadge;

  /// No description provided for @calendarRecurringBadge.
  ///
  /// In en, this message translates to:
  /// **'Recurring'**
  String get calendarRecurringBadge;

  /// No description provided for @calendarCreatedByLabel.
  ///
  /// In en, this message translates to:
  /// **'Added by ⁦{name}⁩'**
  String calendarCreatedByLabel(String name);

  /// No description provided for @calendarCreatedByYou.
  ///
  /// In en, this message translates to:
  /// **'Added by you'**
  String get calendarCreatedByYou;

  /// No description provided for @calendarValidationTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Title is required.'**
  String get calendarValidationTitleRequired;

  /// No description provided for @calendarValidationTitleMax.
  ///
  /// In en, this message translates to:
  /// **'Title must not exceed ⁦256⁩ characters.'**
  String get calendarValidationTitleMax;

  /// No description provided for @calendarValidationEndAfterStart.
  ///
  /// In en, this message translates to:
  /// **'End date and time must be after start date and time.'**
  String get calendarValidationEndAfterStart;

  /// No description provided for @calendarValidationRecurrenceRequired.
  ///
  /// In en, this message translates to:
  /// **'Recurrence end date is required for recurring events.'**
  String get calendarValidationRecurrenceRequired;

  /// No description provided for @calendarValidationRecurrenceAfterEnd.
  ///
  /// In en, this message translates to:
  /// **'Recurrence end date must be after the event end date and time.'**
  String get calendarValidationRecurrenceAfterEnd;

  /// No description provided for @calendarErrorCannotEditAutoEvent.
  ///
  /// In en, this message translates to:
  /// **'Auto-synced quiz and assignment events cannot be edited manually.'**
  String get calendarErrorCannotEditAutoEvent;

  /// No description provided for @calendarErrorCannotDeleteAutoEvent.
  ///
  /// In en, this message translates to:
  /// **'Auto-synced quiz and assignment events cannot be deleted manually.'**
  String get calendarErrorCannotDeleteAutoEvent;

  /// No description provided for @calendarErrorEventDeleted.
  ///
  /// In en, this message translates to:
  /// **'This calendar event has already been deleted.'**
  String get calendarErrorEventDeleted;

  /// No description provided for @calendarErrorEventNotFound.
  ///
  /// In en, this message translates to:
  /// **'Calendar event could not be found.'**
  String get calendarErrorEventNotFound;

  /// No description provided for @calendarFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get calendarFilterAll;

  /// No description provided for @calendarFilterPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get calendarFilterPersonal;

  /// No description provided for @calendarFilterCourses.
  ///
  /// In en, this message translates to:
  /// **'Courses'**
  String get calendarFilterCourses;

  /// No description provided for @calendarFilterAllCourses.
  ///
  /// In en, this message translates to:
  /// **'All courses'**
  String get calendarFilterAllCourses;

  /// No description provided for @calendarPersonalBadge.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get calendarPersonalBadge;

  /// No description provided for @calendarOpenCourseAction.
  ///
  /// In en, this message translates to:
  /// **'Open course calendar'**
  String get calendarOpenCourseAction;

  /// No description provided for @calendarEventColorLabel.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get calendarEventColorLabel;

  /// No description provided for @calendarEmptyGlobalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap Add Event to schedule a personal reminder or browse another day.'**
  String get calendarEmptyGlobalSubtitle;

  /// No description provided for @calendarAddPersonalTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add personal event'**
  String get calendarAddPersonalTooltip;

  /// No description provided for @calendarFilterLabel.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get calendarFilterLabel;

  /// No description provided for @calendarClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get calendarClearFilters;

  /// No description provided for @classworkAssignmentsSegment.
  ///
  /// In en, this message translates to:
  /// **'Assignments'**
  String get classworkAssignmentsSegment;

  /// No description provided for @classworkQuizzesSegment.
  ///
  /// In en, this message translates to:
  /// **'Quizzes'**
  String get classworkQuizzesSegment;

  /// No description provided for @classworkQuizzesComingSoonTitle.
  ///
  /// In en, this message translates to:
  /// **'Quizzes Coming Soon'**
  String get classworkQuizzesComingSoonTitle;

  /// No description provided for @classworkQuizzesComingSoonBody.
  ///
  /// In en, this message translates to:
  /// **'Timed quizzes and proctoring will appear here in the next update.'**
  String get classworkQuizzesComingSoonBody;

  /// No description provided for @classworkEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No assignments yet'**
  String get classworkEmptyTitle;

  /// No description provided for @classworkEmptyInstructorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create an assignment with due dates, points, and attachments for your students.'**
  String get classworkEmptyInstructorSubtitle;

  /// No description provided for @classworkEmptyStudentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Posted course assignments and deadlines will appear here.'**
  String get classworkEmptyStudentSubtitle;

  /// No description provided for @classworkLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load classwork'**
  String get classworkLoadErrorTitle;

  /// No description provided for @classworkNewAssignmentAction.
  ///
  /// In en, this message translates to:
  /// **'New Assignment'**
  String get classworkNewAssignmentAction;

  /// No description provided for @classworkEditAssignmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Assignment'**
  String get classworkEditAssignmentTitle;

  /// No description provided for @classworkAssignmentCreatedToast.
  ///
  /// In en, this message translates to:
  /// **'Assignment created.'**
  String get classworkAssignmentCreatedToast;

  /// No description provided for @classworkAssignmentUpdatedToast.
  ///
  /// In en, this message translates to:
  /// **'Assignment updated.'**
  String get classworkAssignmentUpdatedToast;

  /// No description provided for @classworkAssignmentDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Assignment deleted.'**
  String get classworkAssignmentDeletedToast;

  /// No description provided for @classworkSubmittedToast.
  ///
  /// In en, this message translates to:
  /// **'Assignment submitted.'**
  String get classworkSubmittedToast;

  /// No description provided for @classworkSubmissionDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Submission deleted. You can now submit again.'**
  String get classworkSubmissionDeletedToast;

  /// No description provided for @classworkDueLabel.
  ///
  /// In en, this message translates to:
  /// **'Due ⁦{date}⁩'**
  String classworkDueLabel(String date);

  /// No description provided for @classworkPastDueBadge.
  ///
  /// In en, this message translates to:
  /// **'Past due'**
  String get classworkPastDueBadge;

  /// No description provided for @classworkPointsBadge.
  ///
  /// In en, this message translates to:
  /// **'⁦{points}⁩ pts'**
  String classworkPointsBadge(String points);

  /// No description provided for @classworkLateAllowedBadge.
  ///
  /// In en, this message translates to:
  /// **'Late allowed'**
  String get classworkLateAllowedBadge;

  /// No description provided for @classworkPlagiarismBadge.
  ///
  /// In en, this message translates to:
  /// **'Plagiarism check'**
  String get classworkPlagiarismBadge;

  /// No description provided for @classworkSubmissionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No submissions} =1{⁦1⁩ submission} other{⁦{count}⁩ submissions}}'**
  String classworkSubmissionsCount(int count);

  /// No description provided for @classworkAttachmentsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{⁦1⁩ file} other{⁦{count}⁩ files}}'**
  String classworkAttachmentsCount(int count);

  /// No description provided for @classworkLoadingDetails.
  ///
  /// In en, this message translates to:
  /// **'Loading details...'**
  String get classworkLoadingDetails;

  /// No description provided for @classworkDeleteAssignmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Assignment?'**
  String get classworkDeleteAssignmentTitle;

  /// No description provided for @classworkDeleteAssignmentMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete ⁦{title}⁩? All linked submissions and grades for this assignment will be removed.'**
  String classworkDeleteAssignmentMessage(String title);

  /// No description provided for @classworkTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get classworkTitleLabel;

  /// No description provided for @classworkTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Homework 1: Graph Traversal'**
  String get classworkTitleHint;

  /// No description provided for @classworkTitleRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Assignment title is required.'**
  String get classworkTitleRequiredError;

  /// No description provided for @classworkTitleMaxLengthError.
  ///
  /// In en, this message translates to:
  /// **'Title must not exceed ⁦{max}⁩ characters.'**
  String classworkTitleMaxLengthError(int max);

  /// No description provided for @classworkInstructionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Instructions (Optional)'**
  String get classworkInstructionsLabel;

  /// No description provided for @classworkInstructionsHint.
  ///
  /// In en, this message translates to:
  /// **'Describe the requirements, deliverables, or rubric...'**
  String get classworkInstructionsHint;

  /// No description provided for @classworkInstructionsMaxLengthError.
  ///
  /// In en, this message translates to:
  /// **'Instructions must not exceed ⁦{max}⁩ characters.'**
  String classworkInstructionsMaxLengthError(int max);

  /// No description provided for @classworkDueDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Due Date'**
  String get classworkDueDateLabel;

  /// No description provided for @classworkDueTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Due Time'**
  String get classworkDueTimeLabel;

  /// No description provided for @classworkSelectDateHint.
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get classworkSelectDateHint;

  /// No description provided for @classworkDueDateFutureError.
  ///
  /// In en, this message translates to:
  /// **'Due date and time must be in the future.'**
  String get classworkDueDateFutureError;

  /// No description provided for @classworkPastDueEditHint.
  ///
  /// In en, this message translates to:
  /// **'This assignment is past due. Choose a future due date and time to save changes.'**
  String get classworkPastDueEditHint;

  /// No description provided for @classworkMaxPointsLabel.
  ///
  /// In en, this message translates to:
  /// **'Max Points'**
  String get classworkMaxPointsLabel;

  /// No description provided for @classworkMaxPointsHint.
  ///
  /// In en, this message translates to:
  /// **'100'**
  String get classworkMaxPointsHint;

  /// No description provided for @classworkAllowLateLabel.
  ///
  /// In en, this message translates to:
  /// **'Allow Late Submission'**
  String get classworkAllowLateLabel;

  /// No description provided for @classworkLatePenaltyDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Late Window (Days)'**
  String get classworkLatePenaltyDaysLabel;

  /// No description provided for @classworkLatePenaltyPercentLabel.
  ///
  /// In en, this message translates to:
  /// **'Penalty % / Day'**
  String get classworkLatePenaltyPercentLabel;

  /// No description provided for @classworkCheckPlagiarismLabel.
  ///
  /// In en, this message translates to:
  /// **'Enable Plagiarism Detection'**
  String get classworkCheckPlagiarismLabel;

  /// No description provided for @classworkPlagiarismThresholdLabel.
  ///
  /// In en, this message translates to:
  /// **'Risk Threshold (%)'**
  String get classworkPlagiarismThresholdLabel;

  /// No description provided for @classworkCreateAction.
  ///
  /// In en, this message translates to:
  /// **'Create Assignment'**
  String get classworkCreateAction;

  /// No description provided for @classworkCreatingAction.
  ///
  /// In en, this message translates to:
  /// **'Creating...'**
  String get classworkCreatingAction;

  /// No description provided for @classworkSubmittedBadge.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get classworkSubmittedBadge;

  /// No description provided for @classworkLateBadge.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get classworkLateBadge;

  /// No description provided for @classworkLateMinutesBadge.
  ///
  /// In en, this message translates to:
  /// **'Late (⁦{minutes}⁩m)'**
  String classworkLateMinutesBadge(int minutes);

  /// No description provided for @classworkMissingBadge.
  ///
  /// In en, this message translates to:
  /// **'Missing'**
  String get classworkMissingBadge;

  /// No description provided for @classworkPendingGradeBadge.
  ///
  /// In en, this message translates to:
  /// **'Pending review'**
  String get classworkPendingGradeBadge;

  /// No description provided for @classworkPublishedGrade.
  ///
  /// In en, this message translates to:
  /// **'Grade: ⁦{score}/{maxPoints}⁩'**
  String classworkPublishedGrade(String score, String maxPoints);

  /// No description provided for @classworkSubmitAction.
  ///
  /// In en, this message translates to:
  /// **'Submit Assignment'**
  String get classworkSubmitAction;

  /// No description provided for @classworkViewSubmissionAction.
  ///
  /// In en, this message translates to:
  /// **'View My Submission'**
  String get classworkViewSubmissionAction;

  /// No description provided for @classworkSubmissionsClosedHint.
  ///
  /// In en, this message translates to:
  /// **'Submissions closed — deadline passed'**
  String get classworkSubmissionsClosedHint;

  /// No description provided for @classworkSubmitSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Submit Assignment'**
  String get classworkSubmitSheetTitle;

  /// No description provided for @classworkSubmitFilesLabel.
  ///
  /// In en, this message translates to:
  /// **'Submission Files'**
  String get classworkSubmitFilesLabel;

  /// No description provided for @classworkSubmitFilesRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Attach at least one file to submit.'**
  String get classworkSubmitFilesRequiredError;

  /// No description provided for @classworkSubmitConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get classworkSubmitConfirmAction;

  /// No description provided for @classworkSubmittingAction.
  ///
  /// In en, this message translates to:
  /// **'Submitting...'**
  String get classworkSubmittingAction;

  /// No description provided for @classworkLateSubmitWarning.
  ///
  /// In en, this message translates to:
  /// **'Due date has passed. This submission will be marked as late.'**
  String get classworkLateSubmitWarning;

  /// No description provided for @classworkMySubmissionTitle.
  ///
  /// In en, this message translates to:
  /// **'My Submission'**
  String get classworkMySubmissionTitle;

  /// No description provided for @classworkSubmittedOnLabel.
  ///
  /// In en, this message translates to:
  /// **'Submitted on'**
  String get classworkSubmittedOnLabel;

  /// No description provided for @classworkGradedAtLabel.
  ///
  /// In en, this message translates to:
  /// **'Graded at'**
  String get classworkGradedAtLabel;

  /// No description provided for @classworkSubmittedFilesLabel.
  ///
  /// In en, this message translates to:
  /// **'Submitted Files'**
  String get classworkSubmittedFilesLabel;

  /// No description provided for @classworkDeleteSubmissionAction.
  ///
  /// In en, this message translates to:
  /// **'Delete & Resubmit'**
  String get classworkDeleteSubmissionAction;

  /// No description provided for @classworkDeletingSubmissionAction.
  ///
  /// In en, this message translates to:
  /// **'Deleting...'**
  String get classworkDeletingSubmissionAction;

  /// No description provided for @classworkDeleteSubmissionConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Submission?'**
  String get classworkDeleteSubmissionConfirmTitle;

  /// No description provided for @classworkDeleteSubmissionConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Your current submission will be removed so you can upload a new one before the deadline.'**
  String get classworkDeleteSubmissionConfirmMessage;

  /// No description provided for @classworkErrorAssignmentDeleted.
  ///
  /// In en, this message translates to:
  /// **'This assignment has been deleted.'**
  String get classworkErrorAssignmentDeleted;

  /// No description provided for @classworkErrorDuplicateSubmission.
  ///
  /// In en, this message translates to:
  /// **'You have already submitted this assignment. Delete your existing submission to resubmit.'**
  String get classworkErrorDuplicateSubmission;

  /// No description provided for @classworkErrorSubmissionClosed.
  ///
  /// In en, this message translates to:
  /// **'The due date has passed and late submissions are not allowed.'**
  String get classworkErrorSubmissionClosed;

  /// No description provided for @classworkErrorLatePeriodExpired.
  ///
  /// In en, this message translates to:
  /// **'The late submission window for this assignment has expired.'**
  String get classworkErrorLatePeriodExpired;

  /// No description provided for @classworkErrorSubmissionGraded.
  ///
  /// In en, this message translates to:
  /// **'Cannot delete a submission that has already been graded.'**
  String get classworkErrorSubmissionGraded;

  /// No description provided for @classworkErrorDeletionNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Submissions cannot be deleted after the deadline.'**
  String get classworkErrorDeletionNotAllowed;

  /// No description provided for @classworkPublishedBadge.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get classworkPublishedBadge;

  /// No description provided for @classworkLatePolicyCaption.
  ///
  /// In en, this message translates to:
  /// **'Late submission allowed'**
  String get classworkLatePolicyCaption;

  /// No description provided for @classworkLatePenaltyDetailCaption.
  ///
  /// In en, this message translates to:
  /// **'Late allowed (⁦{days}⁩d window · ⁦-{percent}%⁩/day)'**
  String classworkLatePenaltyDetailCaption(int days, String percent);

  /// No description provided for @classworkReviewSubmissionsAction.
  ///
  /// In en, this message translates to:
  /// **'Review submissions (⁦{count}⁩)'**
  String classworkReviewSubmissionsAction(int count);

  /// No description provided for @classworkViewSubmissionsMenuAction.
  ///
  /// In en, this message translates to:
  /// **'View submissions'**
  String get classworkViewSubmissionsMenuAction;

  /// No description provided for @classworkSubmissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Submissions'**
  String get classworkSubmissionsTitle;

  /// No description provided for @classworkSubmissionsSubmittedStat.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get classworkSubmissionsSubmittedStat;

  /// No description provided for @classworkSubmissionsGradedStat.
  ///
  /// In en, this message translates to:
  /// **'Graded'**
  String get classworkSubmissionsGradedStat;

  /// No description provided for @classworkSubmissionsPendingStat.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get classworkSubmissionsPendingStat;

  /// No description provided for @classworkSubmissionsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search student name or ID...'**
  String get classworkSubmissionsSearchHint;

  /// No description provided for @classworkSubmissionsFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get classworkSubmissionsFilterAll;

  /// No description provided for @classworkSubmissionsFilterGraded.
  ///
  /// In en, this message translates to:
  /// **'Graded'**
  String get classworkSubmissionsFilterGraded;

  /// No description provided for @classworkSubmissionsFilterPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get classworkSubmissionsFilterPending;

  /// No description provided for @classworkSubmissionsFilterFlagged.
  ///
  /// In en, this message translates to:
  /// **'Flagged'**
  String get classworkSubmissionsFilterFlagged;

  /// No description provided for @classworkSubmissionsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No submissions yet'**
  String get classworkSubmissionsEmptyTitle;

  /// No description provided for @classworkSubmissionsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Student submissions will appear here once submitted.'**
  String get classworkSubmissionsEmptyMessage;

  /// No description provided for @classworkSubmissionsNoMatchesTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching submissions'**
  String get classworkSubmissionsNoMatchesTitle;

  /// No description provided for @classworkSubmissionsNoMatchesMessage.
  ///
  /// In en, this message translates to:
  /// **'Try clearing your search or switching filters.'**
  String get classworkSubmissionsNoMatchesMessage;

  /// No description provided for @classworkSubmissionsLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load submissions'**
  String get classworkSubmissionsLoadErrorTitle;

  /// No description provided for @classworkPreDeadlineLockBanner.
  ///
  /// In en, this message translates to:
  /// **'Grading is open now; publishing grades unlocks after the deadline (⁦{date}⁩).'**
  String classworkPreDeadlineLockBanner(String date);

  /// No description provided for @classworkPublishGradesAction.
  ///
  /// In en, this message translates to:
  /// **'Publish Grades'**
  String get classworkPublishGradesAction;

  /// No description provided for @classworkPublishingGradesAction.
  ///
  /// In en, this message translates to:
  /// **'Publishing...'**
  String get classworkPublishingGradesAction;

  /// No description provided for @classworkPublishConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Publish Assignment Grades?'**
  String get classworkPublishConfirmTitle;

  /// No description provided for @classworkPublishConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Students will see their scores in Grades.\nGraded: ⁦{graded}⁩ · Pending: ⁦{pending}⁩'**
  String classworkPublishConfirmMessage(int graded, int pending);

  /// No description provided for @classworkGradesPublishedToast.
  ///
  /// In en, this message translates to:
  /// **'Grades published.'**
  String get classworkGradesPublishedToast;

  /// No description provided for @classworkGradesAlreadyPublishedToast.
  ///
  /// In en, this message translates to:
  /// **'Grades are already published.'**
  String get classworkGradesAlreadyPublishedToast;

  /// No description provided for @classworkGradeAssignedToast.
  ///
  /// In en, this message translates to:
  /// **'Grade saved.'**
  String get classworkGradeAssignedToast;

  /// No description provided for @classworkGradeAction.
  ///
  /// In en, this message translates to:
  /// **'Grade'**
  String get classworkGradeAction;

  /// No description provided for @classworkEditGradeAction.
  ///
  /// In en, this message translates to:
  /// **'Edit Grade'**
  String get classworkEditGradeAction;

  /// No description provided for @classworkSaveGradeAction.
  ///
  /// In en, this message translates to:
  /// **'Save Grade'**
  String get classworkSaveGradeAction;

  /// No description provided for @classworkSavingGradeAction.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get classworkSavingGradeAction;

  /// No description provided for @classworkScoreLabel.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get classworkScoreLabel;

  /// No description provided for @classworkScoreHint.
  ///
  /// In en, this message translates to:
  /// **'0 – ⁦{maxPoints}⁩'**
  String classworkScoreHint(String maxPoints);

  /// No description provided for @classworkScoreRangeError.
  ///
  /// In en, this message translates to:
  /// **'Enter a score between ⁦0⁩ and ⁦{maxPoints}⁩.'**
  String classworkScoreRangeError(String maxPoints);

  /// No description provided for @classworkScoreFormat.
  ///
  /// In en, this message translates to:
  /// **'⁦{score} / {maxPoints}⁩'**
  String classworkScoreFormat(String score, String maxPoints);

  /// No description provided for @classworkStudentIdLabel.
  ///
  /// In en, this message translates to:
  /// **'ID: ⁦{studentId}⁩'**
  String classworkStudentIdLabel(String studentId);

  /// No description provided for @classworkFlaggedBadge.
  ///
  /// In en, this message translates to:
  /// **'Flagged'**
  String get classworkFlaggedBadge;

  /// No description provided for @classworkSubmissionDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Submission Details'**
  String get classworkSubmissionDetailTitle;

  /// No description provided for @classworkNoAttachmentsLabel.
  ///
  /// In en, this message translates to:
  /// **'No files attached.'**
  String get classworkNoAttachmentsLabel;

  /// No description provided for @classworkPlagiarismReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Plagiarism Report'**
  String get classworkPlagiarismReportTitle;

  /// No description provided for @classworkPlagiarismReportAction.
  ///
  /// In en, this message translates to:
  /// **'Plagiarism'**
  String get classworkPlagiarismReportAction;

  /// No description provided for @classworkRiskScoreLabel.
  ///
  /// In en, this message translates to:
  /// **'Risk Score'**
  String get classworkRiskScoreLabel;

  /// No description provided for @classworkRiskScoreOutOf100.
  ///
  /// In en, this message translates to:
  /// **'⁦{score}⁩ / ⁦100⁩'**
  String classworkRiskScoreOutOf100(String score);

  /// No description provided for @classworkCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get classworkCategoryLabel;

  /// No description provided for @classworkConfidenceLabel.
  ///
  /// In en, this message translates to:
  /// **'Confidence'**
  String get classworkConfidenceLabel;

  /// No description provided for @classworkPercentValue.
  ///
  /// In en, this message translates to:
  /// **'⁦{percent}%⁩'**
  String classworkPercentValue(String percent);

  /// No description provided for @classworkInstructorOverrideLabel.
  ///
  /// In en, this message translates to:
  /// **'Flag as Cheated'**
  String get classworkInstructorOverrideLabel;

  /// No description provided for @classworkInstructorOverrideSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manually override automatic detection verdict'**
  String get classworkInstructorOverrideSubtitle;

  /// No description provided for @classworkFlaggedAsCheatedStatus.
  ///
  /// In en, this message translates to:
  /// **'Flagged as cheated'**
  String get classworkFlaggedAsCheatedStatus;

  /// No description provided for @classworkNotCheatedStatus.
  ///
  /// In en, this message translates to:
  /// **'Not flagged'**
  String get classworkNotCheatedStatus;

  /// No description provided for @classworkPlagiarismStatusUpdatedToast.
  ///
  /// In en, this message translates to:
  /// **'Plagiarism status updated.'**
  String get classworkPlagiarismStatusUpdatedToast;

  /// No description provided for @classworkReportNotReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Report Not Ready Yet'**
  String get classworkReportNotReadyTitle;

  /// No description provided for @classworkReportNotReadyMessage.
  ///
  /// In en, this message translates to:
  /// **'The plagiarism analysis report is still processing or unavailable. Please check back shortly.'**
  String get classworkReportNotReadyMessage;

  /// No description provided for @classworkOverallRiskLevelLabel.
  ///
  /// In en, this message translates to:
  /// **'Overall Risk'**
  String get classworkOverallRiskLevelLabel;

  /// No description provided for @classworkSubmissionTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Submission Type'**
  String get classworkSubmissionTypeLabel;

  /// No description provided for @classworkArchiveTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Archive (⁦{count}⁩ files)'**
  String classworkArchiveTypeLabel(int count);

  /// No description provided for @classworkSingleFileTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Single File'**
  String get classworkSingleFileTypeLabel;

  /// No description provided for @classworkFilesAnalyzedSummary.
  ///
  /// In en, this message translates to:
  /// **'⁦{total}⁩ analyzed · ⁦{flagged}⁩ flagged'**
  String classworkFilesAnalyzedSummary(int total, int flagged);

  /// No description provided for @classworkMatchesFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Matches (⁦{count}⁩)'**
  String classworkMatchesFoundTitle(int count);

  /// No description provided for @classworkNoMatchesDetected.
  ///
  /// In en, this message translates to:
  /// **'No suspicious matches detected.'**
  String get classworkNoMatchesDetected;

  /// No description provided for @classworkMatchedWithLabel.
  ///
  /// In en, this message translates to:
  /// **'Matched with'**
  String get classworkMatchedWithLabel;

  /// No description provided for @classworkDetectorBreakdownTitle.
  ///
  /// In en, this message translates to:
  /// **'Detector Breakdown'**
  String get classworkDetectorBreakdownTitle;

  /// No description provided for @classworkDetectorSyntax.
  ///
  /// In en, this message translates to:
  /// **'Code Syntax'**
  String get classworkDetectorSyntax;

  /// No description provided for @classworkDetectorFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Code Pattern'**
  String get classworkDetectorFingerprint;

  /// No description provided for @classworkDetectorSemantic.
  ///
  /// In en, this message translates to:
  /// **'Code Meaning'**
  String get classworkDetectorSemantic;

  /// No description provided for @classworkDetectorStructural.
  ///
  /// In en, this message translates to:
  /// **'Code Structure'**
  String get classworkDetectorStructural;

  /// No description provided for @classworkVerdictSuspicious.
  ///
  /// In en, this message translates to:
  /// **'Suspicious'**
  String get classworkVerdictSuspicious;

  /// No description provided for @classworkVerdictFlagged.
  ///
  /// In en, this message translates to:
  /// **'Flagged'**
  String get classworkVerdictFlagged;

  /// No description provided for @classworkVerdictClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get classworkVerdictClear;

  /// No description provided for @classworkRiskCritical.
  ///
  /// In en, this message translates to:
  /// **'Critical'**
  String get classworkRiskCritical;

  /// No description provided for @classworkRiskHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get classworkRiskHigh;

  /// No description provided for @classworkRiskMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get classworkRiskMedium;

  /// No description provided for @classworkRiskLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get classworkRiskLow;

  /// No description provided for @classworkRawJsonToggleLabel.
  ///
  /// In en, this message translates to:
  /// **'Raw Report JSON'**
  String get classworkRawJsonToggleLabel;

  /// No description provided for @classworkErrorDeadlineNotPassed.
  ///
  /// In en, this message translates to:
  /// **'Cannot grade or publish before the assignment deadline has passed.'**
  String get classworkErrorDeadlineNotPassed;

  /// No description provided for @classworkErrorScoreExceedsMax.
  ///
  /// In en, this message translates to:
  /// **'Score exceeds the maximum points allowed for this assignment.'**
  String get classworkErrorScoreExceedsMax;

  /// No description provided for @classworkErrorInstructorOnly.
  ///
  /// In en, this message translates to:
  /// **'Only course creators and instructors can view student submissions.'**
  String get classworkErrorInstructorOnly;

  /// No description provided for @classworkErrorGradeItemMissing.
  ///
  /// In en, this message translates to:
  /// **'Grading configuration is missing for this assignment.'**
  String get classworkErrorGradeItemMissing;

  /// No description provided for @classworkNewQuizAction.
  ///
  /// In en, this message translates to:
  /// **'New Quiz'**
  String get classworkNewQuizAction;

  /// No description provided for @classworkCreateQuizTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Quiz'**
  String get classworkCreateQuizTitle;

  /// No description provided for @classworkEditQuizTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Quiz'**
  String get classworkEditQuizTitle;

  /// No description provided for @classworkDeleteQuizTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Quiz'**
  String get classworkDeleteQuizTitle;

  /// No description provided for @classworkDeleteQuizMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{title}\"? This removes the quiz, all attempts, and its linked calendar event.'**
  String classworkDeleteQuizMessage(String title);

  /// No description provided for @classworkQuizCreatedToast.
  ///
  /// In en, this message translates to:
  /// **'Quiz created.'**
  String get classworkQuizCreatedToast;

  /// No description provided for @classworkQuizUpdatedToast.
  ///
  /// In en, this message translates to:
  /// **'Quiz updated.'**
  String get classworkQuizUpdatedToast;

  /// No description provided for @classworkQuizDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Quiz deleted.'**
  String get classworkQuizDeletedToast;

  /// No description provided for @classworkQuizzesLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load quizzes'**
  String get classworkQuizzesLoadErrorTitle;

  /// No description provided for @classworkQuizzesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No quizzes yet'**
  String get classworkQuizzesEmptyTitle;

  /// No description provided for @classworkQuizzesEmptyInstructorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create a quiz with multiple-choice or written questions for this course.'**
  String get classworkQuizzesEmptyInstructorSubtitle;

  /// No description provided for @classworkQuizzesEmptyStudentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your instructor has not posted any quizzes yet.'**
  String get classworkQuizzesEmptyStudentSubtitle;

  /// No description provided for @classworkQuizDurationMinutes.
  ///
  /// In en, this message translates to:
  /// **'⁦{minutes}⁩ min'**
  String classworkQuizDurationMinutes(int minutes);

  /// No description provided for @classworkQuizQuestionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{⁦1⁩ question} other{⁦{count}⁩ questions}}'**
  String classworkQuizQuestionsCount(int count);

  /// No description provided for @classworkQuizStatusUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get classworkQuizStatusUpcoming;

  /// No description provided for @classworkQuizStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get classworkQuizStatusActive;

  /// No description provided for @classworkQuizStatusEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get classworkQuizStatusEnded;

  /// No description provided for @classworkQuizStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get classworkQuizStatusCompleted;

  /// No description provided for @classworkQuizTypeMcqOnly.
  ///
  /// In en, this message translates to:
  /// **'Multiple choice'**
  String get classworkQuizTypeMcqOnly;

  /// No description provided for @classworkQuizTypeWrittenOnly.
  ///
  /// In en, this message translates to:
  /// **'Written'**
  String get classworkQuizTypeWrittenOnly;

  /// No description provided for @classworkQuizTypeBoth.
  ///
  /// In en, this message translates to:
  /// **'Mixed'**
  String get classworkQuizTypeBoth;

  /// No description provided for @classworkQuizPolicyRandomized.
  ///
  /// In en, this message translates to:
  /// **'Randomized order'**
  String get classworkQuizPolicyRandomized;

  /// No description provided for @classworkQuizPolicyShowAnswers.
  ///
  /// In en, this message translates to:
  /// **'Shows answers after end'**
  String get classworkQuizPolicyShowAnswers;

  /// No description provided for @classworkQuizPolicyAutoGradeWritten.
  ///
  /// In en, this message translates to:
  /// **'Auto-grade written'**
  String get classworkQuizPolicyAutoGradeWritten;

  /// No description provided for @classworkQuizPolicyCameraRecorded.
  ///
  /// In en, this message translates to:
  /// **'Anti-cheat camera (video only)'**
  String get classworkQuizPolicyCameraRecorded;

  /// No description provided for @classworkQuizTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Midterm Exam'**
  String get classworkQuizTitleHint;

  /// No description provided for @classworkQuizDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get classworkQuizDescriptionLabel;

  /// No description provided for @classworkQuizDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Optional instructions for students'**
  String get classworkQuizDescriptionHint;

  /// No description provided for @classworkQuizStartDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Start Date'**
  String get classworkQuizStartDateLabel;

  /// No description provided for @classworkQuizStartTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Start Time'**
  String get classworkQuizStartTimeLabel;

  /// No description provided for @classworkQuizStartPastError.
  ///
  /// In en, this message translates to:
  /// **'Start time must be in the future.'**
  String get classworkQuizStartPastError;

  /// No description provided for @classworkQuizDurationLabel.
  ///
  /// In en, this message translates to:
  /// **'Duration (minutes)'**
  String get classworkQuizDurationLabel;

  /// No description provided for @classworkQuizDurationHint.
  ///
  /// In en, this message translates to:
  /// **'30'**
  String get classworkQuizDurationHint;

  /// No description provided for @classworkQuizDurationRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Enter a duration greater than ⁦0⁩ minutes.'**
  String get classworkQuizDurationRequiredError;

  /// No description provided for @classworkQuizSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Quiz Settings'**
  String get classworkQuizSettingsTitle;

  /// No description provided for @classworkQuizRandomizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Randomize Question Order'**
  String get classworkQuizRandomizeLabel;

  /// No description provided for @classworkQuizShowAnswersLabel.
  ///
  /// In en, this message translates to:
  /// **'Show Correct Answers After Quiz Ends'**
  String get classworkQuizShowAnswersLabel;

  /// No description provided for @classworkQuizAutoGradeWrittenLabel.
  ///
  /// In en, this message translates to:
  /// **'Auto-Grade Written Questions'**
  String get classworkQuizAutoGradeWrittenLabel;

  /// No description provided for @classworkQuizCheatDetectionLabel.
  ///
  /// In en, this message translates to:
  /// **'Anti-Cheat Camera Recording (Video Only)'**
  String get classworkQuizCheatDetectionLabel;

  /// No description provided for @classworkQuizCheatDetectionHelper.
  ///
  /// In en, this message translates to:
  /// **'Records students\' front cameras (video only, no audio) during the quiz to detect cheating.'**
  String get classworkQuizCheatDetectionHelper;

  /// No description provided for @classworkQuizCheatConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable Anti-Cheat Camera Recording?'**
  String get classworkQuizCheatConfirmTitle;

  /// No description provided for @classworkQuizCheatConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'This records students\' front cameras (video only, no audio) to detect cheating and automatically ends the quiz if they leave the screen or app.\n\nOnly enable this for important exams, and be sure to notify students in advance.'**
  String get classworkQuizCheatConfirmMessage;

  /// No description provided for @classworkQuizCheatConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Enable Recording'**
  String get classworkQuizCheatConfirmAction;

  /// No description provided for @classworkQuizCheatDetectionEndedNote.
  ///
  /// In en, this message translates to:
  /// **'Cannot enable camera recording after the quiz end time has passed.'**
  String get classworkQuizCheatDetectionEndedNote;

  /// No description provided for @classworkQuizQuestionsSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Questions (⁦{count}⁩)'**
  String classworkQuizQuestionsSectionTitle(int count);

  /// No description provided for @classworkQuizTotalPointsSummary.
  ///
  /// In en, this message translates to:
  /// **'Total: ⁦{points} pts⁩'**
  String classworkQuizTotalPointsSummary(String points);

  /// No description provided for @classworkQuizAddQuestionAction.
  ///
  /// In en, this message translates to:
  /// **'Add Question'**
  String get classworkQuizAddQuestionAction;

  /// No description provided for @classworkQuizQuestionNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Question ⁦{number}⁩'**
  String classworkQuizQuestionNumberLabel(int number);

  /// No description provided for @classworkQuizQuestionTypeMcq.
  ///
  /// In en, this message translates to:
  /// **'MCQ'**
  String get classworkQuizQuestionTypeMcq;

  /// No description provided for @classworkQuizQuestionTypeWritten.
  ///
  /// In en, this message translates to:
  /// **'Written'**
  String get classworkQuizQuestionTypeWritten;

  /// No description provided for @classworkQuizQuestionTextLabel.
  ///
  /// In en, this message translates to:
  /// **'Question Text'**
  String get classworkQuizQuestionTextLabel;

  /// No description provided for @classworkQuizQuestionTextHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the question prompt...'**
  String get classworkQuizQuestionTextHint;

  /// No description provided for @classworkQuizQuestionTextRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Question text is required.'**
  String get classworkQuizQuestionTextRequiredError;

  /// No description provided for @classworkQuizQuestionPointsLabel.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get classworkQuizQuestionPointsLabel;

  /// No description provided for @classworkQuizQuestionPointsError.
  ///
  /// In en, this message translates to:
  /// **'Points must be greater than ⁦0⁩.'**
  String get classworkQuizQuestionPointsError;

  /// No description provided for @classworkQuizOptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Option ⁦{number}⁩'**
  String classworkQuizOptionLabel(int number);

  /// No description provided for @classworkQuizOptionRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Option text is required.'**
  String get classworkQuizOptionRequiredError;

  /// No description provided for @classworkQuizAddOptionAction.
  ///
  /// In en, this message translates to:
  /// **'Add Option'**
  String get classworkQuizAddOptionAction;

  /// No description provided for @classworkQuizExpectedAnswerLabel.
  ///
  /// In en, this message translates to:
  /// **'Expected Answer (Optional)'**
  String get classworkQuizExpectedAnswerLabel;

  /// No description provided for @classworkQuizExpectedAnswerHint.
  ///
  /// In en, this message translates to:
  /// **'Optional reference answer for grading'**
  String get classworkQuizExpectedAnswerHint;

  /// No description provided for @classworkQuizAttachImageAction.
  ///
  /// In en, this message translates to:
  /// **'Attach Image'**
  String get classworkQuizAttachImageAction;

  /// No description provided for @classworkQuizReplaceImageAction.
  ///
  /// In en, this message translates to:
  /// **'Replace Image'**
  String get classworkQuizReplaceImageAction;

  /// No description provided for @classworkQuizExistingImageLabel.
  ///
  /// In en, this message translates to:
  /// **'Current question image'**
  String get classworkQuizExistingImageLabel;

  /// No description provided for @classworkQuizAtLeastOneQuestionError.
  ///
  /// In en, this message translates to:
  /// **'Add at least one question.'**
  String get classworkQuizAtLeastOneQuestionError;

  /// No description provided for @classworkQuizMcqMinOptionsError.
  ///
  /// In en, this message translates to:
  /// **'Each multiple-choice question needs at least ⁦2⁩ options.'**
  String get classworkQuizMcqMinOptionsError;

  /// No description provided for @classworkQuizMcqCorrectOptionError.
  ///
  /// In en, this message translates to:
  /// **'Select the correct option for each multiple-choice question.'**
  String get classworkQuizMcqCorrectOptionError;

  /// No description provided for @classworkQuizErrorCheatDetectionChange.
  ///
  /// In en, this message translates to:
  /// **'Cannot enable camera recording after the quiz end time has passed.'**
  String get classworkQuizErrorCheatDetectionChange;

  /// No description provided for @classworkQuizErrorNotActive.
  ///
  /// In en, this message translates to:
  /// **'This quiz is not currently active.'**
  String get classworkQuizErrorNotActive;

  /// No description provided for @classworkQuizErrorDeleted.
  ///
  /// In en, this message translates to:
  /// **'This quiz has been deleted.'**
  String get classworkQuizErrorDeleted;

  /// No description provided for @classworkQuizErrorInstructorOnly.
  ///
  /// In en, this message translates to:
  /// **'Only course creators and instructors can manage quizzes.'**
  String get classworkQuizErrorInstructorOnly;

  /// No description provided for @classworkQuizStartAction.
  ///
  /// In en, this message translates to:
  /// **'Start Quiz'**
  String get classworkQuizStartAction;

  /// No description provided for @classworkQuizViewAnswersAction.
  ///
  /// In en, this message translates to:
  /// **'View Answers'**
  String get classworkQuizViewAnswersAction;

  /// No description provided for @classworkQuizAnswersNotEnabled.
  ///
  /// In en, this message translates to:
  /// **'Correct answers are not enabled for this quiz.'**
  String get classworkQuizAnswersNotEnabled;

  /// No description provided for @classworkQuizProctoringConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Anti-Cheat Camera Recording Required'**
  String get classworkQuizProctoringConsentTitle;

  /// No description provided for @classworkQuizProctoringConsentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Review these rules before the quiz opens:'**
  String get classworkQuizProctoringConsentSubtitle;

  /// No description provided for @classworkQuizConsentBulletVideoOnly.
  ///
  /// In en, this message translates to:
  /// **'Your front camera records video only (no audio or microphone) throughout the quiz.'**
  String get classworkQuizConsentBulletVideoOnly;

  /// No description provided for @classworkQuizConsentBulletUpload.
  ///
  /// In en, this message translates to:
  /// **'The video is uploaded on submit for automated anti-cheat checks; flagged clips may be reviewed by your instructor.'**
  String get classworkQuizConsentBulletUpload;

  /// No description provided for @classworkQuizConsentBulletLeaveScreen.
  ///
  /// In en, this message translates to:
  /// **'Leaving the app, switching screens, or locking your device terminates the quiz session immediately.'**
  String get classworkQuizConsentBulletLeaveScreen;

  /// No description provided for @classworkQuizConsentConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'I Understand — Allow Camera & Start'**
  String get classworkQuizConsentConfirmAction;

  /// No description provided for @classworkQuizProctoringPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing video-only camera monitor...'**
  String get classworkQuizProctoringPreparing;

  /// No description provided for @classworkQuizRecordingPillLabel.
  ///
  /// In en, this message translates to:
  /// **'REC · Video Only'**
  String get classworkQuizRecordingPillLabel;

  /// No description provided for @classworkQuizCameraPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Camera permission was denied. Enable camera access to take this proctored quiz.'**
  String get classworkQuizCameraPermissionDenied;

  /// No description provided for @classworkQuizCameraInitFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to initialize the camera for proctoring. Try again on a device with a working camera.'**
  String get classworkQuizCameraInitFailed;

  /// No description provided for @classworkQuizTimeRemainingLabel.
  ///
  /// In en, this message translates to:
  /// **'Time left ⁦{time}⁩'**
  String classworkQuizTimeRemainingLabel(String time);

  /// No description provided for @classworkQuizEndsAtLabel.
  ///
  /// In en, this message translates to:
  /// **'Ends ⁦{time}⁩'**
  String classworkQuizEndsAtLabel(String time);

  /// No description provided for @classworkQuizAnsweredProgress.
  ///
  /// In en, this message translates to:
  /// **'⁦{answered}⁩ / ⁦{total}⁩ answered'**
  String classworkQuizAnsweredProgress(int answered, int total);

  /// No description provided for @classworkQuizLeaveConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave Active Quiz?'**
  String get classworkQuizLeaveConfirmTitle;

  /// No description provided for @classworkQuizLeaveConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Your answers have not been submitted yet. Leaving now will discard your in-progress session.'**
  String get classworkQuizLeaveConfirmMessage;

  /// No description provided for @classworkQuizLeaveConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Leave Quiz'**
  String get classworkQuizLeaveConfirmAction;

  /// No description provided for @classworkQuizSubmitAction.
  ///
  /// In en, this message translates to:
  /// **'Submit Quiz'**
  String get classworkQuizSubmitAction;

  /// No description provided for @classworkQuizSubmittingStatus.
  ///
  /// In en, this message translates to:
  /// **'Submitting your quiz...'**
  String get classworkQuizSubmittingStatus;

  /// No description provided for @classworkQuizAutoSubmittingStatus.
  ///
  /// In en, this message translates to:
  /// **'Time is up! Submitting your answers...'**
  String get classworkQuizAutoSubmittingStatus;

  /// No description provided for @classworkQuizSubmittedTitle.
  ///
  /// In en, this message translates to:
  /// **'Quiz Submitted'**
  String get classworkQuizSubmittedTitle;

  /// No description provided for @classworkQuizSubmittedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your responses have been recorded cleanly.'**
  String get classworkQuizSubmittedMessage;

  /// No description provided for @classworkQuizAutoSubmittedMessage.
  ///
  /// In en, this message translates to:
  /// **'Time expired and your answered questions were submitted automatically.'**
  String get classworkQuizAutoSubmittedMessage;

  /// No description provided for @classworkQuizTimeExpiredEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Time Expired'**
  String get classworkQuizTimeExpiredEmptyTitle;

  /// No description provided for @classworkQuizTimeExpiredEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Time ran out with no answered questions, so nothing was submitted.'**
  String get classworkQuizTimeExpiredEmptyMessage;

  /// No description provided for @classworkQuizAnswerRequiredToast.
  ///
  /// In en, this message translates to:
  /// **'Answer at least one question before submitting.'**
  String get classworkQuizAnswerRequiredToast;

  /// No description provided for @classworkQuizTerminatedTitle.
  ///
  /// In en, this message translates to:
  /// **'Session Terminated'**
  String get classworkQuizTerminatedTitle;

  /// No description provided for @classworkQuizTerminatedMessage.
  ///
  /// In en, this message translates to:
  /// **'You left the quiz screen or backgrounded the app during a proctored session. No answers were submitted.'**
  String get classworkQuizTerminatedMessage;

  /// No description provided for @classworkQuizReturnToClasswork.
  ///
  /// In en, this message translates to:
  /// **'Back to Classwork'**
  String get classworkQuizReturnToClasswork;

  /// No description provided for @classworkQuizErrorEnded.
  ///
  /// In en, this message translates to:
  /// **'This quiz has already ended.'**
  String get classworkQuizErrorEnded;

  /// No description provided for @classworkQuizErrorNotLaunched.
  ///
  /// In en, this message translates to:
  /// **'This quiz has not started yet.'**
  String get classworkQuizErrorNotLaunched;

  /// No description provided for @classworkQuizErrorAlreadySubmitted.
  ///
  /// In en, this message translates to:
  /// **'You have already submitted this quiz.'**
  String get classworkQuizErrorAlreadySubmitted;

  /// No description provided for @classworkQuizErrorNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'This quiz is not available yet.'**
  String get classworkQuizErrorNotAvailable;

  /// No description provided for @classworkQuizAnswerReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Correct Answers'**
  String get classworkQuizAnswerReviewTitle;

  /// No description provided for @classworkQuizCorrectOptionBadge.
  ///
  /// In en, this message translates to:
  /// **'Correct answer'**
  String get classworkQuizCorrectOptionBadge;

  /// No description provided for @classworkQuizReferenceAnswerLabel.
  ///
  /// In en, this message translates to:
  /// **'Reference answer'**
  String get classworkQuizReferenceAnswerLabel;

  /// No description provided for @classworkQuizNoReferenceAnswer.
  ///
  /// In en, this message translates to:
  /// **'No reference answer provided.'**
  String get classworkQuizNoReferenceAnswer;

  /// No description provided for @classworkQuizTextAnswerHint.
  ///
  /// In en, this message translates to:
  /// **'Type your answer here...'**
  String get classworkQuizTextAnswerHint;

  /// No description provided for @classworkQuizSubmissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Quiz Submissions'**
  String get classworkQuizSubmissionsTitle;

  /// No description provided for @classworkQuizPublishConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Publish Quiz Grades?'**
  String get classworkQuizPublishConfirmTitle;

  /// No description provided for @classworkQuizProctoringAction.
  ///
  /// In en, this message translates to:
  /// **'Proctoring'**
  String get classworkQuizProctoringAction;

  /// No description provided for @classworkQuizCheatingReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Proctoring Report'**
  String get classworkQuizCheatingReportTitle;

  /// No description provided for @classworkQuizReportNotReadyMessage.
  ///
  /// In en, this message translates to:
  /// **'The AI proctoring analysis is still processing or unavailable for this submission.'**
  String get classworkQuizReportNotReadyMessage;

  /// No description provided for @classworkQuizTotalScoreLabel.
  ///
  /// In en, this message translates to:
  /// **'Total Score'**
  String get classworkQuizTotalScoreLabel;

  /// No description provided for @classworkQuizOverallScoreLabel.
  ///
  /// In en, this message translates to:
  /// **'Overall Score Override'**
  String get classworkQuizOverallScoreLabel;

  /// No description provided for @classworkQuizSaveAnswerScoreAction.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get classworkQuizSaveAnswerScoreAction;

  /// No description provided for @classworkQuizAnswerGradeSavedToast.
  ///
  /// In en, this message translates to:
  /// **'Answer score saved.'**
  String get classworkQuizAnswerGradeSavedToast;

  /// No description provided for @classworkQuizOverallGradeSavedToast.
  ///
  /// In en, this message translates to:
  /// **'Overall score saved.'**
  String get classworkQuizOverallGradeSavedToast;

  /// No description provided for @classworkQuizStudentAnswerLabel.
  ///
  /// In en, this message translates to:
  /// **'Student\'s Answer'**
  String get classworkQuizStudentAnswerLabel;

  /// No description provided for @classworkQuizChosenAnswerBadge.
  ///
  /// In en, this message translates to:
  /// **'Student\'s choice'**
  String get classworkQuizChosenAnswerBadge;

  /// No description provided for @classworkQuizNoAnswerProvided.
  ///
  /// In en, this message translates to:
  /// **'No answer provided.'**
  String get classworkQuizNoAnswerProvided;

  /// No description provided for @classworkQuizMcqSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Multiple Choice'**
  String get classworkQuizMcqSectionTitle;

  /// No description provided for @classworkQuizWrittenSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Written Questions'**
  String get classworkQuizWrittenSectionTitle;

  /// No description provided for @classworkQuizSuspiciousBehaviorTitle.
  ///
  /// In en, this message translates to:
  /// **'Suspicious Behavior'**
  String get classworkQuizSuspiciousBehaviorTitle;

  /// No description provided for @classworkQuizNoSuspiciousBehavior.
  ///
  /// In en, this message translates to:
  /// **'No suspicious behavior detected.'**
  String get classworkQuizNoSuspiciousBehavior;

  /// No description provided for @classworkQuizDetectedObjectsTitle.
  ///
  /// In en, this message translates to:
  /// **'Detected Objects'**
  String get classworkQuizDetectedObjectsTitle;

  /// No description provided for @classworkQuizNoDetectedObjects.
  ///
  /// In en, this message translates to:
  /// **'No prohibited objects detected.'**
  String get classworkQuizNoDetectedObjects;

  /// No description provided for @classworkQuizViolationCapturesTitle.
  ///
  /// In en, this message translates to:
  /// **'Violation Captures'**
  String get classworkQuizViolationCapturesTitle;

  /// No description provided for @classworkQuizNoViolationCaptures.
  ///
  /// In en, this message translates to:
  /// **'No violation screenshots captured.'**
  String get classworkQuizNoViolationCaptures;

  /// No description provided for @classworkQuizCaptureLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load capture'**
  String get classworkQuizCaptureLoadFailed;

  /// No description provided for @classworkQuizAnalysisSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Analysis Summary'**
  String get classworkQuizAnalysisSummaryTitle;

  /// No description provided for @classworkQuizViolationsTimelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Detected Events (⁦{count}⁩)'**
  String classworkQuizViolationsTimelineTitle(int count);

  /// No description provided for @classworkQuizFramesProcessedLabel.
  ///
  /// In en, this message translates to:
  /// **'Frames processed'**
  String get classworkQuizFramesProcessedLabel;

  /// No description provided for @classworkQuizTotalViolationsLabel.
  ///
  /// In en, this message translates to:
  /// **'Total violations'**
  String get classworkQuizTotalViolationsLabel;

  /// No description provided for @classworkQuizOccurrencesCount.
  ///
  /// In en, this message translates to:
  /// **'⁦{count}⁩×'**
  String classworkQuizOccurrencesCount(int count);

  /// No description provided for @classworkQuizErrorScoreExceedsPoints.
  ///
  /// In en, this message translates to:
  /// **'Score exceeds the maximum points for this question.'**
  String get classworkQuizErrorScoreExceedsPoints;

  /// No description provided for @classworkQuizErrorScoreExceedsTotal.
  ///
  /// In en, this message translates to:
  /// **'Score exceeds the total points for this quiz.'**
  String get classworkQuizErrorScoreExceedsTotal;

  /// No description provided for @classworkQuizErrorGradeItemMissing.
  ///
  /// In en, this message translates to:
  /// **'Grading configuration is missing for this quiz.'**
  String get classworkQuizErrorGradeItemMissing;

  /// No description provided for @classworkQuizErrorHasSubmissions.
  ///
  /// In en, this message translates to:
  /// **'Cannot change questions, total points, or proctoring settings after students have submitted.'**
  String get classworkQuizErrorHasSubmissions;

  /// No description provided for @classworkQuizErrorAlreadyPublished.
  ///
  /// In en, this message translates to:
  /// **'Cannot modify a quiz whose grades have already been published.'**
  String get classworkQuizErrorAlreadyPublished;

  /// No description provided for @classworkQuizPendingStatusBadge.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get classworkQuizPendingStatusBadge;

  /// No description provided for @classworkQuizGradedStatusBadge.
  ///
  /// In en, this message translates to:
  /// **'Graded'**
  String get classworkQuizGradedStatusBadge;

  /// No description provided for @gradesLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load grades'**
  String get gradesLoadErrorTitle;

  /// No description provided for @gradesEmptyStudentTitle.
  ///
  /// In en, this message translates to:
  /// **'No published grades yet'**
  String get gradesEmptyStudentTitle;

  /// No description provided for @gradesEmptyStudentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your grades will appear here once your instructor publishes assignments, quizzes, or attendance.'**
  String get gradesEmptyStudentSubtitle;

  /// No description provided for @gradesEmptyInstructorTitle.
  ///
  /// In en, this message translates to:
  /// **'No grade items yet'**
  String get gradesEmptyInstructorTitle;

  /// No description provided for @gradesEmptyInstructorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Published assignments, quizzes, and attendance appear here automatically, or you can import external grades from Excel.'**
  String get gradesEmptyInstructorSubtitle;

  /// No description provided for @gradesEmptyStudentsTitle.
  ///
  /// In en, this message translates to:
  /// **'No enrolled students yet'**
  String get gradesEmptyStudentsTitle;

  /// No description provided for @gradesEmptyStudentsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enrolled students will appear here once they join this course.'**
  String get gradesEmptyStudentsSubtitle;

  /// No description provided for @gradesNoSearchResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching students'**
  String get gradesNoSearchResultsTitle;

  /// No description provided for @gradesNoSearchResultsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try searching by student name or course ID.'**
  String get gradesNoSearchResultsSubtitle;

  /// No description provided for @gradesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search students by name or ID...'**
  String get gradesSearchHint;

  /// No description provided for @gradesViewByStudent.
  ///
  /// In en, this message translates to:
  /// **'By Student'**
  String get gradesViewByStudent;

  /// No description provided for @gradesViewByItem.
  ///
  /// In en, this message translates to:
  /// **'By Item'**
  String get gradesViewByItem;

  /// No description provided for @gradesTypeAssignment.
  ///
  /// In en, this message translates to:
  /// **'Assignment'**
  String get gradesTypeAssignment;

  /// No description provided for @gradesTypeQuiz.
  ///
  /// In en, this message translates to:
  /// **'Quiz'**
  String get gradesTypeQuiz;

  /// No description provided for @gradesTypeAttendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get gradesTypeAttendance;

  /// No description provided for @gradesTypeExternal.
  ///
  /// In en, this message translates to:
  /// **'External'**
  String get gradesTypeExternal;

  /// No description provided for @gradesOverallSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Overall Grade'**
  String get gradesOverallSummaryTitle;

  /// No description provided for @gradesGradedProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'⁦{graded}⁩ of ⁦{total}⁩ graded'**
  String gradesGradedProgressLabel(int graded, int total);

  /// No description provided for @gradesScoreRatio.
  ///
  /// In en, this message translates to:
  /// **'⁦{score}⁩ / ⁦{total}⁩'**
  String gradesScoreRatio(String score, String total);

  /// No description provided for @gradesPercentageValue.
  ///
  /// In en, this message translates to:
  /// **'⁦{percent}⁩%'**
  String gradesPercentageValue(String percent);

  /// No description provided for @gradesPointsSuffix.
  ///
  /// In en, this message translates to:
  /// **'⁦{points}⁩ pts'**
  String gradesPointsSuffix(String points);

  /// No description provided for @gradesNotGradedLabel.
  ///
  /// In en, this message translates to:
  /// **'Not graded'**
  String get gradesNotGradedLabel;

  /// No description provided for @gradesClassAverageLabel.
  ///
  /// In en, this message translates to:
  /// **'Avg ⁦{score}⁩ / ⁦{total}⁩'**
  String gradesClassAverageLabel(String score, String total);

  /// No description provided for @gradesExportExcelAction.
  ///
  /// In en, this message translates to:
  /// **'Export (.xlsx)'**
  String get gradesExportExcelAction;

  /// No description provided for @gradesExportSuccessToast.
  ///
  /// In en, this message translates to:
  /// **'Gradebook exported successfully.'**
  String get gradesExportSuccessToast;

  /// No description provided for @gradesExportEmptyError.
  ///
  /// In en, this message translates to:
  /// **'Unable to export gradebook file.'**
  String get gradesExportEmptyError;

  /// No description provided for @gradesImportExternalAction.
  ///
  /// In en, this message translates to:
  /// **'Import External Grades'**
  String get gradesImportExternalAction;

  /// No description provided for @gradesImportSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Import External Grades (.xlsx)'**
  String get gradesImportSheetTitle;

  /// No description provided for @gradesImportGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'Excel format requirements'**
  String get gradesImportGuideTitle;

  /// No description provided for @gradesImportGuideCol1.
  ///
  /// In en, this message translates to:
  /// **'Column 1: Student ID in Course (must match enrolled students).'**
  String get gradesImportGuideCol1;

  /// No description provided for @gradesImportGuideCol2.
  ///
  /// In en, this message translates to:
  /// **'Columns 2+: Grade columns (row 1 header = item name, cells = numeric scores).'**
  String get gradesImportGuideCol2;

  /// No description provided for @gradesImportGuideMax.
  ///
  /// In en, this message translates to:
  /// **'Total points are automatically set from the highest score in each column.'**
  String get gradesImportGuideMax;

  /// No description provided for @gradesImportPickFileAction.
  ///
  /// In en, this message translates to:
  /// **'Choose .xlsx File'**
  String get gradesImportPickFileAction;

  /// No description provided for @gradesImportChangeFileAction.
  ///
  /// In en, this message translates to:
  /// **'Change File'**
  String get gradesImportChangeFileAction;

  /// No description provided for @gradesImportSubmitAction.
  ///
  /// In en, this message translates to:
  /// **'Import Grades'**
  String get gradesImportSubmitAction;

  /// No description provided for @gradesImportSuccessToast.
  ///
  /// In en, this message translates to:
  /// **'External grades imported.'**
  String get gradesImportSuccessToast;

  /// No description provided for @gradesEditScoreSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Grade'**
  String get gradesEditScoreSheetTitle;

  /// No description provided for @gradesScoreFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Score (0 – ⁦{maxPoints}⁩)'**
  String gradesScoreFieldLabel(String maxPoints);

  /// No description provided for @gradesSaveScoreAction.
  ///
  /// In en, this message translates to:
  /// **'Save Grade'**
  String get gradesSaveScoreAction;

  /// No description provided for @gradesScoreSavedToast.
  ///
  /// In en, this message translates to:
  /// **'Grade updated.'**
  String get gradesScoreSavedToast;

  /// No description provided for @gradesEditTotalPointsAction.
  ///
  /// In en, this message translates to:
  /// **'Edit Total Points'**
  String get gradesEditTotalPointsAction;

  /// No description provided for @gradesTotalPointsFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Total Points'**
  String get gradesTotalPointsFieldLabel;

  /// No description provided for @gradesTotalPointsRescaleNote.
  ///
  /// In en, this message translates to:
  /// **'Existing student scores for this item will be scaled proportionally to match the new total points.'**
  String get gradesTotalPointsRescaleNote;

  /// No description provided for @gradesSaveTotalPointsAction.
  ///
  /// In en, this message translates to:
  /// **'Update Total Points'**
  String get gradesSaveTotalPointsAction;

  /// No description provided for @gradesTotalPointsUpdatedToast.
  ///
  /// In en, this message translates to:
  /// **'Total points updated.'**
  String get gradesTotalPointsUpdatedToast;

  /// No description provided for @gradesReorderAction.
  ///
  /// In en, this message translates to:
  /// **'Reorder Columns'**
  String get gradesReorderAction;

  /// No description provided for @gradesReorderSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reorder Grade Items'**
  String get gradesReorderSheetTitle;

  /// No description provided for @gradesReorderHint.
  ///
  /// In en, this message translates to:
  /// **'Drag items or use the arrows to arrange the order shown in the gradebook.'**
  String get gradesReorderHint;

  /// No description provided for @gradesSaveOrderAction.
  ///
  /// In en, this message translates to:
  /// **'Save Order'**
  String get gradesSaveOrderAction;

  /// No description provided for @gradesReorderedToast.
  ///
  /// In en, this message translates to:
  /// **'Grade items reordered.'**
  String get gradesReorderedToast;

  /// No description provided for @gradesErrorInstructorOnly.
  ///
  /// In en, this message translates to:
  /// **'Only course instructors can manage grades.'**
  String get gradesErrorInstructorOnly;

  /// No description provided for @gradesErrorItemNotFound.
  ///
  /// In en, this message translates to:
  /// **'This grade item is no longer available.'**
  String get gradesErrorItemNotFound;

  /// No description provided for @gradesErrorScoreExceedsTotal.
  ///
  /// In en, this message translates to:
  /// **'Score cannot exceed the item\'s total points.'**
  String get gradesErrorScoreExceedsTotal;

  /// No description provided for @gradesErrorStudentNotEnrolled.
  ///
  /// In en, this message translates to:
  /// **'This student is no longer enrolled in the course.'**
  String get gradesErrorStudentNotEnrolled;

  /// No description provided for @gradesErrorDuplicateOrder.
  ///
  /// In en, this message translates to:
  /// **'Duplicate grade items were found in the reorder list.'**
  String get gradesErrorDuplicateOrder;

  /// No description provided for @gradesErrorItemNotInCourse.
  ///
  /// In en, this message translates to:
  /// **'One or more grade items do not belong to this course.'**
  String get gradesErrorItemNotInCourse;

  /// No description provided for @gradesErrorInvalidExcel.
  ///
  /// In en, this message translates to:
  /// **'The Excel file must include a header row, at least one data row, and at least two columns.'**
  String get gradesErrorInvalidExcel;

  /// No description provided for @gradesErrorStudentNotFound.
  ///
  /// In en, this message translates to:
  /// **'A student ID in the Excel file was not found in this course.'**
  String get gradesErrorStudentNotFound;

  /// No description provided for @gradesErrorInvalidScore.
  ///
  /// In en, this message translates to:
  /// **'One or more score cells in the Excel file contain invalid numbers.'**
  String get gradesErrorInvalidScore;

  /// No description provided for @gradesErrorNegativeScore.
  ///
  /// In en, this message translates to:
  /// **'Scores in the Excel file cannot be negative.'**
  String get gradesErrorNegativeScore;

  /// No description provided for @notificationsMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get notificationsMarkAllRead;

  /// No description provided for @notificationsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get notificationsEmptyTitle;

  /// No description provided for @notificationsEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Updates about your courses, deadlines, and grades will appear here.'**
  String get notificationsEmptySubtitle;

  /// No description provided for @notificationsLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load notifications'**
  String get notificationsLoadErrorTitle;

  /// No description provided for @notificationsLoadMoreAction.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get notificationsLoadMoreAction;

  /// No description provided for @notificationsAllCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'You\'re all caught up'**
  String get notificationsAllCaughtUp;

  /// No description provided for @notificationsMarkedAllReadToast.
  ///
  /// In en, this message translates to:
  /// **'All notifications marked as read.'**
  String get notificationsMarkedAllReadToast;

  /// No description provided for @notificationsSystemBadge.
  ///
  /// In en, this message translates to:
  /// **'System Announcement'**
  String get notificationsSystemBadge;

  /// No description provided for @notificationsUnreadSemantics.
  ///
  /// In en, this message translates to:
  /// **'⁦{count}⁩ unread notifications'**
  String notificationsUnreadSemantics(int count);

  /// No description provided for @notificationsCourseTag.
  ///
  /// In en, this message translates to:
  /// **'⁦{courseName}⁩'**
  String notificationsCourseTag(String courseName);

  /// No description provided for @courseArchiveAction.
  ///
  /// In en, this message translates to:
  /// **'Archive Course'**
  String get courseArchiveAction;

  /// No description provided for @courseUnarchiveAction.
  ///
  /// In en, this message translates to:
  /// **'Unarchive Course'**
  String get courseUnarchiveAction;

  /// No description provided for @courseArchiveConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Archive Course?'**
  String get courseArchiveConfirmTitle;

  /// No description provided for @courseArchiveConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to archive \"⁦{courseName}⁩\"? It will move to Archived Courses in read-only mode and can be restored anytime.'**
  String courseArchiveConfirmMessage(String courseName);

  /// No description provided for @courseUnarchiveConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Unarchive Course?'**
  String get courseUnarchiveConfirmTitle;

  /// No description provided for @courseUnarchiveConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Restore \"⁦{courseName}⁩\" back to Active Courses?'**
  String courseUnarchiveConfirmMessage(String courseName);

  /// No description provided for @courseArchivedSuccessToast.
  ///
  /// In en, this message translates to:
  /// **'Course archived successfully.'**
  String get courseArchivedSuccessToast;

  /// No description provided for @courseUnarchivedSuccessToast.
  ///
  /// In en, this message translates to:
  /// **'Course restored to active courses.'**
  String get courseUnarchivedSuccessToast;

  /// No description provided for @courseArchiveCreatorOnlyError.
  ///
  /// In en, this message translates to:
  /// **'Only the course creator can archive or unarchive this course.'**
  String get courseArchiveCreatorOnlyError;

  /// No description provided for @courseAlreadyArchivedError.
  ///
  /// In en, this message translates to:
  /// **'This course is already archived.'**
  String get courseAlreadyArchivedError;

  /// No description provided for @courseAlreadyActiveError.
  ///
  /// In en, this message translates to:
  /// **'This course is already active.'**
  String get courseAlreadyActiveError;

  /// No description provided for @allowDownloadsLabel.
  ///
  /// In en, this message translates to:
  /// **'Allow File Downloads'**
  String get allowDownloadsLabel;

  /// No description provided for @allowDownloadsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Allow enrolled students to save course files directly to their device'**
  String get allowDownloadsSubtitle;

  /// No description provided for @courseDownloadsStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'File Downloads'**
  String get courseDownloadsStatusLabel;

  /// No description provided for @courseDownloadsAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get courseDownloadsAllowed;

  /// No description provided for @courseDownloadsRestricted.
  ///
  /// In en, this message translates to:
  /// **'Restricted'**
  String get courseDownloadsRestricted;

  /// No description provided for @restrictToSingleDeviceLabel.
  ///
  /// In en, this message translates to:
  /// **'Single-Device Lock'**
  String get restrictToSingleDeviceLabel;

  /// No description provided for @restrictToSingleDeviceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Bind each student to the first device they use to access this course'**
  String get restrictToSingleDeviceSubtitle;

  /// No description provided for @courseSingleDeviceLockLabel.
  ///
  /// In en, this message translates to:
  /// **'Single-Device Lock'**
  String get courseSingleDeviceLockLabel;

  /// No description provided for @courseSingleDeviceLockEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get courseSingleDeviceLockEnabled;

  /// No description provided for @courseSingleDeviceLockDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get courseSingleDeviceLockDisabled;

  /// No description provided for @peopleBoundDeviceLabel.
  ///
  /// In en, this message translates to:
  /// **'Bound device: ⁦{device}⁩'**
  String peopleBoundDeviceLabel(String device);

  /// No description provided for @peopleBoundDeviceUnknown.
  ///
  /// In en, this message translates to:
  /// **'Registered Device'**
  String get peopleBoundDeviceUnknown;

  /// No description provided for @peopleResetDeviceAction.
  ///
  /// In en, this message translates to:
  /// **'Reset Device'**
  String get peopleResetDeviceAction;

  /// No description provided for @peopleResetDeviceConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Bound Device?'**
  String get peopleResetDeviceConfirmTitle;

  /// No description provided for @peopleResetDeviceConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Clear the registered device for ⁦{name}⁩? Their next accessed device will be bound automatically.'**
  String peopleResetDeviceConfirmMessage(String name);

  /// No description provided for @peopleResetDeviceSuccessToast.
  ///
  /// In en, this message translates to:
  /// **'Student bound device reset successfully.'**
  String get peopleResetDeviceSuccessToast;

  /// No description provided for @peopleNotAStudentError.
  ///
  /// In en, this message translates to:
  /// **'Single-device binding only applies to students.'**
  String get peopleNotAStudentError;

  /// No description provided for @contentIsDownloadableLabel.
  ///
  /// In en, this message translates to:
  /// **'Allow Device Download'**
  String get contentIsDownloadableLabel;

  /// No description provided for @contentIsDownloadableSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Allow students to save a copy of this file to their device'**
  String get contentIsDownloadableSubtitle;

  /// No description provided for @contentIsScreenProtectedLabel.
  ///
  /// In en, this message translates to:
  /// **'Screen Protection'**
  String get contentIsScreenProtectedLabel;

  /// No description provided for @contentIsScreenProtectedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Require protected Greyboard app and block screen capture on mobile'**
  String get contentIsScreenProtectedSubtitle;

  /// No description provided for @contentEditRestrictionsAction.
  ///
  /// In en, this message translates to:
  /// **'Edit Restrictions'**
  String get contentEditRestrictionsAction;

  /// No description provided for @contentEditRestrictionsTitle.
  ///
  /// In en, this message translates to:
  /// **'File Restrictions'**
  String get contentEditRestrictionsTitle;

  /// No description provided for @contentRestrictionsUpdatedToast.
  ///
  /// In en, this message translates to:
  /// **'File restrictions updated successfully.'**
  String get contentRestrictionsUpdatedToast;

  /// No description provided for @contentSaveToDeviceAction.
  ///
  /// In en, this message translates to:
  /// **'Save to Device'**
  String get contentSaveToDeviceAction;

  /// No description provided for @contentSavedToDeviceToast.
  ///
  /// In en, this message translates to:
  /// **'File saved to device.'**
  String get contentSavedToDeviceToast;

  /// No description provided for @contentSaveToDeviceFailedError.
  ///
  /// In en, this message translates to:
  /// **'Unable to save file to device. Please try again.'**
  String get contentSaveToDeviceFailedError;

  /// No description provided for @contentScreenProtectedBadge.
  ///
  /// In en, this message translates to:
  /// **'Protected'**
  String get contentScreenProtectedBadge;

  /// No description provided for @contentDownloadDisabledBadge.
  ///
  /// In en, this message translates to:
  /// **'View Only'**
  String get contentDownloadDisabledBadge;

  /// No description provided for @deviceLockedError.
  ///
  /// In en, this message translates to:
  /// **'Access denied: this course is locked to another registered device. Open it from that device or ask your instructor to reset your bound device.'**
  String get deviceLockedError;

  /// No description provided for @deviceIdRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Device identification is required for this single-device course. Please update or restart Greyboard and try again.'**
  String get deviceIdRequiredError;

  /// No description provided for @downloadDisabledError.
  ///
  /// In en, this message translates to:
  /// **'Downloading this file has been disabled by the instructor. You can only view it inside Greyboard.'**
  String get downloadDisabledError;

  /// No description provided for @protectedClientRequiredError.
  ///
  /// In en, this message translates to:
  /// **'This content is protected against screen capture and can only be opened in the Greyboard Mobile or Desktop app.'**
  String get protectedClientRequiredError;

  /// No description provided for @courseTabLiveSessions.
  ///
  /// In en, this message translates to:
  /// **'Live Sessions'**
  String get courseTabLiveSessions;

  /// No description provided for @liveSessionStatusLive.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get liveSessionStatusLive;

  /// No description provided for @liveSessionStatusScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get liveSessionStatusScheduled;

  /// No description provided for @liveSessionStatusEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get liveSessionStatusEnded;

  /// No description provided for @liveSessionStrictProtectedBadge.
  ///
  /// In en, this message translates to:
  /// **'Strict Anti-Recording'**
  String get liveSessionStrictProtectedBadge;

  /// No description provided for @liveSessionWatermarkBadge.
  ///
  /// In en, this message translates to:
  /// **'Watermarked'**
  String get liveSessionWatermarkBadge;

  /// No description provided for @liveSessionModeratorBadge.
  ///
  /// In en, this message translates to:
  /// **'Instructor'**
  String get liveSessionModeratorBadge;

  /// No description provided for @liveSessionCaptureProtectedBadge.
  ///
  /// In en, this message translates to:
  /// **'Capture Protected'**
  String get liveSessionCaptureProtectedBadge;

  /// No description provided for @liveSessionJoinRoomAction.
  ///
  /// In en, this message translates to:
  /// **'Join Room'**
  String get liveSessionJoinRoomAction;

  /// No description provided for @liveSessionStartAndJoinAction.
  ///
  /// In en, this message translates to:
  /// **'Start & Join'**
  String get liveSessionStartAndJoinAction;

  /// No description provided for @liveSessionJoinAction.
  ///
  /// In en, this message translates to:
  /// **'Join Session'**
  String get liveSessionJoinAction;

  /// No description provided for @liveSessionStartAction.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get liveSessionStartAction;

  /// No description provided for @liveSessionEndAction.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get liveSessionEndAction;

  /// No description provided for @liveSessionAlertsCountAction.
  ///
  /// In en, this message translates to:
  /// **'Alerts (⁦{count}⁩)'**
  String liveSessionAlertsCountAction(int count);

  /// No description provided for @liveSessionStartedAtLabel.
  ///
  /// In en, this message translates to:
  /// **'Started ⁦{time}⁩'**
  String liveSessionStartedAtLabel(String time);

  /// No description provided for @liveSessionScheduledAtLabel.
  ///
  /// In en, this message translates to:
  /// **'Scheduled ⁦{time}⁩'**
  String liveSessionScheduledAtLabel(String time);

  /// No description provided for @liveSessionEndedAtLabel.
  ///
  /// In en, this message translates to:
  /// **'Ended ⁦{time}⁩'**
  String liveSessionEndedAtLabel(String time);

  /// No description provided for @liveSessionCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'New Live Session'**
  String get liveSessionCreateTitle;

  /// No description provided for @liveSessionCreatedToast.
  ///
  /// In en, this message translates to:
  /// **'Live session created successfully.'**
  String get liveSessionCreatedToast;

  /// No description provided for @liveSessionStartedToast.
  ///
  /// In en, this message translates to:
  /// **'Live session started.'**
  String get liveSessionStartedToast;

  /// No description provided for @liveSessionEndedToast.
  ///
  /// In en, this message translates to:
  /// **'Live session ended.'**
  String get liveSessionEndedToast;

  /// No description provided for @liveSessionDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Live session deleted.'**
  String get liveSessionDeletedToast;

  /// No description provided for @liveSessionTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Session Title'**
  String get liveSessionTitleLabel;

  /// No description provided for @liveSessionTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Week 5 Live Lecture'**
  String get liveSessionTitleHint;

  /// No description provided for @liveSessionTitleRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Session title is required.'**
  String get liveSessionTitleRequiredError;

  /// No description provided for @liveSessionTitleMaxLengthError.
  ///
  /// In en, this message translates to:
  /// **'Session title cannot exceed ⁦{max}⁩ characters.'**
  String liveSessionTitleMaxLengthError(int max);

  /// No description provided for @liveSessionDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description (Optional)'**
  String get liveSessionDescriptionLabel;

  /// No description provided for @liveSessionDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Topics covered in this session...'**
  String get liveSessionDescriptionHint;

  /// No description provided for @liveSessionStartImmediatelyLabel.
  ///
  /// In en, this message translates to:
  /// **'Start session immediately'**
  String get liveSessionStartImmediatelyLabel;

  /// No description provided for @liveSessionStartImmediatelySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Students can join right away once created.'**
  String get liveSessionStartImmediatelySubtitle;

  /// No description provided for @liveSessionScheduledDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get liveSessionScheduledDateLabel;

  /// No description provided for @liveSessionScheduledTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get liveSessionScheduledTimeLabel;

  /// No description provided for @liveSessionEnableWatermarkLabel.
  ///
  /// In en, this message translates to:
  /// **'Moving student watermark'**
  String get liveSessionEnableWatermarkLabel;

  /// No description provided for @liveSessionEnableWatermarkSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Overlays student name, ID, email, and live timestamp over the classroom.'**
  String get liveSessionEnableWatermarkSubtitle;

  /// No description provided for @liveSessionStrictProtectedLabel.
  ///
  /// In en, this message translates to:
  /// **'Strict anti-recording mode'**
  String get liveSessionStrictProtectedLabel;

  /// No description provided for @liveSessionStrictProtectedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Requires protected Greyboard Desktop or Mobile app and blocks screen capture.'**
  String get liveSessionStrictProtectedSubtitle;

  /// No description provided for @liveSessionCreateSubmitAction.
  ///
  /// In en, this message translates to:
  /// **'Create Live Session'**
  String get liveSessionCreateSubmitAction;

  /// No description provided for @liveSessionEndConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'End Live Session?'**
  String get liveSessionEndConfirmTitle;

  /// No description provided for @liveSessionEndConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'End \"⁦{title}⁩\" for all participants? Students will no longer be able to join.'**
  String liveSessionEndConfirmMessage(String title);

  /// No description provided for @liveSessionDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Live Session?'**
  String get liveSessionDeleteConfirmTitle;

  /// No description provided for @liveSessionDeleteConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete \"⁦{title}⁩\" permanently? Recorded violation alerts for this session will also be removed from view.'**
  String liveSessionDeleteConfirmMessage(String title);

  /// No description provided for @liveSessionViolationsSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Security Violations'**
  String get liveSessionViolationsSheetTitle;

  /// No description provided for @liveSessionViolationsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading security alerts...'**
  String get liveSessionViolationsLoading;

  /// No description provided for @liveSessionViolationsLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load violations'**
  String get liveSessionViolationsLoadErrorTitle;

  /// No description provided for @liveSessionViolationsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Security Violations'**
  String get liveSessionViolationsEmptyTitle;

  /// No description provided for @liveSessionViolationsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'No screen capture or client security violations have been detected in this session.'**
  String get liveSessionViolationsEmptyMessage;

  /// No description provided for @liveSessionViolationStudentId.
  ///
  /// In en, this message translates to:
  /// **'Student ID: ⁦{studentId}⁩'**
  String liveSessionViolationStudentId(String studentId);

  /// No description provided for @liveSessionViolationTypeScreenRecorder.
  ///
  /// In en, this message translates to:
  /// **'Screen Recorder Detected'**
  String get liveSessionViolationTypeScreenRecorder;

  /// No description provided for @liveSessionViolationTypeWatermarkTampered.
  ///
  /// In en, this message translates to:
  /// **'Watermark Tampered'**
  String get liveSessionViolationTypeWatermarkTampered;

  /// No description provided for @liveSessionViolationTypeVirtualCamera.
  ///
  /// In en, this message translates to:
  /// **'Virtual Camera Detected'**
  String get liveSessionViolationTypeVirtualCamera;

  /// No description provided for @liveSessionViolationTypeScreenCapture.
  ///
  /// In en, this message translates to:
  /// **'Screen Capture Attempt'**
  String get liveSessionViolationTypeScreenCapture;

  /// No description provided for @liveSessionViolationTypeDevTools.
  ///
  /// In en, this message translates to:
  /// **'Developer Tools Opened'**
  String get liveSessionViolationTypeDevTools;

  /// No description provided for @liveSessionViolationTypeUnauthorizedClient.
  ///
  /// In en, this message translates to:
  /// **'Unauthorized Client'**
  String get liveSessionViolationTypeUnauthorizedClient;

  /// No description provided for @liveSessionsLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load live sessions'**
  String get liveSessionsLoadErrorTitle;

  /// No description provided for @liveSessionsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Live Sessions Yet'**
  String get liveSessionsEmptyTitle;

  /// No description provided for @liveSessionsArchivedEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'No live sessions were recorded in this archived course.'**
  String get liveSessionsArchivedEmptyMessage;

  /// No description provided for @liveSessionsEmptyInstructorMessage.
  ///
  /// In en, this message translates to:
  /// **'Create a live classroom session with optional watermark and anti-capture protection.'**
  String get liveSessionsEmptyInstructorMessage;

  /// No description provided for @liveSessionsEmptyStudentMessage.
  ///
  /// In en, this message translates to:
  /// **'Your instructor has not started or scheduled any live sessions yet.'**
  String get liveSessionsEmptyStudentMessage;

  /// No description provided for @liveSessionsArchivedReadOnlyNotice.
  ///
  /// In en, this message translates to:
  /// **'This course is archived. Live sessions are read-only.'**
  String get liveSessionsArchivedReadOnlyNotice;

  /// No description provided for @liveSessionConnectingMessage.
  ///
  /// In en, this message translates to:
  /// **'Connecting to live classroom...'**
  String get liveSessionConnectingMessage;

  /// No description provided for @liveSessionPermissionsRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera & Microphone Required'**
  String get liveSessionPermissionsRequiredTitle;

  /// No description provided for @liveSessionPermissionsRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Allow camera and microphone access to join the live session.'**
  String get liveSessionPermissionsRequiredMessage;

  /// No description provided for @liveSessionCaptureViolationTitle.
  ///
  /// In en, this message translates to:
  /// **'Session Disconnected — Screen Capture Detected'**
  String get liveSessionCaptureViolationTitle;

  /// No description provided for @liveSessionCaptureViolationMessage.
  ///
  /// In en, this message translates to:
  /// **'Screen recording or display mirroring was detected while Strict Anti-Recording Mode is enabled. Your instructor has been notified.'**
  String get liveSessionCaptureViolationMessage;

  /// No description provided for @liveSessionRejoinAction.
  ///
  /// In en, this message translates to:
  /// **'Rejoin Session'**
  String get liveSessionRejoinAction;

  /// No description provided for @liveSessionReturnAction.
  ///
  /// In en, this message translates to:
  /// **'Return to Live Sessions'**
  String get liveSessionReturnAction;

  /// No description provided for @liveSessionJoinErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Cannot Join Live Session'**
  String get liveSessionJoinErrorTitle;

  /// No description provided for @liveSessionLeftTitle.
  ///
  /// In en, this message translates to:
  /// **'Session Closed'**
  String get liveSessionLeftTitle;

  /// No description provided for @liveSessionLeftMessage.
  ///
  /// In en, this message translates to:
  /// **'You have left the live classroom.'**
  String get liveSessionLeftMessage;

  /// No description provided for @liveSessionLeaveConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave Live Session?'**
  String get liveSessionLeaveConfirmTitle;

  /// No description provided for @liveSessionLeaveConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Disconnect from this live classroom and return to the course?'**
  String get liveSessionLeaveConfirmMessage;

  /// No description provided for @liveSessionLeaveConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Leave Session'**
  String get liveSessionLeaveConfirmAction;

  /// No description provided for @liveSessionToggleParticipantsStripTooltip.
  ///
  /// In en, this message translates to:
  /// **'Toggle participants strip'**
  String get liveSessionToggleParticipantsStripTooltip;

  /// No description provided for @liveSessionToggleTileViewTooltip.
  ///
  /// In en, this message translates to:
  /// **'Toggle tile view'**
  String get liveSessionToggleTileViewTooltip;

  /// No description provided for @liveSessionErrorInstructorOnly.
  ///
  /// In en, this message translates to:
  /// **'Only the course creator or instructors can manage live sessions.'**
  String get liveSessionErrorInstructorOnly;

  /// No description provided for @liveSessionErrorNotFound.
  ///
  /// In en, this message translates to:
  /// **'This live session could not be found.'**
  String get liveSessionErrorNotFound;

  /// No description provided for @liveSessionErrorEnded.
  ///
  /// In en, this message translates to:
  /// **'This live session has already ended.'**
  String get liveSessionErrorEnded;

  /// No description provided for @liveSessionErrorNotLive.
  ///
  /// In en, this message translates to:
  /// **'This live session has not started yet. Please wait for your instructor.'**
  String get liveSessionErrorNotLive;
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
