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
  String get appearanceAndLanguage => 'Appearance & Language';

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
      'Invalid username or password. Please try again.';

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

  @override
  String get navCourses => 'Courses';

  @override
  String get navArchived => 'Archived';

  @override
  String get navCalendar => 'Calendar';

  @override
  String get navProfile => 'Profile';

  @override
  String get navAdmin => 'Admin';

  @override
  String get logout => 'Logout';

  @override
  String get logoutConfirmTitle => 'Sign out?';

  @override
  String get logoutConfirmMessage =>
      'This will end your current session and clear local offline data on this device.';

  @override
  String get adminShellTitle => 'Greyboard Admin';

  @override
  String get adminShellSubtitle => 'System Management';

  @override
  String get adminPlaceholderTitle => 'Admin Workspace';

  @override
  String get adminPlaceholderSubtitle =>
      'Analytics, user sessions, course oversight, activity logs, and system announcements will be built in Stage 2 Feature 5.';

  @override
  String get coursesPlaceholderTitle => 'My Courses';

  @override
  String get coursesPlaceholderSubtitle =>
      'Enrolled courses, join/create flows, and course workspaces will appear here in Feature 2.';

  @override
  String get archivedPlaceholderTitle => 'Archived Courses';

  @override
  String get archivedPlaceholderSubtitle =>
      'Archived courses and completed terms will appear here in Feature 2.';

  @override
  String get calendarPlaceholderTitle => 'Personal Calendar';

  @override
  String get calendarPlaceholderSubtitle =>
      'Aggregated course deadlines and personal events will appear here in Feature 2.';

  @override
  String get profilePlaceholderSubtitle =>
      'Full profile editing, avatar upload, and email/password management will appear here in Feature 2.';

  @override
  String get openSettingsAction => 'Open Settings';

  @override
  String get accountSectionTitle => 'Account';

  @override
  String get signedInAsLabel => 'Signed in as';

  @override
  String get roleLabel => 'Role';

  @override
  String get signInTitle => 'Sign in to your account';

  @override
  String get signInSubtitle => 'Welcome back to Greyboard LMS';

  @override
  String get usernameLabel => 'Username';

  @override
  String get usernameHint => 'Enter your username';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordHint => 'Enter your password';

  @override
  String get rememberMeLabel => 'Remember me';

  @override
  String get forgotPasswordLink => 'Forgot password?';

  @override
  String get signingIn => 'Signing in...';

  @override
  String get orContinueWith => 'Or continue with';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get continueWithMicrosoft => 'Continue with Microsoft';

  @override
  String get noAccountPrompt => 'Don\'t have an account?';

  @override
  String get signUpAction => 'Sign Up';

  @override
  String get haveCodeAction => 'Have a confirmation or reset code?';

  @override
  String get createAccountTitle => 'Create your account';

  @override
  String get createAccountSubtitle => 'Join Greyboard and start learning';

  @override
  String get firstNameLabel => 'First Name';

  @override
  String get lastNameLabel => 'Last Name';

  @override
  String get emailLabel => 'Email Address';

  @override
  String get confirmPasswordLabel => 'Confirm Password';

  @override
  String get titleOptionalLabel => 'Title (Optional)';

  @override
  String get titleHint => 'e.g., Student, TA, Dr.';

  @override
  String get phoneOptionalLabel => 'Phone Number (Optional)';

  @override
  String get phoneCodeLabel => 'Code';

  @override
  String get phoneNumberHint => '1012345678';

  @override
  String get dateOfBirthLabel => 'Date of Birth';

  @override
  String get selectDateHint => 'Select date (YYYY-MM-DD)';

  @override
  String get countryLabel => 'Country of Residence';

  @override
  String get selectCountryHint => 'Select a country';

  @override
  String get createAccountAction => 'Create Account';

  @override
  String get creatingAccount => 'Creating account...';

  @override
  String get alreadyHaveAccountPrompt => 'Already have an account?';

  @override
  String get checkYourEmailTitle => 'Check your email';

  @override
  String registrationSuccessBody(String email) {
    return 'We sent a confirmation link to ⁦$email⁩. Open the link or paste the code below to activate your account.';
  }

  @override
  String get enterConfirmationCodeAction => 'Enter Confirmation Code';

  @override
  String get backToLoginAction => 'Back to Login';

  @override
  String get passwordRequirementsTitle => 'Password requirements';

  @override
  String get passwordRuleMinLength => 'At least 8 characters';

  @override
  String get passwordRuleUppercase => 'One uppercase letter (A-Z)';

  @override
  String get passwordRuleLowercase => 'One lowercase letter (a-z)';

  @override
  String get passwordRuleDigit => 'One number (0-9)';

  @override
  String get passwordRuleSpecial => 'One special character';

  @override
  String get confirmEmailTitle => 'Confirm Email';

  @override
  String get confirmEmailChangeTitle => 'Confirm Email Change';

  @override
  String get verifyingEmail => 'Verifying your email...';

  @override
  String get emailConfirmedTitle => 'Email Confirmed';

  @override
  String get emailChangeConfirmedTitle => 'Email Address Updated';

  @override
  String get confirmationFailedTitle => 'Confirmation Failed';

  @override
  String redirectingToLoginIn(int seconds) {
    return 'Redirecting to login in ${seconds}s...';
  }

  @override
  String get pasteCodeInstruction =>
      'Paste the confirmation code from your email link below.';

  @override
  String get verificationCodeLabel => 'Verification Code';

  @override
  String get verificationCodeHint => 'Paste code from email link';

  @override
  String get pasteFromClipboardTooltip => 'Paste from clipboard';

  @override
  String get verifyCodeAction => 'Verify Code';

  @override
  String get forgotPasswordTitle => 'Reset your password';

  @override
  String get forgotPasswordSubtitle =>
      'Enter your email address and we\'ll send you a link to reset your password.';

  @override
  String get sendResetLinkAction => 'Send Reset Link';

  @override
  String get sendingResetLink => 'Sending...';

  @override
  String resetEmailSentBody(String email) {
    return 'We sent a password reset link to ⁦$email⁩.';
  }

  @override
  String get didntReceiveEmailPrompt =>
      'Didn\'t receive the email? Check your spam folder or try again.';

  @override
  String get tryAnotherEmailAction => 'Try another email';

  @override
  String get haveResetCodeAction => 'I have a reset code';

  @override
  String get resetPasswordTitle => 'Set new password';

  @override
  String get resetPasswordSubtitle =>
      'Choose a strong password for your account.';

  @override
  String get newPasswordLabel => 'New Password';

  @override
  String get confirmNewPasswordLabel => 'Confirm New Password';

  @override
  String get resetPasswordAction => 'Reset Password';

  @override
  String get resettingPassword => 'Resetting...';

  @override
  String get passwordResetSuccessTitle => 'Password changed successfully';

  @override
  String get completeProfileTitle => 'Complete Your Profile';

  @override
  String get completeProfileSubtitle =>
      'A few more details to finish setting up your account';

  @override
  String get completeProfileAction => 'Complete Profile';

  @override
  String get completingProfile => 'Completing...';

  @override
  String get checkingProfile => 'Checking your profile...';

  @override
  String get useAnotherAccountAction => 'Sign out & use another account';

  @override
  String get validationFirstNameRequired => 'First name is required.';

  @override
  String get validationLastNameRequired => 'Last name is required.';

  @override
  String get validationNameMax => 'Must not exceed 100 characters.';

  @override
  String get validationUsernameRequired => 'Username is required.';

  @override
  String get validationUsernameRules =>
      '3–50 characters: letters, numbers, and underscores only.';

  @override
  String get validationEmailRequired => 'Email address is required.';

  @override
  String get validationEmailInvalid => 'Please enter a valid email address.';

  @override
  String get validationPasswordRequired => 'Password is required.';

  @override
  String get validationPasswordPolicy =>
      'Password must satisfy all 5 requirements below.';

  @override
  String get validationConfirmPasswordRequired =>
      'Please confirm your password.';

  @override
  String get validationPasswordsMismatch => 'Passwords do not match.';

  @override
  String get validationPhoneInvalid => 'Enter 6–14 digits without spaces.';

  @override
  String get validationDobRequired => 'Date of birth is required.';

  @override
  String get validationDobTooYoung => 'You must be at least 13 years old.';

  @override
  String get validationDobInvalidRange =>
      'Please select a valid date of birth.';

  @override
  String get validationCountryRequired => 'Country of residence is required.';

  @override
  String get validationCodeRequired => 'Verification code is required.';

  @override
  String get firstNameHint => 'e.g. Omar';

  @override
  String get lastNameHint => 'e.g. Hassan';

  @override
  String get emailHint => 'you@example.com';

  @override
  String get confirmPasswordHint => 'Re-enter your password';

  @override
  String get newPasswordHint => 'Create a strong password';

  @override
  String get confirmNewPasswordHint => 'Re-enter new password';

  @override
  String get passwordStrengthWeak => 'Weak';

  @override
  String get passwordStrengthFair => 'Fair';

  @override
  String get passwordStrengthGood => 'Good';

  @override
  String get passwordStrengthStrong => 'Strong';

  @override
  String get passwordChipMinLength => '8+ chars';

  @override
  String get passwordChipUppercase => 'A-Z';

  @override
  String get passwordChipLowercase => 'a-z';

  @override
  String get passwordChipDigit => '0-9';

  @override
  String get passwordChipSpecial => 'Symbol';

  @override
  String get emailNotConfirmedToast =>
      'Your email isn\'t confirmed yet. Enter your confirmation code to activate your account.';

  @override
  String get confirmYourAccountAction => 'Confirm your email';

  @override
  String get unverifiedAccountPrompt => 'Account not activated yet?';

  @override
  String get ssoGoogleShort => 'Google';

  @override
  String get ssoMicrosoftShort => 'Microsoft';

  @override
  String signupStepIndicator(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get signupStep1Title => 'Account credentials';

  @override
  String get signupStep2Title => 'Personal details';

  @override
  String get continueAction => 'Continue';

  @override
  String get backStepAction => 'Previous step';

  @override
  String get profileTitle => 'Profile';

  @override
  String get personalInfoSectionTitle => 'Personal Information';

  @override
  String get editProfileAction => 'Edit';

  @override
  String get editProfileTitle => 'Edit Profile';

  @override
  String get saveChangesAction => 'Save Changes';

  @override
  String get savingChanges => 'Saving...';

  @override
  String get profileUpdatedToast => 'Profile updated successfully.';

  @override
  String get avatarUploadSuccessToast => 'Profile photo updated.';

  @override
  String get avatarDeleteSuccessToast => 'Profile photo removed.';

  @override
  String get avatarSheetTitle => 'Profile Photo';

  @override
  String get chooseFromGalleryAction => 'Choose from Gallery';

  @override
  String get takePhotoAction => 'Take a Photo';

  @override
  String get removePhotoAction => 'Remove Photo';

  @override
  String get removePhotoConfirmTitle => 'Remove profile photo?';

  @override
  String get removePhotoConfirmMessage =>
      'Your profile will revert to your initials avatar.';

  @override
  String get changeAvatarTooltip => 'Change profile photo';

  @override
  String get accountSecurityTitle => 'Account Security';

  @override
  String get changeEmailTitle => 'Change Email';

  @override
  String get changeEmailSubtitle =>
      'Update the email address linked to your account';

  @override
  String get changeEmailDescription =>
      'Enter your new email address. We\'ll send a verification link and code to confirm it.';

  @override
  String get newEmailLabel => 'New Email Address';

  @override
  String get sendVerificationEmailAction => 'Send Verification Email';

  @override
  String get sendingVerificationEmail => 'Sending...';

  @override
  String get verificationEmailSentTitle => 'Verification email sent';

  @override
  String verificationEmailSentBody(String email) {
    return 'Check ⁦$email⁩ for your confirmation link, or paste the verification code now.';
  }

  @override
  String get enterEmailChangeCodeAction => 'Enter Confirmation Code';

  @override
  String get changePasswordTitle => 'Change Password';

  @override
  String get changePasswordSubtitle =>
      'Update your password to keep your account secure';

  @override
  String get changePasswordDescription =>
      'Enter your current password and choose a strong new password.';

  @override
  String get currentPasswordLabel => 'Current Password';

  @override
  String get currentPasswordHint => 'Enter current password';

  @override
  String get updatePasswordAction => 'Update Password';

  @override
  String get updatingPassword => 'Updating...';

  @override
  String get passwordChangedToast => 'Your password has been changed.';

  @override
  String get doneAction => 'Done';

  @override
  String get validationCurrentPasswordRequired =>
      'Current password is required.';

  @override
  String get validationNewPasswordSameAsCurrent =>
      'New password must differ from current password.';

  @override
  String get notSetLabel => 'Not set';

  @override
  String get phoneLabel => 'Phone Number';

  @override
  String get titleLabel => 'Title';

  @override
  String get profileLoadErrorTitle => 'Couldn\'t load profile';

  @override
  String get mediaErrorTooLarge =>
      'Image exceeds the 5 MB limit. Please choose a smaller photo.';

  @override
  String get mediaErrorInvalidFormat =>
      'Unsupported or invalid image file. Please select a JPG, PNG, or WebP photo.';

  @override
  String get mediaErrorUnreadable =>
      'Unable to read the selected photo. Please try another image.';

  @override
  String get coursesTitle => 'Courses';

  @override
  String get coursesSearchHint => 'Search enrolled courses...';

  @override
  String get archivedCoursesTitle => 'Archived Courses';

  @override
  String get archivedCoursesSearchHint => 'Search archived courses...';

  @override
  String get coursesAddTooltip => 'Create or join a course';

  @override
  String get courseActionsSheetTitle => 'Course Actions';

  @override
  String get createCourseAction => 'Create Course';

  @override
  String get createCourseSubtitle =>
      'Set up a new course and share a join code';

  @override
  String get joinCourseAction => 'Join Course';

  @override
  String get joinCourseSubtitle => 'Enter a join code or browse public courses';

  @override
  String get coursesEmptyTitle => 'No courses yet';

  @override
  String get coursesEmptyMessage =>
      'Create a new course or join one using a code or the public catalog.';

  @override
  String get coursesSearchEmptyTitle => 'No matching courses';

  @override
  String get coursesSearchEmptyMessage =>
      'Try a different course name, code, or instructor.';

  @override
  String get archivedEmptyTitle => 'No archived courses';

  @override
  String get archivedEmptyMessage =>
      'Your completed or archived courses will appear here.';

  @override
  String get coursesLoadErrorTitle => 'Couldn\'t load courses';

  @override
  String get courseRoleCreator => 'Creator';

  @override
  String get courseRoleInstructor => 'Instructor';

  @override
  String get courseRoleStudent => 'Student';

  @override
  String get courseStatusArchived => 'Archived';

  @override
  String courseStudentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '⁦$count⁩ students',
      one: '⁦1⁩ student',
      zero: 'No students',
    );
    return '$_temp0';
  }

  @override
  String courseInstructorLabel(String name) {
    return 'Instructor: $name';
  }

  @override
  String courseStepIndicator(int current, int total) {
    return 'Step ⁦$current⁩ of ⁦$total⁩';
  }

  @override
  String get createCourseStep1Title => 'Basics & Cover';

  @override
  String get createCourseStep2Title => 'Enrollment & Policies';

  @override
  String get courseNameLabel => 'Course Name';

  @override
  String get courseNameHint => 'e.g., Introduction to Computer Science';

  @override
  String get courseCodeLabel => 'Course Code (Optional)';

  @override
  String get courseCodeHint => 'e.g., CS 101';

  @override
  String get courseDescriptionLabel => 'Description (Optional)';

  @override
  String get courseDescriptionHint => 'Brief overview of topics and goals...';

  @override
  String get courseCoverLabel => 'Cover Photo (Optional)';

  @override
  String get courseCoverHint => 'Recommended 1200×400px • Max ⁦5 MB⁩';

  @override
  String get coverModeUpload => 'Upload File';

  @override
  String get coverModeUrl => 'Paste URL';

  @override
  String get chooseCoverImageAction => 'Choose Cover Image';

  @override
  String get changeCoverImageAction => 'Change Image';

  @override
  String get removeCoverImageAction => 'Remove';

  @override
  String get coverUrlLabel => 'Cover Image URL';

  @override
  String get coverUrlHint => 'https://example.com/cover.jpg';

  @override
  String get maxStudentsLabel => 'Max Students (Optional)';

  @override
  String get maxStudentsHint => 'e.g., 50 (leave blank for unlimited)';

  @override
  String get specifiedDomainLabel => 'Allowed Email Domain (Optional)';

  @override
  String get specifiedDomainHint => 'e.g., fcai.cu.edu.eg';

  @override
  String get coursePolicyLabel => 'Course Policy (Optional)';

  @override
  String get coursePolicyHint => 'Attendance, late submission rules...';

  @override
  String get gradingPolicyLabel => 'Grading Policy (Optional)';

  @override
  String get gradingPolicyHint =>
      'e.g., Midterm 30%, Final 40%, Assignments 30%';

  @override
  String get courseVisibilityLabel => 'Visibility';

  @override
  String get visibilityPublic => 'Public';

  @override
  String get visibilityPrivate => 'Private';

  @override
  String get autoStudentIdLabel => 'Auto-generate Student IDs';

  @override
  String get autoStudentIdSubtitle =>
      'Assign sequential IDs automatically on join';

  @override
  String get allowWaitlistLabel => 'Allow Waitlist';

  @override
  String get allowWaitlistSubtitle =>
      'Hold new join requests for instructor approval';

  @override
  String get creatingCourse => 'Creating...';

  @override
  String get validationCourseNameRequired => 'Course name is required.';

  @override
  String get validationCourseNameMax =>
      'Course name must not exceed ⁦256⁩ characters.';

  @override
  String get validationCourseCodeMax =>
      'Course code must not exceed ⁦50⁩ characters.';

  @override
  String get validationDescriptionMax =>
      'Description must not exceed ⁦2000⁩ characters.';

  @override
  String get validationDomainInvalid =>
      'Enter a valid domain (e.g., cu.edu.eg).';

  @override
  String get validationCoverUrlInvalid => 'Enter a valid http/https image URL.';

  @override
  String get validationMaxStudentsPositive => 'Must be at least ⁦1⁩.';

  @override
  String get courseCreatedTitle => 'Course Created!';

  @override
  String courseCreatedSubtitle(String courseName) {
    return 'Share this join code with students to let them enroll in $courseName.';
  }

  @override
  String get joinCodeLabel => 'Join Code';

  @override
  String get copyCodeAction => 'Copy';

  @override
  String get copiedToast => 'Copied to clipboard';

  @override
  String get goToCourseAction => 'Go to Course';

  @override
  String get joinByCodeLabel => 'Join with Entry Code';

  @override
  String get joinByCodeHint => 'e.g., ABC123XY';

  @override
  String get joinButtonAction => 'Join';

  @override
  String get joiningAction => 'Joining...';

  @override
  String get validationJoinCodeRequired => 'Please enter a course entry code.';

  @override
  String get validationJoinCodeMax =>
      'Entry code must not exceed ⁦8⁩ characters.';

  @override
  String get browsePublicCoursesDivider => 'Or browse public courses';

  @override
  String get publicCatalogSearchHint => 'Search public courses...';

  @override
  String get publicCatalogEmpty => 'No public courses found.';

  @override
  String get loadMoreAction => 'Load More';

  @override
  String get studentIdDialogTitle => 'Enter Your Student ID';

  @override
  String get studentIdDialogMessage =>
      'This course requires your student ID to enroll.';

  @override
  String get studentIdLabel => 'Student ID';

  @override
  String get studentIdHint => 'e.g., 20210001';

  @override
  String get validationStudentIdRequired => 'Please enter your student ID.';

  @override
  String get entryCodeDialogTitle => 'Enter Course Entry Code';

  @override
  String entryCodeDialogMessage(String courseName) {
    return 'Enter the entry code for $courseName.';
  }

  @override
  String get waitlistDialogTitle => 'You\'re on the Waitlist';

  @override
  String waitlistDialogMessage(String courseName) {
    return 'Your request to join $courseName is pending instructor approval.';
  }

  @override
  String get gotItAction => 'Got it';

  @override
  String joinedCourseSuccessToast(String courseName) {
    return 'Joined $courseName successfully.';
  }

  @override
  String get courseWorkspaceTitle => 'Course Workspace';

  @override
  String courseWorkspaceStubSubtitle(String courseId) {
    return 'Announcements, content, classwork, people, grades, and attendance for course ⁦$courseId⁩ will arrive in Feature 3B+.';
  }

  @override
  String get otpConfirmInstruction =>
      'Enter the 6-digit verification code sent to your email.';

  @override
  String otpConfirmSentToInstruction(String identifier) {
    return 'Enter the 6-digit code sent to ⁦$identifier⁩.';
  }

  @override
  String get otpResetInstruction =>
      'Enter the 6-digit code from your email and choose a new password.';

  @override
  String otpResetSentToInstruction(String email) {
    return 'Enter the 6-digit code sent to ⁦$email⁩ and choose a new password.';
  }

  @override
  String get identifierEmailOrUsernameLabel => 'Email or Username';

  @override
  String get identifierEmailOrUsernameHint => 'you@example.com or username';

  @override
  String get validationIdentifierRequired => 'Email or username is required.';

  @override
  String get validationSixDigitOtpRequired =>
      'Please enter all 6 digits of your verification code.';

  @override
  String get resendCodeAction => 'Resend code';

  @override
  String get resendingCodeAction => 'Sending...';

  @override
  String resendCodeInSeconds(int seconds) {
    return 'Resend code in ⁦${seconds}s⁩';
  }

  @override
  String get resendCodeSuccessToast =>
      'A new verification code has been sent to your email.';

  @override
  String get otpLockoutNotice =>
      'Too many incorrect attempts. Please request a new code to continue.';

  @override
  String get verificationLinkReadyBanner =>
      'Reset link detected. Choose your new password below.';

  @override
  String get otpPasteSuccessToast => '6-digit code pasted.';

  @override
  String get otpNoCodeInClipboardToast => 'No 6-digit code found in clipboard.';

  @override
  String get courseTabAnnouncements => 'Announcements';

  @override
  String get courseTabClasswork => 'Classwork';

  @override
  String get courseTabContent => 'Content';

  @override
  String get courseTabPeople => 'People';

  @override
  String get courseTabCalendar => 'Calendar';

  @override
  String get courseTabGrades => 'Grades';

  @override
  String get courseTabAttendance => 'Attendance';

  @override
  String get courseWorkspaceLoadErrorTitle => 'Could not load course';

  @override
  String get courseArchivedReadOnlyBanner =>
      'This course is archived and in read-only mode.';

  @override
  String get courseAccessRevokedToast =>
      'You no longer have access to this course.';

  @override
  String courseJoinCodeChipLabel(String code) {
    return 'Code: ⁦$code⁩';
  }

  @override
  String courseStudentIdChipLabel(String studentId) {
    return 'ID: ⁦$studentId⁩';
  }

  @override
  String get courseCapacityUnlimited => 'Unlimited';

  @override
  String courseCapacityLimited(int enrolled, int max) {
    return '⁦$enrolled⁩ / ⁦$max⁩ students';
  }

  @override
  String get courseInfoAction => 'Course Info & Policies';

  @override
  String get courseSettingsAction => 'Course Settings';

  @override
  String get leaveCourseAction => 'Leave Course';

  @override
  String get removeCourseAction => 'Remove Course';

  @override
  String get courseInfoSheetTitle => 'Course Information';

  @override
  String get coursePolicySectionTitle => 'Course Policy';

  @override
  String get gradingPolicySectionTitle => 'Grading Policy';

  @override
  String get noCoursePolicyProvided => 'No course policy provided.';

  @override
  String get noGradingPolicyProvided => 'No grading policy provided.';

  @override
  String get courseDetailsSectionTitle => 'Enrollment & Access';

  @override
  String get courseCapacityLabel => 'Capacity';

  @override
  String get courseWaitlistStatusLabel => 'Waitlist';

  @override
  String get courseWaitlistEnabled => 'Enabled';

  @override
  String get courseWaitlistDisabled => 'Disabled';

  @override
  String courseDomainValue(String domain) {
    return '@⁦$domain⁩';
  }

  @override
  String get courseSettingsTitle => 'Course Settings';

  @override
  String get savingChangesAction => 'Saving...';

  @override
  String get courseUpdatedToast => 'Course settings updated.';

  @override
  String get currentCoverImageLabel => 'Current Cover Image';

  @override
  String get keepExistingCoverHint =>
      'Existing cover image will be kept unless replaced or removed.';

  @override
  String get leaveCourseConfirmTitle => 'Leave Course';

  @override
  String leaveCourseConfirmMessage(String courseName) {
    return 'Are you sure you want to leave $courseName? You will lose access to its materials and announcements.';
  }

  @override
  String leftCourseSuccessToast(String courseName) {
    return 'You have left $courseName.';
  }

  @override
  String get removeCourseSheetTitle => 'Remove Course / Data';

  @override
  String get removeCourseWarning =>
      'Choose whether to remove the entire course, specific course data sections, or both. This action cannot be undone.';

  @override
  String get deleteEntireCourseLabel => 'Delete entire course';

  @override
  String get deleteEntireCourseSubtitle =>
      'Removes the course and all access from your courses list.';

  @override
  String get specificCourseDataLabel => 'Specific Course Data';

  @override
  String get selectAllAction => 'Select all';

  @override
  String get clearAllAction => 'Clear all';

  @override
  String get removeSectionAnnouncements => 'Announcements';

  @override
  String get removeSectionClasswork => 'Classwork (Assignments & Quizzes)';

  @override
  String get removeSectionContent => 'Content (Modules & Materials)';

  @override
  String get removeSectionPeople => 'People (Enrollments & Waitlist)';

  @override
  String get removeSectionCalendar => 'Calendar Events';

  @override
  String get removeSectionGrades => 'Grades';

  @override
  String get removeSectionAttendance => 'Attendance';

  @override
  String get validationRemoveSelectionRequired =>
      'Select the course or at least one data section to remove.';

  @override
  String get deleteCourseConfirmTitle => 'Delete Entire Course?';

  @override
  String deleteCourseConfirmMessage(String courseName) {
    return 'Deleting $courseName permanently removes the course for all members and cannot be undone.';
  }

  @override
  String get deleteCourseAction => 'Delete Course';

  @override
  String get removeSelectedDataAction => 'Remove Selected Data';

  @override
  String get removingCourseDataAction => 'Removing...';

  @override
  String get courseDeletedSuccessToast => 'Course deleted successfully.';

  @override
  String get courseDataClearedSuccessToast =>
      'Selected course data removed successfully.';

  @override
  String get courseTabAnnouncementsReadyTitle => 'Announcements Stream';

  @override
  String get courseTabAnnouncementsReadyBody =>
      'Course announcements, multi-file attachments, and threaded comments arrive in the next update.';

  @override
  String courseTabPendingBodyInstructor(String tabName) {
    return '$tabName management tools for instructors will appear here.';
  }

  @override
  String courseTabPendingBodyStudent(String tabName) {
    return 'Your $tabName updates and items for this course will appear here.';
  }

  @override
  String get courseTabArchivedReadOnlyHint => 'Read-only archive view';

  @override
  String get attachmentPickerTitle => 'Attach Files';

  @override
  String get attachmentPickerTakePhoto => 'Take Photo';

  @override
  String get attachmentPickerTakePhotoSubtitle =>
      'Capture a document or board photo with camera';

  @override
  String get attachmentPickerPhotoLibrary => 'Photo Library';

  @override
  String get attachmentPickerPhotoLibrarySubtitle =>
      'Select one or more images from gallery';

  @override
  String get attachmentPickerChooseFiles => 'Choose Files';

  @override
  String get attachmentPickerChooseFilesSubtitle =>
      'Pick PDFs, documents, code, or archives (up to 50 MB)';

  @override
  String get attachmentPickerPermissionDenied =>
      'Camera or photo permission denied. Enable it in Settings.';

  @override
  String announcementAttachmentLimitReached(int maxCount) {
    return 'You can attach up to $maxCount files at a time.';
  }

  @override
  String get attachmentViewerLoadingTitle => 'Loading secure preview...';

  @override
  String get attachmentViewerLoadFailedTitle => 'Unable to open attachment';

  @override
  String get attachmentViewerLoadFailedBody =>
      'Could not load this file safely. Check your connection and try again.';

  @override
  String get attachmentViewerRestrictedTitle => 'In-App Preview Unavailable';

  @override
  String attachmentViewerRestrictedBody(String fileName) {
    return 'File $fileName cannot be previewed in-app, and saving files to device storage is disabled by course policy.';
  }

  @override
  String get attachmentDownloadsDisabledBadge => 'Protected Course File';

  @override
  String get announcementPinnedBadge => 'Pinned';

  @override
  String get announcementCommentsOffBadge => 'Comments off';

  @override
  String get announcementEditedTag => '(edited)';

  @override
  String get announcementActionsTooltip => 'Announcement options';

  @override
  String get announcementPinAction => 'Pin';

  @override
  String get announcementUnpinAction => 'Unpin';

  @override
  String get announcementEditAction => 'Edit';

  @override
  String announcementAttachmentsHeader(String count) {
    return 'Attachments ($count)';
  }

  @override
  String get announcementPreviewAttachmentTooltip => 'Preview securely in app';

  @override
  String get announcementCommentsDisabledLabel => 'Comments are disabled';

  @override
  String announcementCommentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comments',
      one: '1 comment',
    );
    return '$_temp0';
  }

  @override
  String get announcementViewCommentsAction => 'View comments';

  @override
  String get announcementAddCommentHint => 'Add a comment...';

  @override
  String get announcementNewTitle => 'New Announcement';

  @override
  String get announcementEditTitle => 'Edit Announcement';

  @override
  String get announcementTitleLabel => 'Title';

  @override
  String get announcementTitleHint => 'Enter announcement title...';

  @override
  String get announcementTitleRequiredError => 'Title is required.';

  @override
  String announcementTitleMaxLengthError(int maxLength) {
    return 'Title must not exceed $maxLength characters.';
  }

  @override
  String get announcementContentLabel => 'Content';

  @override
  String get announcementContentHint => 'Write your announcement...';

  @override
  String get announcementContentRequiredError => 'Content is required.';

  @override
  String announcementContentMaxLengthError(int maxLength) {
    return 'Content must not exceed $maxLength characters.';
  }

  @override
  String get announcementAttachmentsOptionalLabel => 'Attachments (optional)';

  @override
  String get announcementRestoreFilesAction => 'Restore removed';

  @override
  String get announcementAddFilesAction => 'Add files';

  @override
  String get announcementPinOptionLabel => 'Pin announcement';

  @override
  String get announcementAllowCommentsOptionLabel => 'Enable comments';

  @override
  String get announcementPostAction => 'Post Announcement';

  @override
  String get announcementPostingAction => 'Posting...';

  @override
  String get announcementDeleteConfirmTitle => 'Delete Announcement?';

  @override
  String announcementDeleteConfirmMessage(String title) {
    return 'Are you sure you want to delete \"$title\"? This cannot be undone.';
  }

  @override
  String get announcementNewAction => 'New';

  @override
  String get announcementsLoadErrorTitle => 'Failed to load announcements';

  @override
  String get announcementsEmptyTitle => 'No announcements yet';

  @override
  String get announcementsEmptyInstructorSubtitle =>
      'Share course updates, schedules, or files with your students.';

  @override
  String get announcementsEmptyStudentSubtitle =>
      'Course updates from your instructors will appear here.';

  @override
  String get announcementCommentsSheetTitle => 'Comments';

  @override
  String get announcementCommentsDisabledNotice =>
      'New comments are disabled. Showing existing comments.';

  @override
  String get announcementCommentsLoadErrorTitle => 'Failed to load comments';

  @override
  String get announcementNoCommentsTitle => 'No comments yet';

  @override
  String get announcementNoCommentsSubtitle =>
      'Start the discussion with a comment.';

  @override
  String get announcementCommentActionsTooltip => 'Comment options';

  @override
  String announcementReplyingToLabel(String authorName) {
    return 'Replying to $authorName';
  }

  @override
  String get announcementReplyAction => 'Reply';

  @override
  String announcementShowRepliesAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show ⁦$count⁩ replies',
      one: 'Show ⁦1⁩ reply',
    );
    return '$_temp0';
  }

  @override
  String announcementShowMoreRepliesAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show ⁦$count⁩ more replies',
      one: 'Show ⁦1⁩ more reply',
    );
    return '$_temp0';
  }

  @override
  String get attachmentErrorTooLarge =>
      'File exceeds the ⁦50 MB⁩ limit. Please choose a smaller file.';

  @override
  String get attachmentErrorInvalidFormat =>
      'Unsupported or invalid file format. Check allowed file types and try again.';

  @override
  String get attachmentErrorUnreadable =>
      'Unable to read the selected file. Please choose another file.';

  @override
  String get attachmentPickerStageFailed =>
      'Could not prepare the selected file for upload. Please try again.';

  @override
  String get pdfViewerPluginUnavailableNotice =>
      'PDF viewer plugin is not active in this build yet. Run a full app rebuild and reinstall.';

  @override
  String get pdfJumpToPageTitle => 'Go to page';

  @override
  String pdfJumpToPageHint(int totalPages) {
    return 'Page (⁦1–$totalPages⁩)';
  }

  @override
  String get pdfJumpToPageAction => 'Go';

  @override
  String pdfJumpToPageInvalidError(int totalPages) {
    return 'Enter a page between ⁦1⁩ and ⁦$totalPages⁩.';
  }

  @override
  String get pdfPageIndicatorTooltip => 'Jump to page';

  @override
  String get pdfZoomInTooltip => 'Zoom in';

  @override
  String get pdfZoomOutTooltip => 'Zoom out';

  @override
  String get pdfZoomResetTooltip => 'Reset zoom to 100%';

  @override
  String get announcementHideRepliesAction => 'Hide replies';

  @override
  String get announcementWriteReplyHint => 'Write a reply...';

  @override
  String get announcementSendCommentTooltip => 'Send comment';

  @override
  String get announcementDeleteCommentConfirmTitle => 'Delete Comment?';

  @override
  String get announcementDeleteCommentConfirmMessage =>
      'Are you sure you want to delete this comment and any replies? This cannot be undone.';

  @override
  String get contentSectionTitle => 'Course Materials';

  @override
  String get contentAddModuleAction => 'Add Module';

  @override
  String get contentAddContentAction => 'Add Content';

  @override
  String get contentEditModuleAction => 'Edit module';

  @override
  String get contentDeleteModuleAction => 'Delete module';

  @override
  String get contentDeleteMaterialAction => 'Delete file';

  @override
  String get contentViewMaterialAction => 'View file';

  @override
  String get contentMoveUpAction => 'Move up';

  @override
  String get contentMoveDownAction => 'Move down';

  @override
  String get contentDragReorderTooltip => 'Drag to reorder';

  @override
  String get contentModuleOptionsTooltip => 'Module options';

  @override
  String get contentMaterialOptionsTooltip => 'Material options';

  @override
  String get contentLoadErrorTitle => 'Failed to load course materials';

  @override
  String get contentEmptyTitle => 'No modules yet';

  @override
  String get contentEmptyInstructorSubtitle =>
      'Create a module to organize lecture slides, documents, and course media.';

  @override
  String get contentEmptyStudentSubtitle =>
      'Course modules and study materials from your instructors will appear here.';

  @override
  String get contentModuleEmptyInstructor =>
      'No materials in this module yet. Add content to share files.';

  @override
  String get contentModuleEmptyStudent =>
      'No materials available in this module yet.';

  @override
  String contentMaterialsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '⁦$count⁩ items',
      one: '⁦1⁩ item',
    );
    return '$_temp0';
  }

  @override
  String get contentNewModuleTitle => 'New Module';

  @override
  String get contentEditModuleTitle => 'Edit Module';

  @override
  String get contentModuleNameLabel => 'Module Name';

  @override
  String get contentModuleNameHint => 'e.g. Week 5: Database Normalization';

  @override
  String get contentModuleNameRequiredError => 'Module name is required.';

  @override
  String contentModuleNameMaxLengthError(int maxLength) {
    return 'Module name must not exceed ⁦$maxLength⁩ characters.';
  }

  @override
  String get contentModuleDescriptionLabel => 'Description (optional)';

  @override
  String get contentModuleDescriptionHint => 'Enter module description...';

  @override
  String contentModuleDescriptionMaxLengthError(int maxLength) {
    return 'Description must not exceed ⁦$maxLength⁩ characters.';
  }

  @override
  String get contentCreateModuleButton => 'Create Module';

  @override
  String get contentCreatingModuleButton => 'Creating...';

  @override
  String get contentUpdateModuleButton => 'Save Changes';

  @override
  String get contentUpdatingModuleButton => 'Saving...';

  @override
  String get contentModuleCreatedToast => 'Module created successfully.';

  @override
  String get contentModuleUpdatedToast => 'Module updated successfully.';

  @override
  String get contentModuleDeletedToast => 'Module deleted successfully.';

  @override
  String get contentMaterialUploadedToast => 'Content uploaded successfully.';

  @override
  String get contentMaterialDeletedToast => 'File deleted successfully.';

  @override
  String get contentModuleDeleteConfirmTitle => 'Delete Module?';

  @override
  String contentModuleDeleteConfirmMessage(String name) {
    return 'Are you sure you want to delete \"$name\" and all materials inside it? This cannot be undone.';
  }

  @override
  String get contentMaterialDeleteConfirmTitle => 'Delete File?';

  @override
  String contentMaterialDeleteConfirmMessage(String fileName) {
    return 'Are you sure you want to delete \"$fileName\"? This cannot be undone.';
  }

  @override
  String get contentUploadTitle => 'Add Content';

  @override
  String get contentSelectModuleLabel => 'Target Module';

  @override
  String get contentSelectModuleHint => 'Choose a module...';

  @override
  String get contentSelectModuleRequiredError => 'Please select a module.';

  @override
  String get contentMaterialFileLabel => 'Material File';

  @override
  String get contentChooseFileAction => 'Choose file';

  @override
  String get contentReplaceFileAction => 'Change file';

  @override
  String get contentNoFileChosenLabel => 'No file chosen';

  @override
  String get contentFilePickerHint =>
      'Docs up to ⁦30 MB⁩, images/audio up to ⁦10 MB⁩, videos up to ⁦500 MB⁩.';

  @override
  String get contentFileRequiredError => 'Please select a file to upload.';

  @override
  String get contentUploadButton => 'Upload Content';

  @override
  String get contentUploadingButton => 'Uploading...';

  @override
  String contentUploadProgressLabel(int percent) {
    return 'Uploading ⁦$percent%⁩';
  }

  @override
  String get contentUploadTooLargeError =>
      'File exceeds the maximum allowed upload size.';

  @override
  String get contentReorderModulesError =>
      'Failed to reorder modules. Order reverted.';

  @override
  String get contentReorderMaterialsError =>
      'Failed to reorder materials. Order reverted.';

  @override
  String get contentMediaPlaybackPendingTitle =>
      'In-App Media Playback Coming Next';

  @override
  String contentMediaPlaybackPendingBody(String fileName) {
    return '\"⁦$fileName⁩\" is a protected audio/video file. Protected media playback and offline vault support arrive in the next update.';
  }

  @override
  String get contentFileTooLargePreviewTitle =>
      'File Exceeds Quick Preview Limit';

  @override
  String contentFileTooLargePreviewBody(String fileName, String size) {
    return '\"⁦$fileName⁩\" (⁦$size⁩) is larger than the ⁦50 MB⁩ in-memory preview limit. Offline vault viewing arrives in the next update.';
  }

  @override
  String get contentGotItAction => 'Got it';

  @override
  String get contentFabTooltip => 'Add module or content';

  @override
  String get contentAddContentRequiresModuleHint => 'Add a module first';

  @override
  String get mediaPlayerLoadingTitle => 'Preparing secure playback...';

  @override
  String get mediaPlayerLoadFailedTitle => 'Unable to play media';

  @override
  String get mediaPlayerLoadFailedBody =>
      'This media file could not be loaded. Check your connection and try again.';

  @override
  String get mediaPlayerCodecUnsupportedTitle => 'Unsupported Media Format';

  @override
  String mediaPlayerCodecUnsupportedBody(String fileName) {
    return '\"⁦$fileName⁩\" cannot be decoded by this device. Protected files cannot be exported outside Greyboard.';
  }

  @override
  String get mediaPlayerPlayTooltip => 'Play';

  @override
  String get mediaPlayerPauseTooltip => 'Pause';

  @override
  String get mediaPlayerReplay10Tooltip => 'Rewind 10 seconds';

  @override
  String get mediaPlayerForward10Tooltip => 'Forward 10 seconds';

  @override
  String get mediaPlayerMuteTooltip => 'Mute';

  @override
  String get mediaPlayerUnmuteTooltip => 'Unmute';

  @override
  String get mediaPlayerSpeedTooltip => 'Playback speed';

  @override
  String get mediaPlayerFullscreenTooltip => 'Fullscreen';

  @override
  String get mediaPlayerExitFullscreenTooltip => 'Exit fullscreen';

  @override
  String get mediaPlayerProtectedNotice => 'Recording protected';

  @override
  String get offlineBannerActionOffline => 'Offline';

  @override
  String get offlineBannerActionSaved => 'Saved';

  @override
  String offlineBannerActionProgress(int percent) {
    return '⁦$percent%⁩';
  }

  @override
  String get offlineBannerActionTooltip => 'Manage offline course copy';

  @override
  String get offlineVaultSheetTitle => 'Save Course for Offline';

  @override
  String get offlineVaultSheetSubtitle =>
      'Files stay AES-256 encrypted inside Greyboard for offline viewing and playback without exporting to device storage.';

  @override
  String get offlineVaultScopeAllTitle => 'All available tabs';

  @override
  String get offlineVaultScopeAllSubtitle =>
      'Announcements, Classwork (Assignments & Quizzes), Course Content & schedule';

  @override
  String get offlineVaultScopeCustomTitle => 'Choose specific tabs';

  @override
  String get offlineVaultScopeCustomSubtitle =>
      'Select which tabs to encrypt on this device';

  @override
  String get offlineVaultTabAnnouncementsDesc =>
      'Announcement file attachments';

  @override
  String get offlineVaultTabClassworkDesc =>
      'Assignment briefs, attachments & quiz schedule';

  @override
  String get offlineVaultTabContentDesc =>
      'Lecture PDFs, slides, videos & audio';

  @override
  String offlineVaultTabSavedCount(int count) {
    return '⁦$count⁩ saved';
  }

  @override
  String offlineVaultTabMetadataSaved(int count) {
    return 'Metadata synced (⁦$count⁩)';
  }

  @override
  String offlineVaultProgressItems(int completed, int total) {
    return '⁦$completed / $total⁩ items';
  }

  @override
  String get offlineVaultProgressPreparing => 'Preparing offline files...';

  @override
  String offlineVaultProgressBytes(String received, String total) {
    return '⁦$received / $total⁩';
  }

  @override
  String get offlineVaultCancelAction => 'Cancel';

  @override
  String get offlineVaultSaveAction => 'Save for Offline';

  @override
  String get offlineVaultSyncAction => 'Update / Sync Offline Copy';

  @override
  String get offlineVaultRemoveAction => 'Remove Offline Copy';

  @override
  String get offlineVaultRemoveConfirmTitle => 'Remove offline copy?';

  @override
  String offlineVaultRemoveConfirmMessage(String courseName) {
    return 'Encrypted offline files for \"⁦$courseName⁩\" will be deleted from this device. You can download them again anytime.';
  }

  @override
  String get offlineVaultStorageSummaryTitle => 'Encrypted Vault Storage';

  @override
  String offlineVaultCourseSizeLabel(String size) {
    return 'Course size: ⁦$size⁩';
  }

  @override
  String offlineVaultTotalUsageLabel(String used, String limit) {
    return 'Device vault: ⁦$used / $limit⁩';
  }

  @override
  String get offlineVaultNearQuotaWarning =>
      'Offline storage is above ⁦1.5 GB⁩. Consider clearing older courses soon.';

  @override
  String get offlineVaultQuotaExceededError =>
      'Cannot save: offline vault would exceed the ⁦2 GB⁩ device cap. Remove an offline course to free space.';

  @override
  String offlineVaultSyncSuccessToast(int count) {
    return 'Offline copy ready (⁦$count⁩ items saved).';
  }

  @override
  String offlineVaultPartialErrorToast(int count) {
    return 'Saved with ⁦$count⁩ item(s) skipped due to validation or server error.';
  }

  @override
  String get offlineVaultCancelledToast => 'Offline download cancelled.';

  @override
  String get offlineVaultRemovedToast => 'Offline copy removed.';

  @override
  String get peopleMembersSegment => 'Members';

  @override
  String get peopleRequestsTabLabel => 'Requests';

  @override
  String peopleRequestsSegment(int count) {
    return 'Requests (⁦$count⁩)';
  }

  @override
  String get peopleSearchHint => 'Search by name, email, or student ID...';

  @override
  String get peopleInstructorsSection => 'Instructors';

  @override
  String get peopleStudentsSection => 'Students';

  @override
  String get peopleWaitlistSection => 'Waitlist Requests';

  @override
  String get peopleYouTag => '(You)';

  @override
  String peopleStudentIdLabel(String id) {
    return 'ID: ⁦$id⁩';
  }

  @override
  String peopleRequestedOnLabel(String date) {
    return 'Requested ⁦$date⁩';
  }

  @override
  String get peopleSelectModeAction => 'Select';

  @override
  String get peopleSelectAllAction => 'Select All';

  @override
  String get peopleClearSelectionAction => 'Clear';

  @override
  String peopleSelectedCount(int count) {
    return '⁦$count⁩ selected';
  }

  @override
  String get peopleAcceptAction => 'Accept';

  @override
  String get peopleRejectAction => 'Reject';

  @override
  String get peopleAcceptSelectedAction => 'Accept Selected';

  @override
  String get peopleRejectSelectedAction => 'Reject Selected';

  @override
  String get peoplePromoteToInstructorAction => 'Promote to Instructor';

  @override
  String get peopleRemoveMemberAction => 'Remove from Course';

  @override
  String get peoplePromoteConfirmTitle => 'Promote to Instructor?';

  @override
  String peoplePromoteConfirmMessage(String name) {
    return '⁦$name⁩ will gain instructor permissions to manage announcements, content, classwork, grades, attendance, and student requests.';
  }

  @override
  String get peopleRemoveStudentConfirmTitle => 'Remove Student?';

  @override
  String get peopleRemoveInstructorConfirmTitle => 'Remove Instructor?';

  @override
  String peopleRemoveMemberConfirmMessage(String name, String email) {
    return '⁦$name⁩ (⁦$email⁩) will lose access to this course immediately.';
  }

  @override
  String get peopleRejectRequestConfirmTitle => 'Reject Join Request?';

  @override
  String peopleRejectRequestConfirmMessage(String name, String email) {
    return 'Reject enrollment request from ⁦$name⁩ (⁦$email⁩)?';
  }

  @override
  String get peopleBulkAcceptConfirmTitle => 'Accept Selected Requests?';

  @override
  String peopleBulkAcceptConfirmMessage(int count) {
    return 'Accept ⁦$count⁩ pending join request(s)? Requests exceeding course capacity will be rejected automatically.';
  }

  @override
  String get peopleBulkRejectConfirmTitle => 'Reject Selected Requests?';

  @override
  String peopleBulkRejectConfirmMessage(int count) {
    return 'Reject ⁦$count⁩ pending join request(s)?';
  }

  @override
  String get peopleLoadErrorTitle => 'Could not load course people';

  @override
  String get peopleEmptyMembersTitle => 'No members yet';

  @override
  String get peopleEmptyMembersSubtitle =>
      'Share the course join code so students can enroll.';

  @override
  String get peopleEmptyRequestsTitle => 'No pending requests';

  @override
  String get peopleEmptyRequestsSubtitle =>
      'New student join requests awaiting approval will appear here.';

  @override
  String get peopleNoSearchResultsTitle => 'No matching people';

  @override
  String get peopleNoSearchResultsSubtitle =>
      'Try a different name, email, or student ID.';

  @override
  String get peopleAcceptedToast => 'Request accepted.';

  @override
  String get peopleRejectedToast => 'Request rejected.';

  @override
  String get peoplePromotedToast => 'Member promoted to instructor.';

  @override
  String get peopleRemovedToast => 'Member removed from course.';

  @override
  String peopleBulkAcceptedToast(int accepted) {
    return 'Accepted ⁦$accepted⁩ request(s).';
  }

  @override
  String peopleBulkAcceptedPartialToast(int accepted, int rejectedCapacity) {
    return 'Accepted ⁦$accepted⁩ request(s); ⁦$rejectedCapacity⁩ rejected due to course capacity.';
  }

  @override
  String peopleBulkRejectedToast(int rejected) {
    return 'Rejected ⁦$rejected⁩ request(s).';
  }

  @override
  String peopleBulkRejectedCapacityOnlyToast(int rejectedCapacity) {
    return '⁦$rejectedCapacity⁩ request(s) could not be accepted because the course is full.';
  }

  @override
  String get peopleCourseFullError =>
      'Cannot accept: this course has reached its maximum number of students.';

  @override
  String get peopleCreatorOnlyActionError =>
      'Only the course creator can perform this action.';

  @override
  String get peopleAlreadyInstructorError =>
      'This member is already an instructor.';

  @override
  String get peopleEnrollmentNotPendingError =>
      'This request is no longer pending.';

  @override
  String get peopleWaitlistDisabledError =>
      'Waitlist is not enabled for this course.';

  @override
  String get attendanceGenerateQrAction => 'Generate QR Code';

  @override
  String get attendanceCheckInAction => 'Check In';

  @override
  String get attendanceEnterCodeAction => 'Enter Code';

  @override
  String get attendanceLoadErrorTitle => 'Could not load attendance';

  @override
  String get attendanceEmptyInstructorTitle => 'No attendance topics yet';

  @override
  String get attendanceEmptyInstructorSubtitle =>
      'Generate a QR code to start your first attendance session.';

  @override
  String get attendanceEmptyStudentTitle => 'No published attendance records';

  @override
  String get attendanceEmptyStudentSubtitle =>
      'Published attendance sessions will appear here. Use Check In when your instructor shares an active code.';

  @override
  String attendanceAttendedCountBadge(int count) {
    return '⁦$count⁩ attended';
  }

  @override
  String attendancePointsBadge(String points) {
    return '⁦$points⁩ pts';
  }

  @override
  String attendanceStudentScoreBadge(String score, String total) {
    return '⁦$score⁩ / ⁦$total⁩ pts';
  }

  @override
  String get attendanceStatusAttended => 'Attended';

  @override
  String get attendanceStatusNotAttended => 'Not Attended';

  @override
  String get attendanceNoScansYet =>
      'No students have checked in for this topic yet.';

  @override
  String get attendanceAddStudentAction => 'Add Student';

  @override
  String get attendancePublishGradesAction => 'Publish Grades';

  @override
  String get attendanceDeleteTopicAction => 'Delete Topic';

  @override
  String get attendanceRemoveScanAction => 'Remove Record';

  @override
  String get attendanceReissueQrAction => 'New QR Code';

  @override
  String get attendanceGenerateQrSheetTitle => 'Generate QR Code';

  @override
  String get attendanceExistingTopicsLabel => 'Existing Topics';

  @override
  String get attendanceTopicNameLabel => 'Topic Name';

  @override
  String get attendanceTopicNameHint => 'e.g. Lecture 1, Lab 3';

  @override
  String get attendanceDurationLabel => 'Duration (minutes)';

  @override
  String get attendanceDurationHint => 'e.g. 15';

  @override
  String get attendanceExpectedStudentsLabel => 'Expected Students';

  @override
  String get attendanceExpectedStudentsHint => 'e.g. 40';

  @override
  String get attendancePointsLabel => 'Points';

  @override
  String get attendancePointsHint => 'e.g. 5';

  @override
  String get attendancePointsRequiredHint =>
      'Required for new topics (⁦0.01⁩–⁦100⁩).';

  @override
  String get attendanceGenerateSubmitAction => 'Generate';

  @override
  String get attendanceGeneratingLabel => 'Generating...';

  @override
  String get attendanceValidationTopicRequired => 'Topic name is required.';

  @override
  String get attendanceValidationTopicMaxLength =>
      'Topic name must not exceed ⁦256⁩ characters.';

  @override
  String get attendanceValidationDurationInvalid =>
      'Enter a valid duration between ⁦1⁩ and ⁦1440⁩ minutes.';

  @override
  String get attendanceValidationExpectedInvalid =>
      'Enter a whole number of students (⁦1⁩ or more).';

  @override
  String get attendanceValidationPointsRequired =>
      'Points are required for a new topic.';

  @override
  String get attendanceValidationPointsInvalid =>
      'Enter points between ⁦0.01⁩ and ⁦100⁩.';

  @override
  String get attendanceQrCodeLabel => 'Code';

  @override
  String get attendanceQrExpiresLabel => 'Expires';

  @override
  String get attendanceQrRemainingLabel => 'Remaining';

  @override
  String get attendanceQrExpiredLabel => 'Expired';

  @override
  String get attendanceQrCopyCodeAction => 'Copy Code';

  @override
  String get attendanceQrCodeCopiedToast => 'Attendance code copied.';

  @override
  String get attendanceQrRegenerateAction => 'Generate New Code';

  @override
  String get attendanceAddStudentSheetTitle => 'Add Student Manually';

  @override
  String get attendanceStudentIdLabel => 'Student ID in Course';

  @override
  String get attendanceStudentIdHint => 'e.g. S2021001';

  @override
  String get attendanceValidationStudentIdRequired =>
      'Student ID in course is required.';

  @override
  String get attendanceValidationStudentIdPattern =>
      'Student ID must contain only letters, numbers, or hyphens.';

  @override
  String get attendanceAddingStudentLabel => 'Adding...';

  @override
  String get attendanceCheckInSheetTitle => 'Attendance Check-In';

  @override
  String get attendanceCheckInCodeLabel => 'Attendance Code';

  @override
  String get attendanceCheckInCodeHint => '8-character code';

  @override
  String get attendanceCheckInCodeHelper =>
      'Enter the ⁦8⁩-character code shown by your instructor.';

  @override
  String get attendanceCheckInSubmitAction => 'Submit Code';

  @override
  String get attendanceCheckInSubmittingLabel => 'Recording...';

  @override
  String get attendanceValidationCodeRequired =>
      'Please enter an attendance code.';

  @override
  String get attendanceValidationCodeInvalid =>
      'Code must be ⁦8⁩ letters or numbers.';

  @override
  String get attendanceModeScanQr => 'Scan QR';

  @override
  String get attendanceModeEnterCode => 'Enter Code';

  @override
  String get attendanceScannerAlignHint =>
      'Point your camera at the instructor\'s QR code.';

  @override
  String get attendanceScannerFlashOnTooltip => 'Flash on';

  @override
  String get attendanceScannerFlashOffTooltip => 'Flash off';

  @override
  String get attendanceScannerPermissionDeniedTitle =>
      'Camera permission required';

  @override
  String get attendanceScannerPermissionDeniedBody =>
      'Allow camera access in your device settings to scan attendance QR codes, or enter the ⁦8⁩-character code manually.';

  @override
  String get attendanceScannerUnavailableTitle => 'Camera unavailable';

  @override
  String get attendanceScannerUnavailableBody =>
      'Camera scanning is unavailable on this device right now. Enter the ⁦8⁩-character attendance code manually instead.';

  @override
  String get attendanceScannerEnterCodeManuallyAction => 'Enter code manually';

  @override
  String get attendanceScannerInvalidQrFormat =>
      'That QR code is not a valid ⁦8⁩-character attendance code.';

  @override
  String get attendancePublishConfirmTitle => 'Publish Attendance Grades?';

  @override
  String attendancePublishConfirmMessage(String topicName) {
    return 'Publish attendance grades for \"⁦$topicName⁩\"? Students will see their grades in the gradebook and attendance history.';
  }

  @override
  String get attendanceDeleteConfirmTitle => 'Delete Attendance Topic?';

  @override
  String attendanceDeleteConfirmMessage(String topicName) {
    return 'Delete \"⁦$topicName⁩\"? This permanently removes all check-in records and linked attendance grades.';
  }

  @override
  String get attendanceRemoveScanConfirmTitle => 'Remove Attendance Record?';

  @override
  String attendanceRemoveScanConfirmMessage(String studentName) {
    return 'Remove attendance record for ⁦$studentName⁩? Their linked grade for this topic will also be removed.';
  }

  @override
  String get attendanceStudentAddedToast => 'Student added to attendance.';

  @override
  String get attendanceScanRemovedToast => 'Attendance record removed.';

  @override
  String get attendanceTopicDeletedToast => 'Attendance topic deleted.';

  @override
  String get attendanceGradesPublishedToast => 'Attendance grades published.';

  @override
  String get attendanceCheckInSuccessToast =>
      'Attendance recorded. It will appear in your history once published by your instructor.';

  @override
  String get attendanceErrorPointsRequired =>
      'Points are required when creating a new attendance topic.';

  @override
  String get attendanceErrorNoQrCode =>
      'No QR code exists for this topic yet. Generate a QR code first.';

  @override
  String get attendanceErrorAlreadyAttended =>
      'This student is already recorded for this topic.';

  @override
  String get attendanceErrorAlreadyScanned =>
      'You have already recorded attendance for this topic.';

  @override
  String get attendanceErrorInvalidQrCode =>
      'This attendance code is invalid or does not exist.';

  @override
  String get attendanceErrorQrExpired => 'This attendance code has expired.';

  @override
  String get attendanceErrorQrCapacityReached =>
      'This session has reached the maximum number of check-ins.';

  @override
  String get attendanceErrorStudentNotFound =>
      'No accepted student found with that ID in this course.';

  @override
  String get attendanceErrorTopicDeleted =>
      'This attendance topic has already been deleted.';

  @override
  String get attendanceErrorScanNotRelated =>
      'This record does not belong to the selected topic.';

  @override
  String get attendancePublishedBadge => 'Published';

  @override
  String get attendanceErrorAlreadyPublished =>
      'Grades for this attendance topic have already been published.';

  @override
  String get calendarTodayAction => 'Today';

  @override
  String get calendarTomorrowLabel => 'Tomorrow';

  @override
  String get calendarYesterdayLabel => 'Yesterday';

  @override
  String get calendarPrevMonthTooltip => 'Previous month';

  @override
  String get calendarNextMonthTooltip => 'Next month';

  @override
  String get calendarToggleWeekStartTooltip => 'Switch week start (Sat / Sun)';

  @override
  String get calendarSelectMonthYearTitle => 'Select Month & Year';

  @override
  String calendarEventsCount(int count) {
    return '⁦$count⁩ event(s)';
  }

  @override
  String get calendarNoEventsDayTitle => 'No events on this day';

  @override
  String get calendarNoEventsDaySubtitle =>
      'Select another day on the calendar or check back later.';

  @override
  String get calendarEmptyCourseTitle => 'No course events yet';

  @override
  String get calendarEmptyInstructorSubtitle =>
      'Schedule lectures, labs, exams, or meetings for your students.';

  @override
  String get calendarEmptyStudentSubtitle =>
      'Scheduled lectures, labs, exams, and quiz/assignment dates will appear here.';

  @override
  String get calendarLoadErrorTitle => 'Could not load calendar';

  @override
  String get calendarAddEventAction => 'Add Event';

  @override
  String get calendarCreateEventTitle => 'Add Calendar Event';

  @override
  String get calendarEditEventTitle => 'Edit Calendar Event';

  @override
  String get calendarSavingLabel => 'Saving...';

  @override
  String get calendarEventTitleLabel => 'Title';

  @override
  String get calendarEventTitleHint => 'e.g., Guest Lecture, Lab Session';

  @override
  String get calendarEventDescriptionLabel => 'Description (optional)';

  @override
  String get calendarEventDescriptionHint => 'Brief details about this event';

  @override
  String get calendarEventTypeLabel => 'Event Type';

  @override
  String get calendarStartDateTimeLabel => 'Start Date & Time';

  @override
  String get calendarEndDateTimeLabel => 'End Date & Time';

  @override
  String get calendarRecurringToggleLabel => 'Repeat weekly';

  @override
  String get calendarRecurringToggleSubtitle =>
      'Creates weekly occurrences up to the end date.';

  @override
  String get calendarRecurrenceEndLabel => 'Repeat Until';

  @override
  String get calendarSelectDateHint => 'Select date';

  @override
  String get calendarRecurringUpdateScopeLabel => 'Recurring Event Scope';

  @override
  String get calendarEditSingleTitle => 'This event only';

  @override
  String get calendarEditSingleSubtitle =>
      'Update title, type, and times for this occurrence only.';

  @override
  String get calendarEditSeriesTitle => 'This and future events';

  @override
  String get calendarEditSeriesSubtitle =>
      'Update title, description, and type for upcoming occurrences in this series.';

  @override
  String get calendarEditSeriesTimePreservedNote =>
      'Series updates preserve each occurrence\'s existing date and time.';

  @override
  String get calendarDeleteConfirmTitle => 'Delete Event?';

  @override
  String calendarDeleteConfirmMessage(String eventTitle) {
    return 'Delete \"⁦$eventTitle⁩\"? This action cannot be undone.';
  }

  @override
  String get calendarDeleteSingleTitle => 'This event only';

  @override
  String get calendarDeleteSingleSubtitle =>
      'Remove only this occurrence from the calendar.';

  @override
  String get calendarDeleteSeriesTitle => 'Entire recurring series';

  @override
  String get calendarDeleteSeriesSubtitle =>
      'Remove all past and upcoming occurrences in this series.';

  @override
  String get calendarEventCreatedToast => 'Calendar event added.';

  @override
  String get calendarEventUpdatedToast => 'Calendar event updated.';

  @override
  String get calendarEventDeletedToast => 'Calendar event deleted.';

  @override
  String get calendarTypeLecture => 'Lecture';

  @override
  String get calendarTypeLab => 'Lab';

  @override
  String get calendarTypeExam => 'Exam';

  @override
  String get calendarTypeMeeting => 'Meeting';

  @override
  String get calendarTypeAssignment => 'Assignment';

  @override
  String get calendarTypeQuiz => 'Quiz';

  @override
  String get calendarTypeOther => 'Other';

  @override
  String get calendarAutoSyncedBadge => 'Auto-synced';

  @override
  String get calendarRecurringBadge => 'Recurring';

  @override
  String calendarCreatedByLabel(String name) {
    return 'Added by ⁦$name⁩';
  }

  @override
  String get calendarCreatedByYou => 'Added by you';

  @override
  String get calendarValidationTitleRequired => 'Title is required.';

  @override
  String get calendarValidationTitleMax =>
      'Title must not exceed ⁦256⁩ characters.';

  @override
  String get calendarValidationEndAfterStart =>
      'End date and time must be after start date and time.';

  @override
  String get calendarValidationRecurrenceRequired =>
      'Recurrence end date is required for recurring events.';

  @override
  String get calendarValidationRecurrenceAfterEnd =>
      'Recurrence end date must be after the event end date and time.';

  @override
  String get calendarErrorCannotEditAutoEvent =>
      'Auto-synced quiz and assignment events cannot be edited manually.';

  @override
  String get calendarErrorCannotDeleteAutoEvent =>
      'Auto-synced quiz and assignment events cannot be deleted manually.';

  @override
  String get calendarErrorEventDeleted =>
      'This calendar event has already been deleted.';

  @override
  String get calendarErrorEventNotFound => 'Calendar event could not be found.';

  @override
  String get calendarFilterAll => 'All';

  @override
  String get calendarFilterPersonal => 'Personal';

  @override
  String get calendarFilterCourses => 'Courses';

  @override
  String get calendarFilterAllCourses => 'All courses';

  @override
  String get calendarPersonalBadge => 'Personal';

  @override
  String get calendarOpenCourseAction => 'Open course calendar';

  @override
  String get calendarEventColorLabel => 'Color';

  @override
  String get calendarEmptyGlobalSubtitle =>
      'Tap Add Event to schedule a personal reminder or browse another day.';

  @override
  String get calendarAddPersonalTooltip => 'Add personal event';

  @override
  String get calendarFilterLabel => 'Filter';

  @override
  String get calendarClearFilters => 'Clear';

  @override
  String get classworkAssignmentsSegment => 'Assignments';

  @override
  String get classworkQuizzesSegment => 'Quizzes';

  @override
  String get classworkQuizzesComingSoonTitle => 'Quizzes Coming Soon';

  @override
  String get classworkQuizzesComingSoonBody =>
      'Timed quizzes and proctoring will appear here in the next update.';

  @override
  String get classworkEmptyTitle => 'No assignments yet';

  @override
  String get classworkEmptyInstructorSubtitle =>
      'Create an assignment with due dates, points, and attachments for your students.';

  @override
  String get classworkEmptyStudentSubtitle =>
      'Posted course assignments and deadlines will appear here.';

  @override
  String get classworkLoadErrorTitle => 'Could not load classwork';

  @override
  String get classworkNewAssignmentAction => 'New Assignment';

  @override
  String get classworkEditAssignmentTitle => 'Edit Assignment';

  @override
  String get classworkAssignmentCreatedToast => 'Assignment created.';

  @override
  String get classworkAssignmentUpdatedToast => 'Assignment updated.';

  @override
  String get classworkAssignmentDeletedToast => 'Assignment deleted.';

  @override
  String get classworkSubmittedToast => 'Assignment submitted.';

  @override
  String get classworkSubmissionDeletedToast =>
      'Submission deleted. You can now submit again.';

  @override
  String classworkDueLabel(String date) {
    return 'Due ⁦$date⁩';
  }

  @override
  String get classworkPastDueBadge => 'Past due';

  @override
  String classworkPointsBadge(String points) {
    return '⁦$points⁩ pts';
  }

  @override
  String get classworkLateAllowedBadge => 'Late allowed';

  @override
  String get classworkPlagiarismBadge => 'Plagiarism check';

  @override
  String classworkSubmissionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '⁦$count⁩ submissions',
      one: '⁦1⁩ submission',
      zero: 'No submissions',
    );
    return '$_temp0';
  }

  @override
  String classworkAttachmentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '⁦$count⁩ files',
      one: '⁦1⁩ file',
    );
    return '$_temp0';
  }

  @override
  String get classworkLoadingDetails => 'Loading details...';

  @override
  String get classworkDeleteAssignmentTitle => 'Delete Assignment?';

  @override
  String classworkDeleteAssignmentMessage(String title) {
    return 'Delete ⁦$title⁩? All linked submissions and grades for this assignment will be removed.';
  }

  @override
  String get classworkTitleLabel => 'Title';

  @override
  String get classworkTitleHint => 'e.g., Homework 1: Graph Traversal';

  @override
  String get classworkTitleRequiredError => 'Assignment title is required.';

  @override
  String classworkTitleMaxLengthError(int max) {
    return 'Title must not exceed ⁦$max⁩ characters.';
  }

  @override
  String get classworkInstructionsLabel => 'Instructions (Optional)';

  @override
  String get classworkInstructionsHint =>
      'Describe the requirements, deliverables, or rubric...';

  @override
  String classworkInstructionsMaxLengthError(int max) {
    return 'Instructions must not exceed ⁦$max⁩ characters.';
  }

  @override
  String get classworkDueDateLabel => 'Due Date';

  @override
  String get classworkDueTimeLabel => 'Due Time';

  @override
  String get classworkSelectDateHint => 'Select date';

  @override
  String get classworkDueDateFutureError =>
      'Due date and time must be in the future.';

  @override
  String get classworkPastDueEditHint =>
      'This assignment is past due. Choose a future due date and time to save changes.';

  @override
  String get classworkMaxPointsLabel => 'Max Points';

  @override
  String get classworkMaxPointsHint => '100';

  @override
  String get classworkAllowLateLabel => 'Allow Late Submission';

  @override
  String get classworkLatePenaltyDaysLabel => 'Late Window (Days)';

  @override
  String get classworkLatePenaltyPercentLabel => 'Penalty % / Day';

  @override
  String get classworkCheckPlagiarismLabel => 'Enable Plagiarism Detection';

  @override
  String get classworkPlagiarismThresholdLabel => 'Risk Threshold (%)';

  @override
  String get classworkCreateAction => 'Create Assignment';

  @override
  String get classworkCreatingAction => 'Creating...';

  @override
  String get classworkSubmittedBadge => 'Submitted';

  @override
  String get classworkLateBadge => 'Late';

  @override
  String classworkLateMinutesBadge(int minutes) {
    return 'Late (⁦$minutes⁩m)';
  }

  @override
  String get classworkMissingBadge => 'Missing';

  @override
  String get classworkPendingGradeBadge => 'Pending review';

  @override
  String classworkPublishedGrade(String score, String maxPoints) {
    return 'Grade: ⁦$score/$maxPoints⁩';
  }

  @override
  String get classworkSubmitAction => 'Submit Assignment';

  @override
  String get classworkViewSubmissionAction => 'View My Submission';

  @override
  String get classworkSubmissionsClosedHint =>
      'Submissions closed — deadline passed';

  @override
  String get classworkSubmitSheetTitle => 'Submit Assignment';

  @override
  String get classworkSubmitFilesLabel => 'Submission Files';

  @override
  String get classworkSubmitFilesRequiredError =>
      'Attach at least one file to submit.';

  @override
  String get classworkSubmitConfirmAction => 'Submit';

  @override
  String get classworkSubmittingAction => 'Submitting...';

  @override
  String get classworkLateSubmitWarning =>
      'Due date has passed. This submission will be marked as late.';

  @override
  String get classworkMySubmissionTitle => 'My Submission';

  @override
  String get classworkSubmittedOnLabel => 'Submitted on';

  @override
  String get classworkGradedAtLabel => 'Graded at';

  @override
  String get classworkSubmittedFilesLabel => 'Submitted Files';

  @override
  String get classworkDeleteSubmissionAction => 'Delete & Resubmit';

  @override
  String get classworkDeletingSubmissionAction => 'Deleting...';

  @override
  String get classworkDeleteSubmissionConfirmTitle => 'Delete Submission?';

  @override
  String get classworkDeleteSubmissionConfirmMessage =>
      'Your current submission will be removed so you can upload a new one before the deadline.';

  @override
  String get classworkErrorAssignmentDeleted =>
      'This assignment has been deleted.';

  @override
  String get classworkErrorDuplicateSubmission =>
      'You have already submitted this assignment. Delete your existing submission to resubmit.';

  @override
  String get classworkErrorSubmissionClosed =>
      'The due date has passed and late submissions are not allowed.';

  @override
  String get classworkErrorLatePeriodExpired =>
      'The late submission window for this assignment has expired.';

  @override
  String get classworkErrorSubmissionGraded =>
      'Cannot delete a submission that has already been graded.';

  @override
  String get classworkErrorDeletionNotAllowed =>
      'Submissions cannot be deleted after the deadline.';

  @override
  String get classworkPublishedBadge => 'Published';

  @override
  String get classworkLatePolicyCaption => 'Late submission allowed';

  @override
  String classworkLatePenaltyDetailCaption(int days, String percent) {
    return 'Late allowed (⁦$days⁩d window · ⁦-$percent%⁩/day)';
  }

  @override
  String classworkReviewSubmissionsAction(int count) {
    return 'Review submissions (⁦$count⁩)';
  }

  @override
  String get classworkViewSubmissionsMenuAction => 'View submissions';

  @override
  String get classworkSubmissionsTitle => 'Submissions';

  @override
  String get classworkSubmissionsSubmittedStat => 'Submitted';

  @override
  String get classworkSubmissionsGradedStat => 'Graded';

  @override
  String get classworkSubmissionsPendingStat => 'Pending';

  @override
  String get classworkSubmissionsSearchHint => 'Search student name or ID...';

  @override
  String get classworkSubmissionsFilterAll => 'All';

  @override
  String get classworkSubmissionsFilterGraded => 'Graded';

  @override
  String get classworkSubmissionsFilterPending => 'Pending';

  @override
  String get classworkSubmissionsFilterFlagged => 'Flagged';

  @override
  String get classworkSubmissionsEmptyTitle => 'No submissions yet';

  @override
  String get classworkSubmissionsEmptyMessage =>
      'Student submissions will appear here once submitted.';

  @override
  String get classworkSubmissionsNoMatchesTitle => 'No matching submissions';

  @override
  String get classworkSubmissionsNoMatchesMessage =>
      'Try clearing your search or switching filters.';

  @override
  String get classworkSubmissionsLoadErrorTitle => 'Could not load submissions';

  @override
  String classworkPreDeadlineLockBanner(String date) {
    return 'Grading is open now; publishing grades unlocks after the deadline (⁦$date⁩).';
  }

  @override
  String get classworkPublishGradesAction => 'Publish Grades';

  @override
  String get classworkPublishingGradesAction => 'Publishing...';

  @override
  String get classworkPublishConfirmTitle => 'Publish Assignment Grades?';

  @override
  String classworkPublishConfirmMessage(int graded, int pending) {
    return 'Students will see their scores in Grades.\nGraded: ⁦$graded⁩ · Pending: ⁦$pending⁩';
  }

  @override
  String get classworkGradesPublishedToast => 'Grades published.';

  @override
  String get classworkGradesAlreadyPublishedToast =>
      'Grades are already published.';

  @override
  String get classworkGradeAssignedToast => 'Grade saved.';

  @override
  String get classworkGradeAction => 'Grade';

  @override
  String get classworkEditGradeAction => 'Edit Grade';

  @override
  String get classworkSaveGradeAction => 'Save Grade';

  @override
  String get classworkSavingGradeAction => 'Saving...';

  @override
  String get classworkScoreLabel => 'Score';

  @override
  String classworkScoreHint(String maxPoints) {
    return '0 – ⁦$maxPoints⁩';
  }

  @override
  String classworkScoreRangeError(String maxPoints) {
    return 'Enter a score between ⁦0⁩ and ⁦$maxPoints⁩.';
  }

  @override
  String classworkScoreFormat(String score, String maxPoints) {
    return '⁦$score / $maxPoints⁩';
  }

  @override
  String classworkStudentIdLabel(String studentId) {
    return 'ID: ⁦$studentId⁩';
  }

  @override
  String get classworkFlaggedBadge => 'Flagged';

  @override
  String get classworkSubmissionDetailTitle => 'Submission Details';

  @override
  String get classworkNoAttachmentsLabel => 'No files attached.';

  @override
  String get classworkPlagiarismReportTitle => 'Plagiarism Report';

  @override
  String get classworkPlagiarismReportAction => 'Plagiarism';

  @override
  String get classworkRiskScoreLabel => 'Risk Score';

  @override
  String classworkRiskScoreOutOf100(String score) {
    return '⁦$score⁩ / ⁦100⁩';
  }

  @override
  String get classworkCategoryLabel => 'Category';

  @override
  String get classworkConfidenceLabel => 'Confidence';

  @override
  String classworkPercentValue(String percent) {
    return '⁦$percent%⁩';
  }

  @override
  String get classworkInstructorOverrideLabel => 'Flag as Cheated';

  @override
  String get classworkInstructorOverrideSubtitle =>
      'Manually override automatic detection verdict';

  @override
  String get classworkFlaggedAsCheatedStatus => 'Flagged as cheated';

  @override
  String get classworkNotCheatedStatus => 'Not flagged';

  @override
  String get classworkPlagiarismStatusUpdatedToast =>
      'Plagiarism status updated.';

  @override
  String get classworkReportNotReadyTitle => 'Report Not Ready Yet';

  @override
  String get classworkReportNotReadyMessage =>
      'The plagiarism analysis report is still processing or unavailable. Please check back shortly.';

  @override
  String get classworkOverallRiskLevelLabel => 'Overall Risk';

  @override
  String get classworkSubmissionTypeLabel => 'Submission Type';

  @override
  String classworkArchiveTypeLabel(int count) {
    return 'Archive (⁦$count⁩ files)';
  }

  @override
  String get classworkSingleFileTypeLabel => 'Single File';

  @override
  String classworkFilesAnalyzedSummary(int total, int flagged) {
    return '⁦$total⁩ analyzed · ⁦$flagged⁩ flagged';
  }

  @override
  String classworkMatchesFoundTitle(int count) {
    return 'Matches (⁦$count⁩)';
  }

  @override
  String get classworkNoMatchesDetected => 'No suspicious matches detected.';

  @override
  String get classworkMatchedWithLabel => 'Matched with';

  @override
  String get classworkDetectorBreakdownTitle => 'Detector Breakdown';

  @override
  String get classworkDetectorSyntax => 'Code Syntax';

  @override
  String get classworkDetectorFingerprint => 'Code Pattern';

  @override
  String get classworkDetectorSemantic => 'Code Meaning';

  @override
  String get classworkDetectorStructural => 'Code Structure';

  @override
  String get classworkVerdictSuspicious => 'Suspicious';

  @override
  String get classworkVerdictFlagged => 'Flagged';

  @override
  String get classworkVerdictClear => 'Clear';

  @override
  String get classworkRiskCritical => 'Critical';

  @override
  String get classworkRiskHigh => 'High';

  @override
  String get classworkRiskMedium => 'Medium';

  @override
  String get classworkRiskLow => 'Low';

  @override
  String get classworkRawJsonToggleLabel => 'Raw Report JSON';

  @override
  String get classworkErrorDeadlineNotPassed =>
      'Cannot grade or publish before the assignment deadline has passed.';

  @override
  String get classworkErrorScoreExceedsMax =>
      'Score exceeds the maximum points allowed for this assignment.';

  @override
  String get classworkErrorInstructorOnly =>
      'Only course creators and instructors can view student submissions.';

  @override
  String get classworkErrorGradeItemMissing =>
      'Grading configuration is missing for this assignment.';

  @override
  String get classworkNewQuizAction => 'New Quiz';

  @override
  String get classworkCreateQuizTitle => 'Create Quiz';

  @override
  String get classworkEditQuizTitle => 'Edit Quiz';

  @override
  String get classworkDeleteQuizTitle => 'Delete Quiz';

  @override
  String classworkDeleteQuizMessage(String title) {
    return 'Delete \"$title\"? This removes the quiz, all attempts, and its linked calendar event.';
  }

  @override
  String get classworkQuizCreatedToast => 'Quiz created.';

  @override
  String get classworkQuizUpdatedToast => 'Quiz updated.';

  @override
  String get classworkQuizDeletedToast => 'Quiz deleted.';

  @override
  String get classworkQuizzesLoadErrorTitle => 'Could not load quizzes';

  @override
  String get classworkQuizzesEmptyTitle => 'No quizzes yet';

  @override
  String get classworkQuizzesEmptyInstructorSubtitle =>
      'Create a quiz with multiple-choice or written questions for this course.';

  @override
  String get classworkQuizzesEmptyStudentSubtitle =>
      'Your instructor has not posted any quizzes yet.';

  @override
  String classworkQuizDurationMinutes(int minutes) {
    return '⁦$minutes⁩ min';
  }

  @override
  String classworkQuizQuestionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '⁦$count⁩ questions',
      one: '⁦1⁩ question',
    );
    return '$_temp0';
  }

  @override
  String get classworkQuizStatusUpcoming => 'Upcoming';

  @override
  String get classworkQuizStatusActive => 'Active';

  @override
  String get classworkQuizStatusEnded => 'Ended';

  @override
  String get classworkQuizStatusCompleted => 'Completed';

  @override
  String get classworkQuizTypeMcqOnly => 'Multiple choice';

  @override
  String get classworkQuizTypeWrittenOnly => 'Written';

  @override
  String get classworkQuizTypeBoth => 'Mixed';

  @override
  String get classworkQuizPolicyRandomized => 'Randomized order';

  @override
  String get classworkQuizPolicyShowAnswers => 'Shows answers after end';

  @override
  String get classworkQuizPolicyAutoGradeWritten => 'Auto-grade written';

  @override
  String get classworkQuizPolicyCameraRecorded =>
      'Anti-cheat camera (video only)';

  @override
  String get classworkQuizTitleHint => 'e.g. Midterm Exam';

  @override
  String get classworkQuizDescriptionLabel => 'Description';

  @override
  String get classworkQuizDescriptionHint =>
      'Optional instructions for students';

  @override
  String get classworkQuizStartDateLabel => 'Start Date';

  @override
  String get classworkQuizStartTimeLabel => 'Start Time';

  @override
  String get classworkQuizStartPastError => 'Start time must be in the future.';

  @override
  String get classworkQuizDurationLabel => 'Duration (minutes)';

  @override
  String get classworkQuizDurationHint => '30';

  @override
  String get classworkQuizDurationRequiredError =>
      'Enter a duration greater than ⁦0⁩ minutes.';

  @override
  String get classworkQuizSettingsTitle => 'Quiz Settings';

  @override
  String get classworkQuizRandomizeLabel => 'Randomize Question Order';

  @override
  String get classworkQuizShowAnswersLabel =>
      'Show Correct Answers After Quiz Ends';

  @override
  String get classworkQuizAutoGradeWrittenLabel =>
      'Auto-Grade Written Questions';

  @override
  String get classworkQuizCheatDetectionLabel =>
      'Anti-Cheat Camera Recording (Video Only)';

  @override
  String get classworkQuizCheatDetectionHelper =>
      'Records students\' front cameras (video only, no audio) during the quiz to detect cheating.';

  @override
  String get classworkQuizCheatConfirmTitle =>
      'Enable Anti-Cheat Camera Recording?';

  @override
  String get classworkQuizCheatConfirmMessage =>
      'This records students\' front cameras (video only, no audio) to detect cheating and automatically ends the quiz if they leave the screen or app.\n\nOnly enable this for important exams, and be sure to notify students in advance.';

  @override
  String get classworkQuizCheatConfirmAction => 'Enable Recording';

  @override
  String get classworkQuizCheatDetectionEndedNote =>
      'Cannot enable camera recording after the quiz end time has passed.';

  @override
  String classworkQuizQuestionsSectionTitle(int count) {
    return 'Questions (⁦$count⁩)';
  }

  @override
  String classworkQuizTotalPointsSummary(String points) {
    return 'Total: ⁦$points pts⁩';
  }

  @override
  String get classworkQuizAddQuestionAction => 'Add Question';

  @override
  String classworkQuizQuestionNumberLabel(int number) {
    return 'Question ⁦$number⁩';
  }

  @override
  String get classworkQuizQuestionTypeMcq => 'MCQ';

  @override
  String get classworkQuizQuestionTypeWritten => 'Written';

  @override
  String get classworkQuizQuestionTextLabel => 'Question Text';

  @override
  String get classworkQuizQuestionTextHint => 'Enter the question prompt...';

  @override
  String get classworkQuizQuestionTextRequiredError =>
      'Question text is required.';

  @override
  String get classworkQuizQuestionPointsLabel => 'Points';

  @override
  String get classworkQuizQuestionPointsError =>
      'Points must be greater than ⁦0⁩.';

  @override
  String classworkQuizOptionLabel(int number) {
    return 'Option ⁦$number⁩';
  }

  @override
  String get classworkQuizOptionRequiredError => 'Option text is required.';

  @override
  String get classworkQuizAddOptionAction => 'Add Option';

  @override
  String get classworkQuizExpectedAnswerLabel => 'Expected Answer (Optional)';

  @override
  String get classworkQuizExpectedAnswerHint =>
      'Optional reference answer for grading';

  @override
  String get classworkQuizAttachImageAction => 'Attach Image';

  @override
  String get classworkQuizReplaceImageAction => 'Replace Image';

  @override
  String get classworkQuizExistingImageLabel => 'Current question image';

  @override
  String get classworkQuizAtLeastOneQuestionError =>
      'Add at least one question.';

  @override
  String get classworkQuizMcqMinOptionsError =>
      'Each multiple-choice question needs at least ⁦2⁩ options.';

  @override
  String get classworkQuizMcqCorrectOptionError =>
      'Select the correct option for each multiple-choice question.';

  @override
  String get classworkQuizErrorCheatDetectionChange =>
      'Cannot enable camera recording after the quiz end time has passed.';

  @override
  String get classworkQuizErrorNotActive =>
      'This quiz is not currently active.';

  @override
  String get classworkQuizErrorDeleted => 'This quiz has been deleted.';

  @override
  String get classworkQuizErrorInstructorOnly =>
      'Only course creators and instructors can manage quizzes.';

  @override
  String get classworkQuizStartAction => 'Start Quiz';

  @override
  String get classworkQuizViewAnswersAction => 'View Answers';

  @override
  String get classworkQuizAnswersNotEnabled =>
      'Correct answers are not enabled for this quiz.';

  @override
  String get classworkQuizProctoringConsentTitle =>
      'Anti-Cheat Camera Recording Required';

  @override
  String get classworkQuizProctoringConsentSubtitle =>
      'Review these rules before the quiz opens:';

  @override
  String get classworkQuizConsentBulletVideoOnly =>
      'Your front camera records video only (no audio or microphone) throughout the quiz.';

  @override
  String get classworkQuizConsentBulletUpload =>
      'The video is uploaded on submit for automated anti-cheat checks; flagged clips may be reviewed by your instructor.';

  @override
  String get classworkQuizConsentBulletLeaveScreen =>
      'Leaving the app, switching screens, or locking your device terminates the quiz session immediately.';

  @override
  String get classworkQuizConsentConfirmAction =>
      'I Understand — Allow Camera & Start';

  @override
  String get classworkQuizProctoringPreparing =>
      'Preparing video-only camera monitor...';

  @override
  String get classworkQuizRecordingPillLabel => 'REC · Video Only';

  @override
  String get classworkQuizCameraPermissionDenied =>
      'Camera permission was denied. Enable camera access to take this proctored quiz.';

  @override
  String get classworkQuizCameraInitFailed =>
      'Unable to initialize the camera for proctoring. Try again on a device with a working camera.';

  @override
  String classworkQuizTimeRemainingLabel(String time) {
    return 'Time left ⁦$time⁩';
  }

  @override
  String classworkQuizEndsAtLabel(String time) {
    return 'Ends ⁦$time⁩';
  }

  @override
  String classworkQuizAnsweredProgress(int answered, int total) {
    return '⁦$answered⁩ / ⁦$total⁩ answered';
  }

  @override
  String get classworkQuizLeaveConfirmTitle => 'Leave Active Quiz?';

  @override
  String get classworkQuizLeaveConfirmMessage =>
      'Your answers have not been submitted yet. Leaving now will discard your in-progress session.';

  @override
  String get classworkQuizLeaveConfirmAction => 'Leave Quiz';

  @override
  String get classworkQuizSubmitAction => 'Submit Quiz';

  @override
  String get classworkQuizSubmittingStatus => 'Submitting your quiz...';

  @override
  String get classworkQuizAutoSubmittingStatus =>
      'Time is up! Submitting your answers...';

  @override
  String get classworkQuizSubmittedTitle => 'Quiz Submitted';

  @override
  String get classworkQuizSubmittedMessage =>
      'Your responses have been recorded cleanly.';

  @override
  String get classworkQuizAutoSubmittedMessage =>
      'Time expired and your answered questions were submitted automatically.';

  @override
  String get classworkQuizTimeExpiredEmptyTitle => 'Time Expired';

  @override
  String get classworkQuizTimeExpiredEmptyMessage =>
      'Time ran out with no answered questions, so nothing was submitted.';

  @override
  String get classworkQuizAnswerRequiredToast =>
      'Answer at least one question before submitting.';

  @override
  String get classworkQuizTerminatedTitle => 'Session Terminated';

  @override
  String get classworkQuizTerminatedMessage =>
      'You left the quiz screen or backgrounded the app during a proctored session. No answers were submitted.';

  @override
  String get classworkQuizReturnToClasswork => 'Back to Classwork';

  @override
  String get classworkQuizErrorEnded => 'This quiz has already ended.';

  @override
  String get classworkQuizErrorNotLaunched => 'This quiz has not started yet.';

  @override
  String get classworkQuizErrorAlreadySubmitted =>
      'You have already submitted this quiz.';

  @override
  String get classworkQuizErrorNotAvailable =>
      'This quiz is not available yet.';

  @override
  String get classworkQuizAnswerReviewTitle => 'Correct Answers';

  @override
  String get classworkQuizCorrectOptionBadge => 'Correct answer';

  @override
  String get classworkQuizReferenceAnswerLabel => 'Reference answer';

  @override
  String get classworkQuizNoReferenceAnswer => 'No reference answer provided.';

  @override
  String get classworkQuizTextAnswerHint => 'Type your answer here...';

  @override
  String get classworkQuizSubmissionsTitle => 'Quiz Submissions';

  @override
  String get classworkQuizPublishConfirmTitle => 'Publish Quiz Grades?';

  @override
  String get classworkQuizProctoringAction => 'Proctoring';

  @override
  String get classworkQuizCheatingReportTitle => 'Proctoring Report';

  @override
  String get classworkQuizReportNotReadyMessage =>
      'The AI proctoring analysis is still processing or unavailable for this submission.';

  @override
  String get classworkQuizTotalScoreLabel => 'Total Score';

  @override
  String get classworkQuizOverallScoreLabel => 'Overall Score Override';

  @override
  String get classworkQuizSaveAnswerScoreAction => 'Save';

  @override
  String get classworkQuizAnswerGradeSavedToast => 'Answer score saved.';

  @override
  String get classworkQuizOverallGradeSavedToast => 'Overall score saved.';

  @override
  String get classworkQuizStudentAnswerLabel => 'Student\'s Answer';

  @override
  String get classworkQuizChosenAnswerBadge => 'Student\'s choice';

  @override
  String get classworkQuizNoAnswerProvided => 'No answer provided.';

  @override
  String get classworkQuizMcqSectionTitle => 'Multiple Choice';

  @override
  String get classworkQuizWrittenSectionTitle => 'Written Questions';

  @override
  String get classworkQuizSuspiciousBehaviorTitle => 'Suspicious Behavior';

  @override
  String get classworkQuizNoSuspiciousBehavior =>
      'No suspicious behavior detected.';

  @override
  String get classworkQuizDetectedObjectsTitle => 'Detected Objects';

  @override
  String get classworkQuizNoDetectedObjects =>
      'No prohibited objects detected.';

  @override
  String get classworkQuizViolationCapturesTitle => 'Violation Captures';

  @override
  String get classworkQuizNoViolationCaptures =>
      'No violation screenshots captured.';

  @override
  String get classworkQuizCaptureLoadFailed => 'Failed to load capture';

  @override
  String get classworkQuizAnalysisSummaryTitle => 'Analysis Summary';

  @override
  String classworkQuizViolationsTimelineTitle(int count) {
    return 'Detected Events (⁦$count⁩)';
  }

  @override
  String get classworkQuizFramesProcessedLabel => 'Frames processed';

  @override
  String get classworkQuizTotalViolationsLabel => 'Total violations';

  @override
  String classworkQuizOccurrencesCount(int count) {
    return '⁦$count⁩×';
  }

  @override
  String get classworkQuizErrorScoreExceedsPoints =>
      'Score exceeds the maximum points for this question.';

  @override
  String get classworkQuizErrorScoreExceedsTotal =>
      'Score exceeds the total points for this quiz.';

  @override
  String get classworkQuizErrorGradeItemMissing =>
      'Grading configuration is missing for this quiz.';

  @override
  String get classworkQuizErrorHasSubmissions =>
      'Cannot change questions, total points, or proctoring settings after students have submitted.';

  @override
  String get classworkQuizErrorAlreadyPublished =>
      'Cannot modify a quiz whose grades have already been published.';

  @override
  String get classworkQuizPendingStatusBadge => 'Pending';

  @override
  String get classworkQuizGradedStatusBadge => 'Graded';

  @override
  String get gradesLoadErrorTitle => 'Couldn\'t load grades';

  @override
  String get gradesEmptyStudentTitle => 'No published grades yet';

  @override
  String get gradesEmptyStudentSubtitle =>
      'Your grades will appear here once your instructor publishes assignments, quizzes, or attendance.';

  @override
  String get gradesEmptyInstructorTitle => 'No grade items yet';

  @override
  String get gradesEmptyInstructorSubtitle =>
      'Published assignments, quizzes, and attendance appear here automatically, or you can import external grades from Excel.';

  @override
  String get gradesEmptyStudentsTitle => 'No enrolled students yet';

  @override
  String get gradesEmptyStudentsSubtitle =>
      'Enrolled students will appear here once they join this course.';

  @override
  String get gradesNoSearchResultsTitle => 'No matching students';

  @override
  String get gradesNoSearchResultsSubtitle =>
      'Try searching by student name or course ID.';

  @override
  String get gradesSearchHint => 'Search students by name or ID...';

  @override
  String get gradesViewByStudent => 'By Student';

  @override
  String get gradesViewByItem => 'By Item';

  @override
  String get gradesTypeAssignment => 'Assignment';

  @override
  String get gradesTypeQuiz => 'Quiz';

  @override
  String get gradesTypeAttendance => 'Attendance';

  @override
  String get gradesTypeExternal => 'External';

  @override
  String get gradesOverallSummaryTitle => 'Overall Grade';

  @override
  String gradesGradedProgressLabel(int graded, int total) {
    return '⁦$graded⁩ of ⁦$total⁩ graded';
  }

  @override
  String gradesScoreRatio(String score, String total) {
    return '⁦$score⁩ / ⁦$total⁩';
  }

  @override
  String gradesPercentageValue(String percent) {
    return '⁦$percent⁩%';
  }

  @override
  String gradesPointsSuffix(String points) {
    return '⁦$points⁩ pts';
  }

  @override
  String get gradesNotGradedLabel => 'Not graded';

  @override
  String gradesClassAverageLabel(String score, String total) {
    return 'Avg ⁦$score⁩ / ⁦$total⁩';
  }

  @override
  String get gradesExportExcelAction => 'Export (.xlsx)';

  @override
  String get gradesExportSuccessToast => 'Gradebook exported successfully.';

  @override
  String get gradesExportEmptyError => 'Unable to export gradebook file.';

  @override
  String get gradesImportExternalAction => 'Import External Grades';

  @override
  String get gradesImportSheetTitle => 'Import External Grades (.xlsx)';

  @override
  String get gradesImportGuideTitle => 'Excel format requirements';

  @override
  String get gradesImportGuideCol1 =>
      'Column 1: Student ID in Course (must match enrolled students).';

  @override
  String get gradesImportGuideCol2 =>
      'Columns 2+: Grade columns (row 1 header = item name, cells = numeric scores).';

  @override
  String get gradesImportGuideMax =>
      'Total points are automatically set from the highest score in each column.';

  @override
  String get gradesImportPickFileAction => 'Choose .xlsx File';

  @override
  String get gradesImportChangeFileAction => 'Change File';

  @override
  String get gradesImportSubmitAction => 'Import Grades';

  @override
  String get gradesImportSuccessToast => 'External grades imported.';

  @override
  String get gradesEditScoreSheetTitle => 'Edit Grade';

  @override
  String gradesScoreFieldLabel(String maxPoints) {
    return 'Score (0 – ⁦$maxPoints⁩)';
  }

  @override
  String get gradesSaveScoreAction => 'Save Grade';

  @override
  String get gradesScoreSavedToast => 'Grade updated.';

  @override
  String get gradesEditTotalPointsAction => 'Edit Total Points';

  @override
  String get gradesTotalPointsFieldLabel => 'Total Points';

  @override
  String get gradesTotalPointsRescaleNote =>
      'Existing student scores for this item will be scaled proportionally to match the new total points.';

  @override
  String get gradesSaveTotalPointsAction => 'Update Total Points';

  @override
  String get gradesTotalPointsUpdatedToast => 'Total points updated.';

  @override
  String get gradesReorderAction => 'Reorder Columns';

  @override
  String get gradesReorderSheetTitle => 'Reorder Grade Items';

  @override
  String get gradesReorderHint =>
      'Drag items or use the arrows to arrange the order shown in the gradebook.';

  @override
  String get gradesSaveOrderAction => 'Save Order';

  @override
  String get gradesReorderedToast => 'Grade items reordered.';

  @override
  String get gradesErrorInstructorOnly =>
      'Only course instructors can manage grades.';

  @override
  String get gradesErrorItemNotFound =>
      'This grade item is no longer available.';

  @override
  String get gradesErrorScoreExceedsTotal =>
      'Score cannot exceed the item\'s total points.';

  @override
  String get gradesErrorStudentNotEnrolled =>
      'This student is no longer enrolled in the course.';

  @override
  String get gradesErrorDuplicateOrder =>
      'Duplicate grade items were found in the reorder list.';

  @override
  String get gradesErrorItemNotInCourse =>
      'One or more grade items do not belong to this course.';

  @override
  String get gradesErrorInvalidExcel =>
      'The Excel file must include a header row, at least one data row, and at least two columns.';

  @override
  String get gradesErrorStudentNotFound =>
      'A student ID in the Excel file was not found in this course.';

  @override
  String get gradesErrorInvalidScore =>
      'One or more score cells in the Excel file contain invalid numbers.';

  @override
  String get gradesErrorNegativeScore =>
      'Scores in the Excel file cannot be negative.';

  @override
  String get notificationsMarkAllRead => 'Mark all read';

  @override
  String get notificationsEmptyTitle => 'No notifications yet';

  @override
  String get notificationsEmptySubtitle =>
      'Updates about your courses, deadlines, and grades will appear here.';

  @override
  String get notificationsLoadErrorTitle => 'Couldn\'t load notifications';

  @override
  String get notificationsLoadMoreAction => 'Load more';

  @override
  String get notificationsAllCaughtUp => 'You\'re all caught up';

  @override
  String get notificationsMarkedAllReadToast =>
      'All notifications marked as read.';

  @override
  String get notificationsSystemBadge => 'System Announcement';

  @override
  String notificationsUnreadSemantics(int count) {
    return '⁦$count⁩ unread notifications';
  }

  @override
  String notificationsCourseTag(String courseName) {
    return '⁦$courseName⁩';
  }

  @override
  String get courseArchiveAction => 'Archive Course';

  @override
  String get courseUnarchiveAction => 'Unarchive Course';

  @override
  String get courseArchiveConfirmTitle => 'Archive Course?';

  @override
  String courseArchiveConfirmMessage(String courseName) {
    return 'Are you sure you want to archive \"⁦$courseName⁩\"? It will move to Archived Courses in read-only mode and can be restored anytime.';
  }

  @override
  String get courseUnarchiveConfirmTitle => 'Unarchive Course?';

  @override
  String courseUnarchiveConfirmMessage(String courseName) {
    return 'Restore \"⁦$courseName⁩\" back to Active Courses?';
  }

  @override
  String get courseArchivedSuccessToast => 'Course archived successfully.';

  @override
  String get courseUnarchivedSuccessToast =>
      'Course restored to active courses.';

  @override
  String get courseArchiveCreatorOnlyError =>
      'Only the course creator can archive or unarchive this course.';

  @override
  String get courseAlreadyArchivedError => 'This course is already archived.';

  @override
  String get courseAlreadyActiveError => 'This course is already active.';

  @override
  String get allowDownloadsLabel => 'Allow File Downloads';

  @override
  String get allowDownloadsSubtitle =>
      'Allow enrolled students to save course files directly to their device';

  @override
  String get courseDownloadsStatusLabel => 'File Downloads';

  @override
  String get courseDownloadsAllowed => 'Allowed';

  @override
  String get courseDownloadsRestricted => 'Restricted';

  @override
  String get restrictToSingleDeviceLabel => 'Single-Device Lock';

  @override
  String get restrictToSingleDeviceSubtitle =>
      'Bind each student to the first device they use to access this course';

  @override
  String get courseSingleDeviceLockLabel => 'Single-Device Lock';

  @override
  String get courseSingleDeviceLockEnabled => 'Enabled';

  @override
  String get courseSingleDeviceLockDisabled => 'Disabled';

  @override
  String peopleBoundDeviceLabel(String device) {
    return 'Bound device: ⁦$device⁩';
  }

  @override
  String get peopleBoundDeviceUnknown => 'Registered Device';

  @override
  String get peopleResetDeviceAction => 'Reset Device';

  @override
  String get peopleResetDeviceConfirmTitle => 'Reset Bound Device?';

  @override
  String peopleResetDeviceConfirmMessage(String name) {
    return 'Clear the registered device for ⁦$name⁩? Their next accessed device will be bound automatically.';
  }

  @override
  String get peopleResetDeviceSuccessToast =>
      'Student bound device reset successfully.';

  @override
  String get peopleNotAStudentError =>
      'Single-device binding only applies to students.';

  @override
  String get contentIsDownloadableLabel => 'Allow Device Download';

  @override
  String get contentIsDownloadableSubtitle =>
      'Allow students to save a copy of this file to their device';

  @override
  String get contentIsScreenProtectedLabel => 'Screen Protection';

  @override
  String get contentIsScreenProtectedSubtitle =>
      'Require protected Greyboard app and block screen capture on mobile';

  @override
  String get contentEditRestrictionsAction => 'Edit Restrictions';

  @override
  String get contentEditRestrictionsTitle => 'File Restrictions';

  @override
  String get contentRestrictionsUpdatedToast =>
      'File restrictions updated successfully.';

  @override
  String get contentSaveToDeviceAction => 'Save to Device';

  @override
  String get contentSavedToDeviceToast => 'File saved to device.';

  @override
  String get contentSaveToDeviceFailedError =>
      'Unable to save file to device. Please try again.';

  @override
  String get contentScreenProtectedBadge => 'Protected';

  @override
  String get contentDownloadDisabledBadge => 'View Only';

  @override
  String get deviceLockedError =>
      'Access denied: this course is locked to another registered device. Open it from that device or ask your instructor to reset your bound device.';

  @override
  String get deviceIdRequiredError =>
      'Device identification is required for this single-device course. Please update or restart Greyboard and try again.';

  @override
  String get downloadDisabledError =>
      'Downloading this file has been disabled by the instructor. You can only view it inside Greyboard.';

  @override
  String get protectedClientRequiredError =>
      'This content is protected against screen capture and can only be opened in the Greyboard Mobile or Desktop app.';

  @override
  String get courseTabLiveSessions => 'Live Sessions';

  @override
  String get liveSessionStatusLive => 'LIVE';

  @override
  String get liveSessionStatusScheduled => 'Scheduled';

  @override
  String get liveSessionStatusEnded => 'Ended';

  @override
  String get liveSessionStrictProtectedBadge => 'Strict Anti-Recording';

  @override
  String get liveSessionWatermarkBadge => 'Watermarked';

  @override
  String get liveSessionModeratorBadge => 'Instructor';

  @override
  String get liveSessionCaptureProtectedBadge => 'Capture Protected';

  @override
  String get liveSessionJoinRoomAction => 'Join Room';

  @override
  String get liveSessionStartAndJoinAction => 'Start & Join';

  @override
  String get liveSessionJoinAction => 'Join Session';

  @override
  String get liveSessionStartAction => 'Start';

  @override
  String get liveSessionEndAction => 'End';

  @override
  String liveSessionAlertsCountAction(int count) {
    return 'Alerts (⁦$count⁩)';
  }

  @override
  String liveSessionStartedAtLabel(String time) {
    return 'Started ⁦$time⁩';
  }

  @override
  String liveSessionScheduledAtLabel(String time) {
    return 'Scheduled ⁦$time⁩';
  }

  @override
  String liveSessionEndedAtLabel(String time) {
    return 'Ended ⁦$time⁩';
  }

  @override
  String get liveSessionCreateTitle => 'New Live Session';

  @override
  String get liveSessionCreatedToast => 'Live session created successfully.';

  @override
  String get liveSessionStartedToast => 'Live session started.';

  @override
  String get liveSessionEndedToast => 'Live session ended.';

  @override
  String get liveSessionDeletedToast => 'Live session deleted.';

  @override
  String get liveSessionTitleLabel => 'Session Title';

  @override
  String get liveSessionTitleHint => 'e.g., Week 5 Live Lecture';

  @override
  String get liveSessionTitleRequiredError => 'Session title is required.';

  @override
  String liveSessionTitleMaxLengthError(int max) {
    return 'Session title cannot exceed ⁦$max⁩ characters.';
  }

  @override
  String get liveSessionDescriptionLabel => 'Description (Optional)';

  @override
  String get liveSessionDescriptionHint => 'Topics covered in this session...';

  @override
  String get liveSessionStartImmediatelyLabel => 'Start session immediately';

  @override
  String get liveSessionStartImmediatelySubtitle =>
      'Students can join right away once created.';

  @override
  String get liveSessionScheduledDateLabel => 'Date';

  @override
  String get liveSessionScheduledTimeLabel => 'Time';

  @override
  String get liveSessionEnableWatermarkLabel => 'Moving student watermark';

  @override
  String get liveSessionEnableWatermarkSubtitle =>
      'Overlays student name, ID, email, and live timestamp over the classroom.';

  @override
  String get liveSessionStrictProtectedLabel => 'Strict anti-recording mode';

  @override
  String get liveSessionStrictProtectedSubtitle =>
      'Requires protected Greyboard Desktop or Mobile app and blocks screen capture.';

  @override
  String get liveSessionCreateSubmitAction => 'Create Live Session';

  @override
  String get liveSessionEndConfirmTitle => 'End Live Session?';

  @override
  String liveSessionEndConfirmMessage(String title) {
    return 'End \"⁦$title⁩\" for all participants? Students will no longer be able to join.';
  }

  @override
  String get liveSessionDeleteConfirmTitle => 'Delete Live Session?';

  @override
  String liveSessionDeleteConfirmMessage(String title) {
    return 'Delete \"⁦$title⁩\" permanently? Recorded violation alerts for this session will also be removed from view.';
  }

  @override
  String get liveSessionViolationsSheetTitle => 'Security Violations';

  @override
  String get liveSessionViolationsLoading => 'Loading security alerts...';

  @override
  String get liveSessionViolationsLoadErrorTitle => 'Could not load violations';

  @override
  String get liveSessionViolationsEmptyTitle => 'No Security Violations';

  @override
  String get liveSessionViolationsEmptyMessage =>
      'No screen capture or client security violations have been detected in this session.';

  @override
  String liveSessionViolationStudentId(String studentId) {
    return 'Student ID: ⁦$studentId⁩';
  }

  @override
  String get liveSessionViolationTypeScreenRecorder =>
      'Screen Recorder Detected';

  @override
  String get liveSessionViolationTypeWatermarkTampered => 'Watermark Tampered';

  @override
  String get liveSessionViolationTypeVirtualCamera => 'Virtual Camera Detected';

  @override
  String get liveSessionViolationTypeScreenCapture => 'Screen Capture Attempt';

  @override
  String get liveSessionViolationTypeDevTools => 'Developer Tools Opened';

  @override
  String get liveSessionViolationTypeUnauthorizedClient =>
      'Unauthorized Client';

  @override
  String get liveSessionsLoadErrorTitle => 'Could not load live sessions';

  @override
  String get liveSessionsEmptyTitle => 'No Live Sessions Yet';

  @override
  String get liveSessionsArchivedEmptyMessage =>
      'No live sessions were recorded in this archived course.';

  @override
  String get liveSessionsEmptyInstructorMessage =>
      'Create a live classroom session with optional watermark and anti-capture protection.';

  @override
  String get liveSessionsEmptyStudentMessage =>
      'Your instructor has not started or scheduled any live sessions yet.';

  @override
  String get liveSessionsArchivedReadOnlyNotice =>
      'This course is archived. Live sessions are read-only.';

  @override
  String get liveSessionConnectingMessage => 'Connecting to live classroom...';

  @override
  String get liveSessionPermissionsRequiredTitle =>
      'Camera & Microphone Required';

  @override
  String get liveSessionPermissionsRequiredMessage =>
      'Allow camera and microphone access to join the live session.';

  @override
  String get liveSessionCaptureViolationTitle =>
      'Session Disconnected — Screen Capture Detected';

  @override
  String get liveSessionCaptureViolationMessage =>
      'Screen recording or display mirroring was detected while Strict Anti-Recording Mode is enabled. Your instructor has been notified.';

  @override
  String get liveSessionRejoinAction => 'Rejoin Session';

  @override
  String get liveSessionReturnAction => 'Return to Live Sessions';

  @override
  String get liveSessionJoinErrorTitle => 'Cannot Join Live Session';

  @override
  String get liveSessionLeftTitle => 'Session Closed';

  @override
  String get liveSessionLeftMessage => 'You have left the live classroom.';

  @override
  String get liveSessionLeaveConfirmTitle => 'Leave Live Session?';

  @override
  String get liveSessionLeaveConfirmMessage =>
      'Disconnect from this live classroom and return to the course?';

  @override
  String get liveSessionLeaveConfirmAction => 'Leave Session';

  @override
  String get liveSessionToggleParticipantsStripTooltip =>
      'Toggle participants strip';

  @override
  String get liveSessionToggleTileViewTooltip => 'Toggle tile view';

  @override
  String get liveSessionErrorInstructorOnly =>
      'Only the course creator or instructors can manage live sessions.';

  @override
  String get liveSessionErrorNotFound =>
      'This live session could not be found.';

  @override
  String get liveSessionErrorEnded => 'This live session has already ended.';

  @override
  String get liveSessionErrorNotLive =>
      'This live session has not started yet. Please wait for your instructor.';
}
