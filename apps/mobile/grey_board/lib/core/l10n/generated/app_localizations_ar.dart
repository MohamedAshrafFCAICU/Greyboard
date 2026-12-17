// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'جرايبورد';

  @override
  String get ok => 'حسناً';

  @override
  String get cancel => 'إلغاء';

  @override
  String get save => 'حفظ';

  @override
  String get delete => 'حذف';

  @override
  String get confirm => 'تأكيد';

  @override
  String get discard => 'تجاهل';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get close => 'إغلاق';

  @override
  String get searchHint => 'بحث...';

  @override
  String get backButtonTooltip => 'رجوع';

  @override
  String get languageToggleTooltip => 'تغيير اللغة';

  @override
  String get language => 'اللغة';

  @override
  String get selectLanguage => 'اختر اللغة';

  @override
  String get appearance => 'المظهر';

  @override
  String get appearanceAndLanguage => 'المظهر واللغة';

  @override
  String get themeMode => 'وضع المظهر';

  @override
  String get themeSystem => 'تلقائي (النظام)';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDarkOled => 'أسود OLED';

  @override
  String get signaturePalettes => 'السمات المميزة';

  @override
  String get themeObsidianPlum => 'برقوقي داكن';

  @override
  String get themeObsidianPlumDesc => 'أسطح داكنة بلون البرقوق مع تباين هادئ';

  @override
  String get themeWarmEspresso => 'إسبريسو دافئ';

  @override
  String get themeWarmEspressoDesc => 'درجات قهوة دافئة مع لمسات رملية ناعمة';

  @override
  String get themeMidnightNordic => 'منتصف الليل الشمالي';

  @override
  String get themeMidnightNordicDesc =>
      'أزرق ليلي عميق مع إبرازات رمادية واضحة';

  @override
  String get themeLightTooltip => 'التبديل إلى الوضع الفاتح';

  @override
  String get themeDarkOledTooltip => 'التبديل إلى الوضع الداكن OLED';

  @override
  String get expandNavBar => 'توسيع شريط التنقل';

  @override
  String get minimizeNavBar => 'تصغير شريط التنقل';

  @override
  String get collapsibleSectionExpandedSemantic => 'مفتوح';

  @override
  String get collapsibleSectionCollapsedSemantic => 'مطوي';

  @override
  String get emptyDataTitle => 'لا توجد بيانات بعد';

  @override
  String get emptyDataMessage => 'ستظهر العناصر هنا بمجرد توفرها.';

  @override
  String get networkError =>
      'تعذر الاتصال بالخادم. يرجى التحقق من اتصالك بالإنترنت.';

  @override
  String get serverError => 'حدث خطأ في الخادم. يرجى المحاولة لاحقاً.';

  @override
  String get serviceUnavailableError =>
      'الخادم غير متاح مؤقتاً. يرجى المحاولة بعد قليل.';

  @override
  String get rateLimitError =>
      'طلبات كثيرة جداً. يرجى الانتظار قليلاً ثم المحاولة.';

  @override
  String get loginRateLimitError =>
      'محاولات تسجيل دخول كثيرة جداً. يرجى الانتظار دقيقة ثم المحاولة.';

  @override
  String get invalidCredentialsError =>
      'اسم المستخدم أو كلمة المرور غير صحيحة. يرجى المحاولة مرة أخرى.';

  @override
  String get forbiddenError => 'ليس لديك صلاحية لتنفيذ هذا الإجراء.';

  @override
  String get notFoundError => 'المورد المطلوب غير موجود.';

  @override
  String get conflictError => 'يتعارض هذا الإجراء مع الحالة الحالية.';

  @override
  String get badRequestError =>
      'طلب غير صالح. يرجى التحقق من المدخلات والمحاولة مرة أخرى.';

  @override
  String get validationErrorFallback =>
      'يرجى مراجعة الحقول الموضحة والمحاولة مرة أخرى.';

  @override
  String get sessionExpiredError =>
      'انتهت صلاحية الجلسة. يرجى تسجيل الدخول مرة أخرى.';

  @override
  String get accountLockedError => 'تم قفل حسابك مؤقتاً. يرجى المحاولة لاحقاً.';

  @override
  String get accountInactiveError => 'حسابك غير مفعّل. يرجى التواصل مع الدعم.';

  @override
  String get unexpectedError => 'حدث خطأ غير متوقع. يرجى المحاولة مرة أخرى.';

  @override
  String get validationNumberRequired => 'هذا الرقم مطلوب';

  @override
  String get validationInvalidNumber => 'يرجى إدخال رقم صحيح';

  @override
  String validationGreaterThanValue(String value) {
    return 'يجب أن يكون أكبر من $value';
  }

  @override
  String validationMinValue(String value) {
    return 'يجب أن يكون على الأقل $value';
  }

  @override
  String validationLessThanValue(String value) {
    return 'يجب أن يكون أقل من $value';
  }

  @override
  String validationMaxValue(String value) {
    return 'لا يمكن أن يتجاوز $value';
  }

  @override
  String get biometricLockTitle => 'قفل التطبيق بالبصمة';

  @override
  String get biometricLockDescription =>
      'طلب بصمة الوجه أو الإصبع أو رمز الجهاز عند فتح التطبيق.';

  @override
  String get biometricNotSupported =>
      'المصادقة البيومترية غير مدعومة على هذا الجهاز.';

  @override
  String get biometricUnsupportedMessage =>
      'الأجهزة البيومترية غير متاحة على هذا الجهاز.';

  @override
  String get biometricPromptReason => 'قم بالمصادقة للمتابعة';

  @override
  String get biometricEnrollmentRequiredMessage =>
      'يرجى إعداد البصمة أو رمز قفل الجهاز من إعدادات النظام أولاً.';

  @override
  String get biometricAuthFailedMessage =>
      'فشلت المصادقة. يرجى المحاولة مرة أخرى.';

  @override
  String get unlockAppPrompt => 'افتح قفل التطبيق للمتابعة';

  @override
  String get unlockWithBiometrics => 'فتح القفل بالبصمة';

  @override
  String get appLockedTitle => 'التطبيق مقفل';

  @override
  String get appLockedSubtitle => 'تحقق من هويتك للمتابعة.';

  @override
  String get accountReSignInUnlock => 'تسجيل الدخول بحساب آخر';

  @override
  String get signInWithAccountTitle => 'تسجيل الخروج وتسجيل الدخول؟';

  @override
  String get signInWithAccountConfirmMessage =>
      'سيؤدي هذا إلى مسح الجلسة المحلية الحالية والانتقال إلى شاشة الدخول.';

  @override
  String get signOutAndSignIn => 'تسجيل الخروج';

  @override
  String get statusActive => 'مفعّل';

  @override
  String get statusOff => 'متوقف';

  @override
  String get statusUnavailable => 'غير متاح';

  @override
  String get notifications => 'الإشعارات';

  @override
  String get notificationsDescription => 'استلام التنبيهات والتحديثات المهمة.';

  @override
  String get notificationsPermissionDeniedTitle => 'الإشعارات معطلة';

  @override
  String get notificationsPermissionDeniedMessage =>
      'يرجى تفعيل الإشعارات من إعدادات الجهاز لاستلام التحديثات.';

  @override
  String get notificationsOpenSettingsAction => 'فتح الإعدادات';

  @override
  String get login => 'تسجيل الدخول';

  @override
  String get profileExclusive => 'مميزة';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get sidebarMenuTooltip => 'فتح القائمة';

  @override
  String get offline => 'غير متصل';

  @override
  String get search => 'بحث';

  @override
  String get loading => 'جاري التحميل...';

  @override
  String get navCourses => 'المقررات';

  @override
  String get navArchived => 'المؤرشفة';

  @override
  String get navCalendar => 'التقويم';

  @override
  String get navProfile => 'الملف الشخصي';

  @override
  String get navAdmin => 'الإدارة';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get logoutConfirmTitle => 'تسجيل الخروج؟';

  @override
  String get logoutConfirmMessage =>
      'سيؤدي هذا إلى إنهاء جلستك الحالية ومسح البيانات المحلية غير المتصلة من هذا الجهاز.';

  @override
  String get adminShellTitle => 'إدارة جرايبورد';

  @override
  String get adminShellSubtitle => 'إدارة النظام';

  @override
  String get adminPlaceholderTitle => 'مساحة عمل المشرف';

  @override
  String get adminPlaceholderSubtitle =>
      'سيتم بناء التحليلات وجلسات المستخدمين وإدارة المقررات وسجلات النشاط وإعلانات النظام في الميزة الخامسة من المرحلة الثانية.';

  @override
  String get coursesPlaceholderTitle => 'مقرراتي';

  @override
  String get coursesPlaceholderSubtitle =>
      'ستظهر المقررات المسجلة ومسارات الانضمام والإنشاء هنا في الميزة الثانية.';

  @override
  String get archivedPlaceholderTitle => 'المقررات المؤرشفة';

  @override
  String get archivedPlaceholderSubtitle =>
      'ستظهر المقررات المؤرشفة والفصول المكتملة هنا في الميزة الثانية.';

  @override
  String get calendarPlaceholderTitle => 'التقويم الشخصي';

  @override
  String get calendarPlaceholderSubtitle =>
      'ستظهر المواعيد النهائية للمقررات والأحداث الشخصية هنا في الميزة الثانية.';

  @override
  String get profilePlaceholderSubtitle =>
      'سيظهر تعديل الملف الشخصي الكامل والصورة وإدارة البريد وكلمة المرور هنا في الميزة الثانية.';

  @override
  String get openSettingsAction => 'فتح الإعدادات';

  @override
  String get accountSectionTitle => 'الحساب';

  @override
  String get signedInAsLabel => 'تم تسجيل الدخول باسم';

  @override
  String get roleLabel => 'الدور';

  @override
  String get signInTitle => 'تسجيل الدخول إلى حسابك';

  @override
  String get signInSubtitle => 'مرحباً بعودتك إلى نظام جرايبورد';

  @override
  String get usernameLabel => 'اسم المستخدم';

  @override
  String get usernameHint => 'أدخل اسم المستخدم';

  @override
  String get passwordLabel => 'كلمة المرور';

  @override
  String get passwordHint => 'أدخل كلمة المرور';

  @override
  String get rememberMeLabel => 'تذكرني';

  @override
  String get forgotPasswordLink => 'نسيت كلمة المرور؟';

  @override
  String get signingIn => 'جاري تسجيل الدخول...';

  @override
  String get orContinueWith => 'أو المتابعة باستخدام';

  @override
  String get continueWithGoogle => 'المتابعة عبر Google';

  @override
  String get continueWithMicrosoft => 'المتابعة عبر Microsoft';

  @override
  String get noAccountPrompt => 'ليس لديك حساب؟';

  @override
  String get signUpAction => 'إنشاء حساب';

  @override
  String get haveCodeAction => 'لديك رمز تأكيد أو إعادة تعيين؟';

  @override
  String get createAccountTitle => 'إنشاء حساب جديد';

  @override
  String get createAccountSubtitle => 'انضم إلى جرايبورد وابدأ التعلم';

  @override
  String get firstNameLabel => 'الاسم الأول';

  @override
  String get lastNameLabel => 'اسم العائلة';

  @override
  String get emailLabel => 'البريد الإلكتروني';

  @override
  String get confirmPasswordLabel => 'تأكيد كلمة المرور';

  @override
  String get titleOptionalLabel => 'اللقب العلمي (اختياري)';

  @override
  String get titleHint => 'مثال: طالب، معيد، دكتور';

  @override
  String get phoneOptionalLabel => 'رقم الهاتف (اختياري)';

  @override
  String get phoneCodeLabel => 'الرمز';

  @override
  String get phoneNumberHint => '1012345678';

  @override
  String get dateOfBirthLabel => 'تاريخ الميلاد';

  @override
  String get selectDateHint => 'اختر التاريخ (YYYY-MM-DD)';

  @override
  String get countryLabel => 'بلد الإقامة';

  @override
  String get selectCountryHint => 'اختر الدولة';

  @override
  String get createAccountAction => 'إنشاء حساب';

  @override
  String get creatingAccount => 'جاري إنشاء الحساب...';

  @override
  String get alreadyHaveAccountPrompt => 'لديك حساب بالفعل؟';

  @override
  String get checkYourEmailTitle => 'تحقق من بريدك الإلكتروني';

  @override
  String registrationSuccessBody(String email) {
    return 'أرسلنا رابط تأكيد إلى ⁦$email⁩. افتح الرابط أو الصق الرمز أدناه لتفعيل حسابك.';
  }

  @override
  String get enterConfirmationCodeAction => 'إدخال رمز التأكيد';

  @override
  String get backToLoginAction => 'العودة لتسجيل الدخول';

  @override
  String get passwordRequirementsTitle => 'متطلبات كلمة المرور';

  @override
  String get passwordRuleMinLength => '8 أحرف على الأقل';

  @override
  String get passwordRuleUppercase => 'حرف كبير واحد على الأقل (A-Z)';

  @override
  String get passwordRuleLowercase => 'حرف صغير واحد على الأقل (a-z)';

  @override
  String get passwordRuleDigit => 'رقم واحد على الأقل (0-9)';

  @override
  String get passwordRuleSpecial => 'رمز خاص واحد على الأقل';

  @override
  String get confirmEmailTitle => 'تأكيد البريد الإلكتروني';

  @override
  String get confirmEmailChangeTitle => 'تأكيد تغيير البريد الإلكتروني';

  @override
  String get verifyingEmail => 'جاري التحقق من بريدك الإلكتروني...';

  @override
  String get emailConfirmedTitle => 'تم تأكيد البريد الإلكتروني';

  @override
  String get emailChangeConfirmedTitle => 'تم تحديث البريد الإلكتروني';

  @override
  String get confirmationFailedTitle => 'فشل التأكيد';

  @override
  String redirectingToLoginIn(int seconds) {
    return 'سيتم توجيهك لتسجيل الدخول خلال ⁦$seconds⁩ ثوانٍ...';
  }

  @override
  String get pasteCodeInstruction =>
      'الصق رمز التأكيد من رسالة البريد الإلكتروني أدناه.';

  @override
  String get verificationCodeLabel => 'رمز التحقق';

  @override
  String get verificationCodeHint => 'الصق الرمز من رابط البريد';

  @override
  String get pasteFromClipboardTooltip => 'لصق من الحافظة';

  @override
  String get verifyCodeAction => 'تحقق من الرمز';

  @override
  String get forgotPasswordTitle => 'إعادة تعيين كلمة المرور';

  @override
  String get forgotPasswordSubtitle =>
      'أدخل بريدك الإلكتروني وسنرسل لك رابطاً لإعادة تعيين كلمة المرور.';

  @override
  String get sendResetLinkAction => 'إرسال رابط إعادة التعيين';

  @override
  String get sendingResetLink => 'جاري الإرسال...';

  @override
  String resetEmailSentBody(String email) {
    return 'أرسلنا رابط إعادة تعيين كلمة المرور إلى ⁦$email⁩.';
  }

  @override
  String get didntReceiveEmailPrompt =>
      'لم تصلك الرسالة؟ تحقق من مجلد الرسائل غير المرغوب فيها أو حاول مجدداً.';

  @override
  String get tryAnotherEmailAction => 'تجربة بريد إلكتروني آخر';

  @override
  String get haveResetCodeAction => 'لدي رمز إعادة تعيين';

  @override
  String get resetPasswordTitle => 'تعيين كلمة مرور جديدة';

  @override
  String get resetPasswordSubtitle => 'اختر كلمة مرور قوية لحسابك.';

  @override
  String get newPasswordLabel => 'كلمة المرور الجديدة';

  @override
  String get confirmNewPasswordLabel => 'تأكيد كلمة المرور الجديدة';

  @override
  String get resetPasswordAction => 'إعادة تعيين كلمة المرور';

  @override
  String get resettingPassword => 'جاري إعادة التعيين...';

  @override
  String get passwordResetSuccessTitle => 'تم تغيير كلمة المرور بنجاح';

  @override
  String get completeProfileTitle => 'إكمال الملف الشخصي';

  @override
  String get completeProfileSubtitle => 'بضع تفاصيل إضافية لإعداد حسابك';

  @override
  String get completeProfileAction => 'إكمال الملف الشخصي';

  @override
  String get completingProfile => 'جاري الإكمال...';

  @override
  String get checkingProfile => 'جاري التحقق من ملفك الشخصي...';

  @override
  String get useAnotherAccountAction => 'تسجيل الخروج واستخدام حساب آخر';

  @override
  String get validationFirstNameRequired => 'الاسم الأول مطلوب.';

  @override
  String get validationLastNameRequired => 'اسم العائلة مطلوب.';

  @override
  String get validationNameMax => 'يجب ألا يتجاوز 100 حرف.';

  @override
  String get validationUsernameRequired => 'اسم المستخدم مطلوب.';

  @override
  String get validationUsernameRules =>
      'من 3 إلى 50 حرفاً: أحرف إنجليزية وأرقام وشرطة سفلية فقط.';

  @override
  String get validationEmailRequired => 'البريد الإلكتروني مطلوب.';

  @override
  String get validationEmailInvalid => 'يرجى إدخال بريد إلكتروني صحيح.';

  @override
  String get validationPasswordRequired => 'كلمة المرور مطلوبة.';

  @override
  String get validationPasswordPolicy =>
      'يجب أن تستوفي كلمة المرور جميع المتطلبات الخمسة أدناه.';

  @override
  String get validationConfirmPasswordRequired => 'يرجى تأكيد كلمة المرور.';

  @override
  String get validationPasswordsMismatch => 'كلمتا المرور غير متطابقتين.';

  @override
  String get validationPhoneInvalid => 'أدخل من 6 إلى 14 رقماً بدون مسافات.';

  @override
  String get validationDobRequired => 'تاريخ الميلاد مطلوب.';

  @override
  String get validationDobTooYoung => 'يجب أن يكون عمرك 13 عاماً على الأقل.';

  @override
  String get validationDobInvalidRange => 'يرجى اختيار تاريخ ميلاد صحيح.';

  @override
  String get validationCountryRequired => 'بلد الإقامة مطلوب.';

  @override
  String get validationCodeRequired => 'رمز التحقق مطلوب.';

  @override
  String get firstNameHint => 'مثال: عمر';

  @override
  String get lastNameHint => 'مثال: حسن';

  @override
  String get emailHint => 'you@example.com';

  @override
  String get confirmPasswordHint => 'أعد إدخال كلمة المرور';

  @override
  String get newPasswordHint => 'أنشئ كلمة مرور قوية';

  @override
  String get confirmNewPasswordHint => 'أعد إدخال كلمة المرور الجديدة';

  @override
  String get passwordStrengthWeak => 'ضعيفة';

  @override
  String get passwordStrengthFair => 'متوسطة';

  @override
  String get passwordStrengthGood => 'جيدة';

  @override
  String get passwordStrengthStrong => 'قوية';

  @override
  String get passwordChipMinLength => '8+ أحرف';

  @override
  String get passwordChipUppercase => 'حرف كبير';

  @override
  String get passwordChipLowercase => 'حرف صغير';

  @override
  String get passwordChipDigit => 'رقم';

  @override
  String get passwordChipSpecial => 'رمز خاص';

  @override
  String get emailNotConfirmedToast =>
      'لم يتم تأكيد بريدك الإلكتروني بعد. أدخل رمز التأكيد لتفعيل حسابك.';

  @override
  String get confirmYourAccountAction => 'تأكيد بريدك الإلكتروني';

  @override
  String get unverifiedAccountPrompt => 'لم يتم تفعيل الحساب بعد؟';

  @override
  String get ssoGoogleShort => 'Google';

  @override
  String get ssoMicrosoftShort => 'Microsoft';

  @override
  String signupStepIndicator(int current, int total) {
    return 'الخطوة $current من $total';
  }

  @override
  String get signupStep1Title => 'بيانات الحساب';

  @override
  String get signupStep2Title => 'البيانات الشخصية';

  @override
  String get continueAction => 'متابعة';

  @override
  String get backStepAction => 'الخطوة السابقة';

  @override
  String get profileTitle => 'الملف الشخصي';

  @override
  String get personalInfoSectionTitle => 'البيانات الشخصية';

  @override
  String get editProfileAction => 'تعديل';

  @override
  String get editProfileTitle => 'تعديل الملف الشخصي';

  @override
  String get saveChangesAction => 'حفظ التغييرات';

  @override
  String get savingChanges => 'جاري الحفظ...';

  @override
  String get profileUpdatedToast => 'تم تحديث الملف الشخصي بنجاح.';

  @override
  String get avatarUploadSuccessToast => 'تم تحديث صورة الملف الشخصي.';

  @override
  String get avatarDeleteSuccessToast => 'تمت إزالة صورة الملف الشخصي.';

  @override
  String get avatarSheetTitle => 'صورة الملف الشخصي';

  @override
  String get chooseFromGalleryAction => 'اختيار من المعرض';

  @override
  String get takePhotoAction => 'التقاط صورة';

  @override
  String get removePhotoAction => 'إزالة الصورة';

  @override
  String get removePhotoConfirmTitle => 'إزالة صورة الملف الشخصي؟';

  @override
  String get removePhotoConfirmMessage =>
      'سيتم عرض الأحرف الأولى من اسمك بدلاً من الصورة.';

  @override
  String get changeAvatarTooltip => 'تغيير صورة الملف الشخصي';

  @override
  String get accountSecurityTitle => 'أمان الحساب';

  @override
  String get changeEmailTitle => 'تغيير البريد الإلكتروني';

  @override
  String get changeEmailSubtitle => 'تحديث البريد الإلكتروني المرتبط بحسابك';

  @override
  String get changeEmailDescription =>
      'أدخل بريدك الإلكتروني الجديد. سنرسل رابطاً ورمز تحقق لتأكيده.';

  @override
  String get newEmailLabel => 'البريد الإلكتروني الجديد';

  @override
  String get sendVerificationEmailAction => 'إرسال رسالة التحقق';

  @override
  String get sendingVerificationEmail => 'جاري الإرسال...';

  @override
  String get verificationEmailSentTitle => 'تم إرسال رسالة التحقق';

  @override
  String verificationEmailSentBody(String email) {
    return 'تحقق من بريدك ⁦$email⁩ لفتح رابط التأكيد، أو الصق رمز التحقق الآن.';
  }

  @override
  String get enterEmailChangeCodeAction => 'إدخال رمز التأكيد';

  @override
  String get changePasswordTitle => 'تغيير كلمة المرور';

  @override
  String get changePasswordSubtitle =>
      'قم بتحديث كلمة المرور للحفاظ على أمان حسابك';

  @override
  String get changePasswordDescription =>
      'أدخل كلمة المرور الحالية واختر كلمة مرور جديدة قوية.';

  @override
  String get currentPasswordLabel => 'كلمة المرور الحالية';

  @override
  String get currentPasswordHint => 'أدخل كلمة المرور الحالية';

  @override
  String get updatePasswordAction => 'تحديث كلمة المرور';

  @override
  String get updatingPassword => 'جاري التحديث...';

  @override
  String get passwordChangedToast => 'تم تغيير كلمة المرور بنجاح.';

  @override
  String get doneAction => 'تم';

  @override
  String get validationCurrentPasswordRequired => 'كلمة المرور الحالية مطلوبة.';

  @override
  String get validationNewPasswordSameAsCurrent =>
      'يجب أن تختلف كلمة المرور الجديدة عن الحالية.';

  @override
  String get notSetLabel => 'غير محدد';

  @override
  String get phoneLabel => 'رقم الهاتف';

  @override
  String get titleLabel => 'اللقب العلمي';

  @override
  String get profileLoadErrorTitle => 'تعذر تحميل الملف الشخصي';

  @override
  String get mediaErrorTooLarge =>
      'يتجاوز حجم الصورة الحد الأقصى ⁦5 MB⁩. يرجى اختيار صورة أصغر.';

  @override
  String get mediaErrorInvalidFormat =>
      'ملف صورة غير صالح أو غير مدعوم. يرجى اختيار صورة ⁦JPG⁩ أو ⁦PNG⁩ أو ⁦WebP⁩.';

  @override
  String get mediaErrorUnreadable =>
      'تعذر قراءة الصورة المحددة. يرجى تجربة صورة أخرى.';

  @override
  String get coursesTitle => 'المقررات';

  @override
  String get coursesSearchHint => 'ابحث في المقررات المسجلة...';

  @override
  String get archivedCoursesTitle => 'المقررات المؤرشفة';

  @override
  String get archivedCoursesSearchHint => 'ابحث في المقررات المؤرشفة...';

  @override
  String get coursesAddTooltip => 'إنشاء أو الانضمام إلى مقرر';

  @override
  String get courseActionsSheetTitle => 'إجراءات المقرر';

  @override
  String get createCourseAction => 'إنشاء مقرر';

  @override
  String get createCourseSubtitle => 'أنشئ مقرراً جديداً وشارك رمز الانضمام';

  @override
  String get joinCourseAction => 'الانضمام إلى مقرر';

  @override
  String get joinCourseSubtitle => 'أدخل رمز الانضمام أو تصفح المقررات العامة';

  @override
  String get coursesEmptyTitle => 'لا توجد مقررات بعد';

  @override
  String get coursesEmptyMessage =>
      'أنشئ مقرراً جديداً أو انضم عبر رمز الانضمام أو الدليل العام.';

  @override
  String get coursesSearchEmptyTitle => 'لا توجد مقررات مطابقة';

  @override
  String get coursesSearchEmptyMessage =>
      'جرّب البحث باسم مقرر أو رمز أو محاضر مختلف.';

  @override
  String get archivedEmptyTitle => 'لا توجد مقررات مؤرشفة';

  @override
  String get archivedEmptyMessage => 'ستظهر المقررات المكتملة أو المؤرشفة هنا.';

  @override
  String get coursesLoadErrorTitle => 'تعذر تحميل المقررات';

  @override
  String get courseRoleCreator => 'المنشئ';

  @override
  String get courseRoleInstructor => 'محاضر';

  @override
  String get courseRoleStudent => 'طالب';

  @override
  String get courseStatusArchived => 'مؤرشف';

  @override
  String courseStudentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '⁦$count⁩ طالب',
      many: '⁦$count⁩ طالباً',
      few: '⁦$count⁩ طلاب',
      two: 'طالبان',
      one: 'طالب واحد',
      zero: 'لا يوجد طلاب',
    );
    return '$_temp0';
  }

  @override
  String courseInstructorLabel(String name) {
    return 'المحاضر: $name';
  }

  @override
  String courseStepIndicator(int current, int total) {
    return 'الخطوة ⁦$current⁩ من ⁦$total⁩';
  }

  @override
  String get createCourseStep1Title => 'الأساسيات والغلاف';

  @override
  String get createCourseStep2Title => 'التسجيل والسياسات';

  @override
  String get courseNameLabel => 'اسم المقرر';

  @override
  String get courseNameHint => 'مثال: مقدمة في علوم الحاسب';

  @override
  String get courseCodeLabel => 'رمز المقرر (اختياري)';

  @override
  String get courseCodeHint => 'مثال: CS 101';

  @override
  String get courseDescriptionLabel => 'الوصف (اختياري)';

  @override
  String get courseDescriptionHint => 'نبذة مختصرة عن موضوعات وأهداف المقرر...';

  @override
  String get courseCoverLabel => 'صورة الغلاف (اختياري)';

  @override
  String get courseCoverHint =>
      'المقاس الموصى به ⁦1200×400⁩ بكسل • الحد الأقصى ⁦5 MB⁩';

  @override
  String get coverModeUpload => 'رفع ملف';

  @override
  String get coverModeUrl => 'لصق رابط';

  @override
  String get chooseCoverImageAction => 'اختيار صورة الغلاف';

  @override
  String get changeCoverImageAction => 'تغيير الصورة';

  @override
  String get removeCoverImageAction => 'إزالة';

  @override
  String get coverUrlLabel => 'رابط صورة الغلاف';

  @override
  String get coverUrlHint => 'https://example.com/cover.jpg';

  @override
  String get maxStudentsLabel => 'الحد الأقصى للطلاب (اختياري)';

  @override
  String get maxStudentsHint => 'مثال: 50 (اتركه فارغاً لعدد غير محدود)';

  @override
  String get specifiedDomainLabel => 'نطاق البريد المسموح (اختياري)';

  @override
  String get specifiedDomainHint => 'مثال: fcai.cu.edu.eg';

  @override
  String get coursePolicyLabel => 'سياسة المقرر (اختياري)';

  @override
  String get coursePolicyHint => 'قواعد الحضور والتسليم المتأخر...';

  @override
  String get gradingPolicyLabel => 'سياسة التقييم (اختياري)';

  @override
  String get gradingPolicyHint =>
      'مثال: منتصف الفصل 30%، النهائي 40%، الواجبات 30%';

  @override
  String get courseVisibilityLabel => 'الخصوصية';

  @override
  String get visibilityPublic => 'عام';

  @override
  String get visibilityPrivate => 'خاص';

  @override
  String get autoStudentIdLabel => 'توليد الأرقام الجامعية تلقائياً';

  @override
  String get autoStudentIdSubtitle =>
      'تعيين أرقام تسلسلية تلقائياً عند الانضمام';

  @override
  String get allowWaitlistLabel => 'السماح بقائمة الانتظار';

  @override
  String get allowWaitlistSubtitle =>
      'إبقاء طلبات الانضمام بانتظار موافقة المحاضر';

  @override
  String get creatingCourse => 'جاري الإنشاء...';

  @override
  String get validationCourseNameRequired => 'اسم المقرر مطلوب.';

  @override
  String get validationCourseNameMax =>
      'يجب ألا يتجاوز اسم المقرر ⁦256⁩ حرفاً.';

  @override
  String get validationCourseCodeMax => 'يجب ألا يتجاوز رمز المقرر ⁦50⁩ حرفاً.';

  @override
  String get validationDescriptionMax => 'يجب ألا يتجاوز الوصف ⁦2000⁩ حرفاً.';

  @override
  String get validationDomainInvalid => 'أدخل نطاقاً صحيحاً (مثال: cu.edu.eg).';

  @override
  String get validationCoverUrlInvalid =>
      'أدخل رابط صورة صالح يبدأ بـ http أو https.';

  @override
  String get validationMaxStudentsPositive => 'يجب أن يكون ⁦1⁩ على الأقل.';

  @override
  String get courseCreatedTitle => 'تم إنشاء المقرر!';

  @override
  String courseCreatedSubtitle(String courseName) {
    return 'شارك رمز الانضمام هذا مع الطلاب ليتمكنوا من التسجيل في $courseName.';
  }

  @override
  String get joinCodeLabel => 'رمز الانضمام';

  @override
  String get copyCodeAction => 'نسخ';

  @override
  String get copiedToast => 'تم النسخ إلى الحافظة';

  @override
  String get goToCourseAction => 'الذهاب إلى المقرر';

  @override
  String get joinByCodeLabel => 'الانضمام عبر رمز الدخول';

  @override
  String get joinByCodeHint => 'مثال: ABC123XY';

  @override
  String get joinButtonAction => 'انضمام';

  @override
  String get joiningAction => 'جاري الانضمام...';

  @override
  String get validationJoinCodeRequired => 'يرجى إدخال رمز دخول المقرر.';

  @override
  String get validationJoinCodeMax => 'يجب ألا يتجاوز رمز الدخول ⁦8⁩ أحرف.';

  @override
  String get browsePublicCoursesDivider => 'أو تصفح المقررات العامة';

  @override
  String get publicCatalogSearchHint => 'ابحث في المقررات العامة...';

  @override
  String get publicCatalogEmpty => 'لم يتم العثور على مقررات عامة.';

  @override
  String get loadMoreAction => 'تحميل المزيد';

  @override
  String get studentIdDialogTitle => 'أدخل رقمك الجامعي';

  @override
  String get studentIdDialogMessage =>
      'يتطلب هذا المقرر إدخال رقمك الجامعي لإتمام التسجيل.';

  @override
  String get studentIdLabel => 'الرقم الجامعي';

  @override
  String get studentIdHint => 'مثال: 20210001';

  @override
  String get validationStudentIdRequired => 'يرجى إدخال رقمك الجامعي.';

  @override
  String get entryCodeDialogTitle => 'أدخل رمز دخول المقرر';

  @override
  String entryCodeDialogMessage(String courseName) {
    return 'أدخل رمز الدخول الخاص بمقرر $courseName.';
  }

  @override
  String get waitlistDialogTitle => 'أنت في قائمة الانتظار';

  @override
  String waitlistDialogMessage(String courseName) {
    return 'طلب انضمامك إلى $courseName بانتظار موافقة المحاضر.';
  }

  @override
  String get gotItAction => 'حسناً';

  @override
  String joinedCourseSuccessToast(String courseName) {
    return 'تم الانضمام إلى $courseName بنجاح.';
  }

  @override
  String get courseWorkspaceTitle => 'مساحة عمل المقرر';

  @override
  String courseWorkspaceStubSubtitle(String courseId) {
    return 'الإعلانات والمحتوى والواجبات والأعضاء والدرجات والحضور للمقرر ⁦$courseId⁩ ستتوفر في المرحلة القادمة.';
  }

  @override
  String get otpConfirmInstruction =>
      'أدخل رمز التحقق المكوّن من ⁦6⁩ أرقام المرسل إلى بريدك الإلكتروني.';

  @override
  String otpConfirmSentToInstruction(String identifier) {
    return 'أدخل الرمز المكوّن من ⁦6⁩ أرقام المرسل إلى ⁦$identifier⁩.';
  }

  @override
  String get otpResetInstruction =>
      'أدخل الرمز المكوّن من ⁦6⁩ أرقام من بريدك الإلكتروني واختر كلمة مرور جديدة.';

  @override
  String otpResetSentToInstruction(String email) {
    return 'أدخل الرمز المكوّن من ⁦6⁩ أرقام المرسل إلى ⁦$email⁩ واختر كلمة مرور جديدة.';
  }

  @override
  String get identifierEmailOrUsernameLabel =>
      'البريد الإلكتروني أو اسم المستخدم';

  @override
  String get identifierEmailOrUsernameHint => 'you@example.com أو اسم المستخدم';

  @override
  String get validationIdentifierRequired =>
      'البريد الإلكتروني أو اسم المستخدم مطلوب.';

  @override
  String get validationSixDigitOtpRequired =>
      'يرجى إدخال جميع الأرقام الستة لرمز التحقق.';

  @override
  String get resendCodeAction => 'إعادة إرسال الرمز';

  @override
  String get resendingCodeAction => 'جاري الإرسال...';

  @override
  String resendCodeInSeconds(int seconds) {
    return 'إعادة الإرسال خلال ⁦$seconds⁩ ث';
  }

  @override
  String get resendCodeSuccessToast =>
      'تم إرسال رمز تحقق جديد إلى بريدك الإلكتروني.';

  @override
  String get otpLockoutNotice =>
      'تجاوزت الحد الأقصى للمحاولات الخاطئة. يرجى طلب رمز جديد للمتابعة.';

  @override
  String get verificationLinkReadyBanner =>
      'تم التعرف على رابط إعادة التعيين. اختر كلمة مرورك الجديدة أدناه.';

  @override
  String get otpPasteSuccessToast => 'تم لصق رمز التحقق المكوّن من ⁦6⁩ أرقام.';

  @override
  String get otpNoCodeInClipboardToast =>
      'لم يتم العثور على رمز مكوّن من ⁦6⁩ أرقام في الحافظة.';

  @override
  String get courseTabAnnouncements => 'الإعلانات';

  @override
  String get courseTabClasswork => 'الواجبات والاختبارات';

  @override
  String get courseTabContent => 'المحتوى';

  @override
  String get courseTabPeople => 'الأعضاء';

  @override
  String get courseTabCalendar => 'التقويم';

  @override
  String get courseTabGrades => 'الدرجات';

  @override
  String get courseTabAttendance => 'الحضور';

  @override
  String get courseWorkspaceLoadErrorTitle => 'تعذر تحميل المقرر';

  @override
  String get courseArchivedReadOnlyBanner =>
      'هذا المقرر مؤرشف ويعمل بوضع القراءة فقط.';

  @override
  String get courseAccessRevokedToast =>
      'لم تعد تملك صلاحية الوصول إلى هذا المقرر.';

  @override
  String courseJoinCodeChipLabel(String code) {
    return 'الرمز: ⁦$code⁩';
  }

  @override
  String courseStudentIdChipLabel(String studentId) {
    return 'الرقم: ⁦$studentId⁩';
  }

  @override
  String get courseCapacityUnlimited => 'غير محدود';

  @override
  String courseCapacityLimited(int enrolled, int max) {
    return '⁦$enrolled⁩ / ⁦$max⁩ طالب';
  }

  @override
  String get courseInfoAction => 'معلومات وسياسات المقرر';

  @override
  String get courseSettingsAction => 'إعدادات المقرر';

  @override
  String get leaveCourseAction => 'مغادرة المقرر';

  @override
  String get removeCourseAction => 'حذف المقرر';

  @override
  String get courseInfoSheetTitle => 'معلومات المقرر';

  @override
  String get coursePolicySectionTitle => 'سياسة المقرر';

  @override
  String get gradingPolicySectionTitle => 'سياسة التقييم';

  @override
  String get noCoursePolicyProvided => 'لم تتم إضافة سياسة للمقرر.';

  @override
  String get noGradingPolicyProvided => 'لم تتم إضافة سياسة تقييم.';

  @override
  String get courseDetailsSectionTitle => 'التسجيل والوصول';

  @override
  String get courseCapacityLabel => 'السعة الاستيعابية';

  @override
  String get courseWaitlistStatusLabel => 'قائمة الانتظار';

  @override
  String get courseWaitlistEnabled => 'مفعّلة';

  @override
  String get courseWaitlistDisabled => 'معطّلة';

  @override
  String courseDomainValue(String domain) {
    return '@⁦$domain⁩';
  }

  @override
  String get courseSettingsTitle => 'إعدادات المقرر';

  @override
  String get savingChangesAction => 'جاري الحفظ...';

  @override
  String get courseUpdatedToast => 'تم تحديث إعدادات المقرر.';

  @override
  String get currentCoverImageLabel => 'صورة الغلاف الحالية';

  @override
  String get keepExistingCoverHint =>
      'سيتم الاحتفاظ بصورة الغلاف الحالية ما لم تقم باستبدالها أو إزالتها.';

  @override
  String get leaveCourseConfirmTitle => 'مغادرة المقرر';

  @override
  String leaveCourseConfirmMessage(String courseName) {
    return 'هل أنت متأكد من مغادرة مقرر $courseName؟ ستفقد الوصول إلى مواده وإعلاناته.';
  }

  @override
  String leftCourseSuccessToast(String courseName) {
    return 'تمت مغادرة مقرر $courseName.';
  }

  @override
  String get removeCourseSheetTitle => 'حذف المقرر / البيانات';

  @override
  String get removeCourseWarning =>
      'اختر حذف المقرر بالكامل أو أقسام محددة من بياناته أو كليهما. لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get deleteEntireCourseLabel => 'حذف المقرر بالكامل';

  @override
  String get deleteEntireCourseSubtitle =>
      'يزيل المقرر وكافة صلاحيات الوصول من قائمة مقرراتك.';

  @override
  String get specificCourseDataLabel => 'بيانات محددة من المقرر';

  @override
  String get selectAllAction => 'تحديد الكل';

  @override
  String get clearAllAction => 'مسح الكل';

  @override
  String get removeSectionAnnouncements => 'الإعلانات';

  @override
  String get removeSectionClasswork => 'الواجبات والاختبارات';

  @override
  String get removeSectionContent => 'المحتوى (الوحدات والمواد)';

  @override
  String get removeSectionPeople => 'الأعضاء (المسجلون وقائمة الانتظار)';

  @override
  String get removeSectionCalendar => 'أحداث التقويم';

  @override
  String get removeSectionGrades => 'الدرجات';

  @override
  String get removeSectionAttendance => 'الحضور';

  @override
  String get validationRemoveSelectionRequired =>
      'يرجى تحديد المقرر أو قسم بيانات واحد على الأقل للحذف.';

  @override
  String get deleteCourseConfirmTitle => 'حذف المقرر بالكامل؟';

  @override
  String deleteCourseConfirmMessage(String courseName) {
    return 'حذف مقرر $courseName يزيل المقرر نهائياً لجميع الأعضاء ولا يمكن التراجع عنه.';
  }

  @override
  String get deleteCourseAction => 'حذف المقرر';

  @override
  String get removeSelectedDataAction => 'حذف البيانات المحددة';

  @override
  String get removingCourseDataAction => 'جاري الحذف...';

  @override
  String get courseDeletedSuccessToast => 'تم حذف المقرر بنجاح.';

  @override
  String get courseDataClearedSuccessToast =>
      'تمت إزالة بيانات المقرر المحددة بنجاح.';

  @override
  String get courseTabAnnouncementsReadyTitle => 'ساحة الإعلانات';

  @override
  String get courseTabAnnouncementsReadyBody =>
      'ستتوفر إعلانات المقرر والمرفقات المتعددة والتعليقات المتسلسلة في التحديث القادم.';

  @override
  String courseTabPendingBodyInstructor(String tabName) {
    return 'ستظهر أدوات إدارة $tabName للمحاضرين هنا.';
  }

  @override
  String courseTabPendingBodyStudent(String tabName) {
    return 'ستظهر عناصر وتحديثات $tabName الخاصة بك لهذا المقرر هنا.';
  }

  @override
  String get courseTabArchivedReadOnlyHint => 'عرض أرشيف للقراءة فقط';

  @override
  String get attachmentPickerTitle => 'إرفاق ملفات';

  @override
  String get attachmentPickerTakePhoto => 'التقاط صورة';

  @override
  String get attachmentPickerTakePhotoSubtitle =>
      'التقط صورة لمستند أو السبورة بالكاميرا';

  @override
  String get attachmentPickerPhotoLibrary => 'مكتبة الصور';

  @override
  String get attachmentPickerPhotoLibrarySubtitle =>
      'اختر صورة أو أكثر من المعرض';

  @override
  String get attachmentPickerChooseFiles => 'اختيار ملفات';

  @override
  String get attachmentPickerChooseFilesSubtitle =>
      'اختر ملفات PDF أو مستندات أو أكواد (حتى 50 ميجابايت)';

  @override
  String get attachmentPickerPermissionDenied =>
      'تم رفض إذن الكاميرا أو الصور. يرجى تفعيله من الإعدادات.';

  @override
  String announcementAttachmentLimitReached(int maxCount) {
    return 'يمكنك إرفاق ما يصل إلى ⁦$maxCount⁩ ملفات في المرة الواحدة.';
  }

  @override
  String get attachmentViewerLoadingTitle => 'جاري تحميل المعاينة الآمنة...';

  @override
  String get attachmentViewerLoadFailedTitle => 'تعذر فتح المرفق';

  @override
  String get attachmentViewerLoadFailedBody =>
      'تعذر تحميل هذا الملف بأمان. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get attachmentViewerRestrictedTitle =>
      'المعاينة داخل التطبيق غير متاحة';

  @override
  String attachmentViewerRestrictedBody(String fileName) {
    return 'لا يمكن معاينة الملف $fileName داخل التطبيق، كما أن حفظ الملفات على الجهاز معطّل حسب سياسة المقرر.';
  }

  @override
  String get attachmentDownloadsDisabledBadge => 'ملف مقرر محمي';

  @override
  String get announcementPinnedBadge => 'مثبت';

  @override
  String get announcementCommentsOffBadge => 'التعليقات مغلقة';

  @override
  String get announcementEditedTag => '(معدّل)';

  @override
  String get announcementActionsTooltip => 'خيارات الإعلان';

  @override
  String get announcementPinAction => 'تثبيت';

  @override
  String get announcementUnpinAction => 'إلغاء التثبيت';

  @override
  String get announcementEditAction => 'تعديل';

  @override
  String announcementAttachmentsHeader(String count) {
    return 'المرفقات ($count)';
  }

  @override
  String get announcementPreviewAttachmentTooltip => 'معاينة آمنة داخل التطبيق';

  @override
  String get announcementCommentsDisabledLabel => 'التعليقات معطلة';

  @override
  String announcementCommentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '⁦$count⁩ تعليق',
      many: '⁦$count⁩ تعليقاً',
      few: '⁦$count⁩ تعليقات',
      two: 'تعليقان',
      one: 'تعليق واحد',
    );
    return '$_temp0';
  }

  @override
  String get announcementViewCommentsAction => 'عرض التعليقات';

  @override
  String get announcementAddCommentHint => 'أضف تعليقاً...';

  @override
  String get announcementNewTitle => 'إعلان جديد';

  @override
  String get announcementEditTitle => 'تعديل الإعلان';

  @override
  String get announcementTitleLabel => 'العنوان';

  @override
  String get announcementTitleHint => 'أدخل عنوان الإعلان...';

  @override
  String get announcementTitleRequiredError => 'العنوان مطلوب.';

  @override
  String announcementTitleMaxLengthError(int maxLength) {
    return 'يجب ألا يتجاوز العنوان ⁦$maxLength⁩ حرفاً.';
  }

  @override
  String get announcementContentLabel => 'المحتوى';

  @override
  String get announcementContentHint => 'اكتب نص الإعلان...';

  @override
  String get announcementContentRequiredError => 'المحتوى مطلوب.';

  @override
  String announcementContentMaxLengthError(int maxLength) {
    return 'يجب ألا يتجاوز المحتوى ⁦$maxLength⁩ حرفاً.';
  }

  @override
  String get announcementAttachmentsOptionalLabel => 'المرفقات (اختياري)';

  @override
  String get announcementRestoreFilesAction => 'استعادة المحذوف';

  @override
  String get announcementAddFilesAction => 'إضافة ملفات';

  @override
  String get announcementPinOptionLabel => 'تثبيت الإعلان';

  @override
  String get announcementAllowCommentsOptionLabel => 'تفعيل التعليقات';

  @override
  String get announcementPostAction => 'نشر الإعلان';

  @override
  String get announcementPostingAction => 'جاري النشر...';

  @override
  String get announcementDeleteConfirmTitle => 'حذف الإعلان؟';

  @override
  String announcementDeleteConfirmMessage(String title) {
    return 'هل أنت متأكد من حذف \"$title\"؟ لا يمكن التراجع عن هذا الإجراء.';
  }

  @override
  String get announcementNewAction => 'جديد';

  @override
  String get announcementsLoadErrorTitle => 'تعذر تحميل الإعلانات';

  @override
  String get announcementsEmptyTitle => 'لا توجد إعلانات بعد';

  @override
  String get announcementsEmptyInstructorSubtitle =>
      'شارك تحديثات المقرر أو الجداول أو الملفات مع طلابك.';

  @override
  String get announcementsEmptyStudentSubtitle =>
      'ستظهر تحديثات المقرر من المحاضرين هنا.';

  @override
  String get announcementCommentsSheetTitle => 'التعليقات';

  @override
  String get announcementCommentsDisabledNotice =>
      'التعليقات الجديدة معطلة. يتم عرض التعليقات الحالية فقط.';

  @override
  String get announcementCommentsLoadErrorTitle => 'تعذر تحميل التعليقات';

  @override
  String get announcementNoCommentsTitle => 'لا توجد تعليقات بعد';

  @override
  String get announcementNoCommentsSubtitle => 'ابدأ النقاش بإضافة تعليق.';

  @override
  String get announcementCommentActionsTooltip => 'خيارات التعليق';

  @override
  String announcementReplyingToLabel(String authorName) {
    return 'رداً على $authorName';
  }

  @override
  String get announcementReplyAction => 'رد';

  @override
  String announcementShowRepliesAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عرض ⁦$count⁩ رد',
      many: 'عرض ⁦$count⁩ رداً',
      few: 'عرض ⁦$count⁩ ردود',
      two: 'عرض ردين',
      one: 'عرض رد واحد',
    );
    return '$_temp0';
  }

  @override
  String announcementShowMoreRepliesAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عرض ⁦$count⁩ رد إضافي',
      many: 'عرض ⁦$count⁩ رداً إضافياً',
      few: 'عرض ⁦$count⁩ ردود إضافية',
      two: 'عرض ردين إضافيين',
      one: 'عرض رد إضافي واحد',
    );
    return '$_temp0';
  }

  @override
  String get attachmentErrorTooLarge =>
      'يتجاوز حجم الملف الحد الأقصى ⁦50 MB⁩. يرجى اختيار ملف أصغر.';

  @override
  String get attachmentErrorInvalidFormat =>
      'تنسيق الملف غير صالح أو غير مدعوم. تحقق من الأنواع المسموح بها وحاول مرة أخرى.';

  @override
  String get attachmentErrorUnreadable =>
      'تعذر قراءة الملف المحدد. يرجى اختيار ملف آخر.';

  @override
  String get attachmentPickerStageFailed =>
      'تعذر تجهيز الملف المحدد للرفع. يرجى المحاولة مرة أخرى.';

  @override
  String get pdfViewerPluginUnavailableNotice =>
      'مكوّن عرض PDF غير مفعّل في هذا البناء بعد. أعد بناء التطبيق وتثبيته بالكامل.';

  @override
  String get pdfJumpToPageTitle => 'الانتقال إلى صفحة';

  @override
  String pdfJumpToPageHint(int totalPages) {
    return 'الصفحة (⁦1–$totalPages⁩)';
  }

  @override
  String get pdfJumpToPageAction => 'انتقال';

  @override
  String pdfJumpToPageInvalidError(int totalPages) {
    return 'أدخل رقم صفحة بين ⁦1⁩ و ⁦$totalPages⁩.';
  }

  @override
  String get pdfPageIndicatorTooltip => 'الانتقال إلى صفحة';

  @override
  String get pdfZoomInTooltip => 'تكبير';

  @override
  String get pdfZoomOutTooltip => 'تصغير';

  @override
  String get pdfZoomResetTooltip => 'إعادة التكبير إلى 100%';

  @override
  String get announcementHideRepliesAction => 'إخفاء الردود';

  @override
  String get announcementWriteReplyHint => 'اكتب رداً...';

  @override
  String get announcementSendCommentTooltip => 'إرسال التعليق';

  @override
  String get announcementDeleteCommentConfirmTitle => 'حذف التعليق؟';

  @override
  String get announcementDeleteCommentConfirmMessage =>
      'هل أنت متأكد من حذف هذا التعليق وأي ردود مرتبطة به؟ لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get contentSectionTitle => 'مواد المقرر';

  @override
  String get contentAddModuleAction => 'إضافة وحدة';

  @override
  String get contentAddContentAction => 'إضافة محتوى';

  @override
  String get contentEditModuleAction => 'تعديل الوحدة';

  @override
  String get contentDeleteModuleAction => 'حذف الوحدة';

  @override
  String get contentDeleteMaterialAction => 'حذف الملف';

  @override
  String get contentViewMaterialAction => 'عرض الملف';

  @override
  String get contentMoveUpAction => 'نقل للأعلى';

  @override
  String get contentMoveDownAction => 'نقل للأسفل';

  @override
  String get contentDragReorderTooltip => 'اسحب لإعادة الترتيب';

  @override
  String get contentModuleOptionsTooltip => 'خيارات الوحدة';

  @override
  String get contentMaterialOptionsTooltip => 'خيارات المادة';

  @override
  String get contentLoadErrorTitle => 'تعذر تحميل مواد المقرر';

  @override
  String get contentEmptyTitle => 'لا توجد وحدات بعد';

  @override
  String get contentEmptyInstructorSubtitle =>
      'أنشئ وحدة لتنظيم شرائح المحاضرات والمستندات والوسائط.';

  @override
  String get contentEmptyStudentSubtitle =>
      'ستظهر وحدات المقرر والمواد الدراسية من المحاضرين هنا.';

  @override
  String get contentModuleEmptyInstructor =>
      'لا توجد مواد في هذه الوحدة بعد. أضف محتوى لمشاركة الملفات.';

  @override
  String get contentModuleEmptyStudent =>
      'لا توجد مواد متاحة في هذه الوحدة بعد.';

  @override
  String contentMaterialsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '⁦$count⁩ عنصر',
      many: '⁦$count⁩ عنصراً',
      few: '⁦$count⁩ عناصر',
      two: 'عنصران',
      one: 'عنصر واحد',
    );
    return '$_temp0';
  }

  @override
  String get contentNewModuleTitle => 'وحدة جديدة';

  @override
  String get contentEditModuleTitle => 'تعديل الوحدة';

  @override
  String get contentModuleNameLabel => 'اسم الوحدة';

  @override
  String get contentModuleNameHint =>
      'مثال: الأسبوع الخامس: تسوية قواعد البيانات';

  @override
  String get contentModuleNameRequiredError => 'اسم الوحدة مطلوب.';

  @override
  String contentModuleNameMaxLengthError(int maxLength) {
    return 'يجب ألا يتجاوز اسم الوحدة ⁦$maxLength⁩ حرفاً.';
  }

  @override
  String get contentModuleDescriptionLabel => 'الوصف (اختياري)';

  @override
  String get contentModuleDescriptionHint => 'أدخل وصف الوحدة...';

  @override
  String contentModuleDescriptionMaxLengthError(int maxLength) {
    return 'يجب ألا يتجاوز الوصف ⁦$maxLength⁩ حرفاً.';
  }

  @override
  String get contentCreateModuleButton => 'إنشاء وحدة';

  @override
  String get contentCreatingModuleButton => 'جاري الإنشاء...';

  @override
  String get contentUpdateModuleButton => 'حفظ التغييرات';

  @override
  String get contentUpdatingModuleButton => 'جاري الحفظ...';

  @override
  String get contentModuleCreatedToast => 'تم إنشاء الوحدة بنجاح.';

  @override
  String get contentModuleUpdatedToast => 'تم تحديث الوحدة بنجاح.';

  @override
  String get contentModuleDeletedToast => 'تم حذف الوحدة بنجاح.';

  @override
  String get contentMaterialUploadedToast => 'تم رفع المحتوى بنجاح.';

  @override
  String get contentMaterialDeletedToast => 'تم حذف الملف بنجاح.';

  @override
  String get contentModuleDeleteConfirmTitle => 'حذف الوحدة؟';

  @override
  String contentModuleDeleteConfirmMessage(String name) {
    return 'هل أنت متأكد من حذف \"$name\" وجميع المواد بداخلها؟ لا يمكن التراجع عن هذا الإجراء.';
  }

  @override
  String get contentMaterialDeleteConfirmTitle => 'حذف الملف؟';

  @override
  String contentMaterialDeleteConfirmMessage(String fileName) {
    return 'هل أنت متأكد من حذف \"$fileName\"؟ لا يمكن التراجع عن هذا الإجراء.';
  }

  @override
  String get contentUploadTitle => 'إضافة محتوى';

  @override
  String get contentSelectModuleLabel => 'الوحدة المستهدفة';

  @override
  String get contentSelectModuleHint => 'اختر وحدة...';

  @override
  String get contentSelectModuleRequiredError => 'يرجى اختيار وحدة.';

  @override
  String get contentMaterialFileLabel => 'ملف المادة';

  @override
  String get contentChooseFileAction => 'اختيار ملف';

  @override
  String get contentReplaceFileAction => 'تغيير الملف';

  @override
  String get contentNoFileChosenLabel => 'لم يتم اختيار ملف';

  @override
  String get contentFilePickerHint =>
      'المستندات حتى ⁦30 MB⁩، الصور/الصوت حتى ⁦10 MB⁩، الفيديو حتى ⁦500 MB⁩.';

  @override
  String get contentFileRequiredError => 'يرجى اختيار ملف للرفع.';

  @override
  String get contentUploadButton => 'رفع المحتوى';

  @override
  String get contentUploadingButton => 'جاري الرفع...';

  @override
  String contentUploadProgressLabel(int percent) {
    return 'جاري الرفع ⁦$percent%⁩';
  }

  @override
  String get contentUploadTooLargeError =>
      'يتجاوز الملف الحد الأقصى المسموح به للرفع.';

  @override
  String get contentReorderModulesError =>
      'تعذر إعادة ترتيب الوحدات. تمت استعادة الترتيب.';

  @override
  String get contentReorderMaterialsError =>
      'تعذر إعادة ترتيب المواد. تمت استعادة الترتيب.';

  @override
  String get contentMediaPlaybackPendingTitle =>
      'تشغيل الوسائط داخل التطبيق قريباً';

  @override
  String contentMediaPlaybackPendingBody(String fileName) {
    return 'الملف \"⁦$fileName⁩\" هو ملف صوت أو فيديو محمي. سيتوفر التشغيل المحمي والخزنة دون اتصال في التحديث القادم.';
  }

  @override
  String get contentFileTooLargePreviewTitle =>
      'يتجاوز الملف حد المعاينة السريعة';

  @override
  String contentFileTooLargePreviewBody(String fileName, String size) {
    return 'الملف \"⁦$fileName⁩\" (⁦$size⁩) أكبر من حد المعاينة في الذاكرة (⁦50 MB⁩). سيتوفر العرض من الخزنة دون اتصال في التحديث القادم.';
  }

  @override
  String get contentGotItAction => 'حسناً';

  @override
  String get contentFabTooltip => 'إضافة وحدة أو محتوى';

  @override
  String get contentAddContentRequiresModuleHint => 'أضف وحدة أولاً';

  @override
  String get mediaPlayerLoadingTitle => 'جاري تجهيز التشغيل المحمي...';

  @override
  String get mediaPlayerLoadFailedTitle => 'تعذر تشغيل الوسائط';

  @override
  String get mediaPlayerLoadFailedBody =>
      'تعذر تحميل ملف الوسائط هذا. تحقق من اتصالك بالإنترنت وحاول مرة أخرى.';

  @override
  String get mediaPlayerCodecUnsupportedTitle => 'تنسيق وسائط غير مدعوم';

  @override
  String mediaPlayerCodecUnsupportedBody(String fileName) {
    return 'لا يمكن لهذا الجهاز فك ترميز \"⁦$fileName⁩\". لا يمكن تصدير الملفات المحمية خارج Greyboard.';
  }

  @override
  String get mediaPlayerPlayTooltip => 'تشغيل';

  @override
  String get mediaPlayerPauseTooltip => 'إيقاف مؤقت';

  @override
  String get mediaPlayerReplay10Tooltip => 'ترجيع 10 ثوانٍ';

  @override
  String get mediaPlayerForward10Tooltip => 'تقديم 10 ثوانٍ';

  @override
  String get mediaPlayerMuteTooltip => 'كتم الصوت';

  @override
  String get mediaPlayerUnmuteTooltip => 'إلغاء كتم الصوت';

  @override
  String get mediaPlayerSpeedTooltip => 'سرعة التشغيل';

  @override
  String get mediaPlayerFullscreenTooltip => 'ملء الشاشة';

  @override
  String get mediaPlayerExitFullscreenTooltip => 'إنهاء ملء الشاشة';

  @override
  String get mediaPlayerProtectedNotice => 'التسجيل محمي';

  @override
  String get offlineBannerActionOffline => 'دون اتصال';

  @override
  String get offlineBannerActionSaved => 'محفوظ';

  @override
  String offlineBannerActionProgress(int percent) {
    return '⁦$percent%⁩';
  }

  @override
  String get offlineBannerActionTooltip => 'إدارة النسخة المحفوظة دون اتصال';

  @override
  String get offlineVaultSheetTitle => 'حفظ المقرر دون اتصال';

  @override
  String get offlineVaultSheetSubtitle =>
      'تُحفظ الملفات مشفرة بـ ⁦AES-256⁩ داخل Greyboard للقراءة والتشغيل دون اتصال ودون تصديرها لذاكرة الجهاز.';

  @override
  String get offlineVaultScopeAllTitle => 'جميع التبويبات المتاحة';

  @override
  String get offlineVaultScopeAllSubtitle =>
      'الإعلانات والواجبات والاختبارات ومحتوى المقرر والجدول';

  @override
  String get offlineVaultScopeCustomTitle => 'اختيار تبويبات محددة';

  @override
  String get offlineVaultScopeCustomSubtitle =>
      'حدد التبويبات التي تريد تشفيرها على هذا الجهاز';

  @override
  String get offlineVaultTabAnnouncementsDesc => 'مرفقات ملفات الإعلانات';

  @override
  String get offlineVaultTabClassworkDesc =>
      'ملفات الواجبات ومرفقاتها وجدول الاختبارات';

  @override
  String get offlineVaultTabContentDesc =>
      'ملفات المحاضرات والعروض والفيديو والصوت';

  @override
  String offlineVaultTabSavedCount(int count) {
    return '⁦$count⁩ محفوظ';
  }

  @override
  String offlineVaultTabMetadataSaved(int count) {
    return 'تمت مزامنة البيانات (⁦$count⁩)';
  }

  @override
  String offlineVaultProgressItems(int completed, int total) {
    return '⁦$completed / $total⁩ عنصر';
  }

  @override
  String get offlineVaultProgressPreparing => 'جاري تجهيز الملفات دون اتصال...';

  @override
  String offlineVaultProgressBytes(String received, String total) {
    return '⁦$received / $total⁩';
  }

  @override
  String get offlineVaultCancelAction => 'إلغاء';

  @override
  String get offlineVaultSaveAction => 'حفظ دون اتصال';

  @override
  String get offlineVaultSyncAction => 'تحديث / مزامنة النسخة';

  @override
  String get offlineVaultRemoveAction => 'إزالة النسخة المحفوظة';

  @override
  String get offlineVaultRemoveConfirmTitle => 'إزالة النسخة المحفوظة؟';

  @override
  String offlineVaultRemoveConfirmMessage(String courseName) {
    return 'سيتم حذف الملفات المشفرة دون اتصال لمقرر \"⁦$courseName⁩\" من هذا الجهاز. يمكنك إعادة تنزيلها في أي وقت.';
  }

  @override
  String get offlineVaultStorageSummaryTitle => 'سعة الخزنة المشفرة';

  @override
  String offlineVaultCourseSizeLabel(String size) {
    return 'حجم المقرر: ⁦$size⁩';
  }

  @override
  String offlineVaultTotalUsageLabel(String used, String limit) {
    return 'إجمالي الخزنة: ⁦$used / $limit⁩';
  }

  @override
  String get offlineVaultNearQuotaWarning =>
      'مساحة التخزين دون اتصال تجاوزت ⁦1.5 GB⁩. يُنصح بإزالة المقررات القديمة قريباً.';

  @override
  String get offlineVaultQuotaExceededError =>
      'تعذر الحفظ: ستتجاوز الخزنة الحد الأقصى ⁦2 GB⁩. أزل نسخة مقرر لتوفير مساحة.';

  @override
  String offlineVaultSyncSuccessToast(int count) {
    return 'النسخة دون اتصال جاهزة (تم حفظ ⁦$count⁩ عنصر).';
  }

  @override
  String offlineVaultPartialErrorToast(int count) {
    return 'تم الحفظ مع تخطي ⁦$count⁩ عنصر بسبب التحقق أو خطأ الخادم.';
  }

  @override
  String get offlineVaultCancelledToast => 'تم إلغاء التنزيل دون اتصال.';

  @override
  String get offlineVaultRemovedToast => 'تمت إزالة النسخة المحفوظة.';

  @override
  String get peopleMembersSegment => 'الأعضاء';

  @override
  String get peopleRequestsTabLabel => 'الطلبات';

  @override
  String peopleRequestsSegment(int count) {
    return 'الطلبات (⁦$count⁩)';
  }

  @override
  String get peopleSearchHint => 'ابحث بالاسم أو البريد أو الرقم الجامعي...';

  @override
  String get peopleInstructorsSection => 'المحاضرون';

  @override
  String get peopleStudentsSection => 'الطلاب';

  @override
  String get peopleWaitlistSection => 'طلبات قائمة الانتظار';

  @override
  String get peopleYouTag => '(أنت)';

  @override
  String peopleStudentIdLabel(String id) {
    return 'الرقم: ⁦$id⁩';
  }

  @override
  String peopleRequestedOnLabel(String date) {
    return 'تاريخ الطلب ⁦$date⁩';
  }

  @override
  String get peopleSelectModeAction => 'تحديد';

  @override
  String get peopleSelectAllAction => 'تحديد الكل';

  @override
  String get peopleClearSelectionAction => 'مسح';

  @override
  String peopleSelectedCount(int count) {
    return 'تم تحديد ⁦$count⁩';
  }

  @override
  String get peopleAcceptAction => 'قبول';

  @override
  String get peopleRejectAction => 'رفض';

  @override
  String get peopleAcceptSelectedAction => 'قبول المحدد';

  @override
  String get peopleRejectSelectedAction => 'رفض المحدد';

  @override
  String get peoplePromoteToInstructorAction => 'ترقية إلى محاضر';

  @override
  String get peopleRemoveMemberAction => 'إزالة من المقرر';

  @override
  String get peoplePromoteConfirmTitle => 'ترقية إلى محاضر؟';

  @override
  String peoplePromoteConfirmMessage(String name) {
    return 'سيحصل ⁦$name⁩ على صلاحيات المحاضر لإدارة الإعلانات والمحتوى والواجبات والدرجات والحضور وطلبات الطلاب.';
  }

  @override
  String get peopleRemoveStudentConfirmTitle => 'إزالة الطالب؟';

  @override
  String get peopleRemoveInstructorConfirmTitle => 'إزالة المحاضر؟';

  @override
  String peopleRemoveMemberConfirmMessage(String name, String email) {
    return 'سيفقد ⁦$name⁩ (⁦$email⁩) الوصول إلى هذا المقرر فوراً.';
  }

  @override
  String get peopleRejectRequestConfirmTitle => 'رفض طلب الانضمام؟';

  @override
  String peopleRejectRequestConfirmMessage(String name, String email) {
    return 'رفض طلب انضمام ⁦$name⁩ (⁦$email⁩)؟';
  }

  @override
  String get peopleBulkAcceptConfirmTitle => 'قبول الطلبات المحددة؟';

  @override
  String peopleBulkAcceptConfirmMessage(int count) {
    return 'قبول ⁦$count⁩ طلب انضمام معلق؟ سيتم رفض الطلبات التي تتجاوز السعة الاستيعابية للمقرر تلقائياً.';
  }

  @override
  String get peopleBulkRejectConfirmTitle => 'رفض الطلبات المحددة؟';

  @override
  String peopleBulkRejectConfirmMessage(int count) {
    return 'رفض ⁦$count⁩ طلب انضمام معلق؟';
  }

  @override
  String get peopleLoadErrorTitle => 'تعذر تحميل أعضاء المقرر';

  @override
  String get peopleEmptyMembersTitle => 'لا يوجد أعضاء بعد';

  @override
  String get peopleEmptyMembersSubtitle =>
      'شارك رمز الانضمام للمقرر ليتمكن الطلاب من التسجيل.';

  @override
  String get peopleEmptyRequestsTitle => 'لا توجد طلبات معلقة';

  @override
  String get peopleEmptyRequestsSubtitle =>
      'ستظهر هنا طلبات انضمام الطلاب التي تنتظر الموافقة.';

  @override
  String get peopleNoSearchResultsTitle => 'لا توجد نتائج مطابقة';

  @override
  String get peopleNoSearchResultsSubtitle =>
      'جرّب البحث باسم أو بريد إلكتروني أو رقم جامعي آخر.';

  @override
  String get peopleAcceptedToast => 'تم قبول الطلب.';

  @override
  String get peopleRejectedToast => 'تم رفض الطلب.';

  @override
  String get peoplePromotedToast => 'تمت ترقية العضو إلى محاضر.';

  @override
  String get peopleRemovedToast => 'تمت إزالة العضو من المقرر.';

  @override
  String peopleBulkAcceptedToast(int accepted) {
    return 'تم قبول ⁦$accepted⁩ طلب.';
  }

  @override
  String peopleBulkAcceptedPartialToast(int accepted, int rejectedCapacity) {
    return 'تم قبول ⁦$accepted⁩ طلب، ورُفض ⁦$rejectedCapacity⁩ لاكتمال السعة.';
  }

  @override
  String peopleBulkRejectedToast(int rejected) {
    return 'تم رفض ⁦$rejected⁩ طلب.';
  }

  @override
  String peopleBulkRejectedCapacityOnlyToast(int rejectedCapacity) {
    return 'تعذر قبول ⁦$rejectedCapacity⁩ طلب لأن المقرر ممتلئ.';
  }

  @override
  String get peopleCourseFullError =>
      'تعذر القبول: وصل المقرر إلى الحد الأقصى لعدد الطلاب.';

  @override
  String get peopleCreatorOnlyActionError =>
      'منشئ المقرر فقط يمكنه تنفيذ هذا الإجراء.';

  @override
  String get peopleAlreadyInstructorError => 'هذا العضو محاضر بالفعل.';

  @override
  String get peopleEnrollmentNotPendingError => 'هذا الطلب لم يعد معلقاً.';

  @override
  String get peopleWaitlistDisabledError =>
      'قائمة الانتظار غير مفعّلة لهذا المقرر.';

  @override
  String get attendanceGenerateQrAction => 'إنشاء رمز QR';

  @override
  String get attendanceCheckInAction => 'تسجيل الحضور';

  @override
  String get attendanceEnterCodeAction => 'إدخال الرمز';

  @override
  String get attendanceLoadErrorTitle => 'تعذر تحميل الحضور';

  @override
  String get attendanceEmptyInstructorTitle => 'لا توجد مواضيع حضور بعد';

  @override
  String get attendanceEmptyInstructorSubtitle =>
      'أنشئ رمز QR لبدء أول جلسة حضور.';

  @override
  String get attendanceEmptyStudentTitle => 'لا توجد سجلات حضور منشورة';

  @override
  String get attendanceEmptyStudentSubtitle =>
      'ستظهر جلسات الحضور المنشورة هنا. استخدم تسجيل الحضور عند مشاركة الرمز من المحاضر.';

  @override
  String attendanceAttendedCountBadge(int count) {
    return '⁦$count⁩ حاضر';
  }

  @override
  String attendancePointsBadge(String points) {
    return '⁦$points⁩ درجة';
  }

  @override
  String attendanceStudentScoreBadge(String score, String total) {
    return '⁦$score⁩ / ⁦$total⁩ درجة';
  }

  @override
  String get attendanceStatusAttended => 'حاضر';

  @override
  String get attendanceStatusNotAttended => 'غائب';

  @override
  String get attendanceNoScansYet => 'لم يسجل أي طالب حضوره لهذا الموضوع بعد.';

  @override
  String get attendanceAddStudentAction => 'إضافة طالب';

  @override
  String get attendancePublishGradesAction => 'نشر الدرجات';

  @override
  String get attendanceDeleteTopicAction => 'حذف الموضوع';

  @override
  String get attendanceRemoveScanAction => 'إزالة السجل';

  @override
  String get attendanceReissueQrAction => 'رمز QR جديد';

  @override
  String get attendanceGenerateQrSheetTitle => 'إنشاء رمز QR';

  @override
  String get attendanceExistingTopicsLabel => 'المواضيع الحالية';

  @override
  String get attendanceTopicNameLabel => 'اسم الموضوع';

  @override
  String get attendanceTopicNameHint => 'مثال: محاضرة 1، معمل 3';

  @override
  String get attendanceDurationLabel => 'المدة (بالدقائق)';

  @override
  String get attendanceDurationHint => 'مثال: 15';

  @override
  String get attendanceExpectedStudentsLabel => 'العدد المتوقع للطلاب';

  @override
  String get attendanceExpectedStudentsHint => 'مثال: 40';

  @override
  String get attendancePointsLabel => 'الدرجات';

  @override
  String get attendancePointsHint => 'مثال: 5';

  @override
  String get attendancePointsRequiredHint =>
      'مطلوبة للمواضيع الجديدة (⁦0.01⁩–⁦100⁩).';

  @override
  String get attendanceGenerateSubmitAction => 'إنشاء';

  @override
  String get attendanceGeneratingLabel => 'جارٍ الإنشاء...';

  @override
  String get attendanceValidationTopicRequired => 'اسم الموضوع مطلوب.';

  @override
  String get attendanceValidationTopicMaxLength =>
      'يجب ألا يتجاوز اسم الموضوع ⁦256⁩ حرفاً.';

  @override
  String get attendanceValidationDurationInvalid =>
      'أدخل مدة صالحة بين ⁦1⁩ و⁦1440⁩ دقيقة.';

  @override
  String get attendanceValidationExpectedInvalid =>
      'أدخل عدداً صحيحاً للطلاب (⁦1⁩ فأكثر).';

  @override
  String get attendanceValidationPointsRequired =>
      'الدرجات مطلوبة للموضوع الجديد.';

  @override
  String get attendanceValidationPointsInvalid =>
      'أدخل درجات بين ⁦0.01⁩ و⁦100⁩.';

  @override
  String get attendanceQrCodeLabel => 'الرمز';

  @override
  String get attendanceQrExpiresLabel => 'ينتهي في';

  @override
  String get attendanceQrRemainingLabel => 'المتبقي';

  @override
  String get attendanceQrExpiredLabel => 'منتهي الصلاحية';

  @override
  String get attendanceQrCopyCodeAction => 'نسخ الرمز';

  @override
  String get attendanceQrCodeCopiedToast => 'تم نسخ رمز الحضور.';

  @override
  String get attendanceQrRegenerateAction => 'إنشاء رمز جديد';

  @override
  String get attendanceAddStudentSheetTitle => 'إضافة طالب يدوياً';

  @override
  String get attendanceStudentIdLabel => 'الرقم الجامعي في المقرر';

  @override
  String get attendanceStudentIdHint => 'مثال: S2021001';

  @override
  String get attendanceValidationStudentIdRequired =>
      'الرقم الجامعي في المقرر مطلوب.';

  @override
  String get attendanceValidationStudentIdPattern =>
      'يجب أن يحتوي الرقم الجامعي على أحرف أو أرقام أو شرطات فقط.';

  @override
  String get attendanceAddingStudentLabel => 'جارٍ الإضافة...';

  @override
  String get attendanceCheckInSheetTitle => 'تسجيل الحضور';

  @override
  String get attendanceCheckInCodeLabel => 'رمز الحضور';

  @override
  String get attendanceCheckInCodeHint => 'رمز من 8 أحرف';

  @override
  String get attendanceCheckInCodeHelper =>
      'أدخل الرمز المكون من ⁦8⁩ أحرف الذي يعرضه المحاضر.';

  @override
  String get attendanceCheckInSubmitAction => 'إرسال الرمز';

  @override
  String get attendanceCheckInSubmittingLabel => 'جارٍ التسجيل...';

  @override
  String get attendanceValidationCodeRequired => 'يرجى إدخال رمز الحضور.';

  @override
  String get attendanceValidationCodeInvalid =>
      'يجب أن يتكون الرمز من ⁦8⁩ أحرف أو أرقام.';

  @override
  String get attendanceModeScanQr => 'مسح QR';

  @override
  String get attendanceModeEnterCode => 'إدخال الرمز';

  @override
  String get attendanceScannerAlignHint =>
      'وجّه الكاميرا نحو رمز QR الذي يعرضه المحاضر.';

  @override
  String get attendanceScannerFlashOnTooltip => 'تشغيل الفلاش';

  @override
  String get attendanceScannerFlashOffTooltip => 'إيقاف الفلاش';

  @override
  String get attendanceScannerPermissionDeniedTitle => 'مطلوب إذن الكاميرا';

  @override
  String get attendanceScannerPermissionDeniedBody =>
      'اسمح بالوصول إلى الكاميرا من إعدادات جهازك لمسح رموز الحضور، أو أدخل الرمز المكون من ⁦8⁩ أحرف يدوياً.';

  @override
  String get attendanceScannerUnavailableTitle => 'الكاميرا غير متاحة';

  @override
  String get attendanceScannerUnavailableBody =>
      'مسح الكاميرا غير متاح على هذا الجهاز حالياً. أدخل رمز الحضور المكون من ⁦8⁩ أحرف يدوياً.';

  @override
  String get attendanceScannerEnterCodeManuallyAction => 'إدخال الرمز يدوياً';

  @override
  String get attendanceScannerInvalidQrFormat =>
      'رمز QR هذا ليس رمز حضور صالحاً من ⁦8⁩ أحرف.';

  @override
  String get attendancePublishConfirmTitle => 'نشر درجات الحضور؟';

  @override
  String attendancePublishConfirmMessage(String topicName) {
    return 'نشر درجات الحضور لموضوع \"⁦$topicName⁩\"؟ سيتمكن الطلاب من رؤية درجاتهم وسجل حضورهم.';
  }

  @override
  String get attendanceDeleteConfirmTitle => 'حذف موضوع الحضور؟';

  @override
  String attendanceDeleteConfirmMessage(String topicName) {
    return 'حذف \"⁦$topicName⁩\"؟ سيؤدي ذلك إلى إزالة جميع سجلات الحضور والدرجات المرتبطة به نهائياً.';
  }

  @override
  String get attendanceRemoveScanConfirmTitle => 'إزالة سجل الحضور؟';

  @override
  String attendanceRemoveScanConfirmMessage(String studentName) {
    return 'إزالة سجل الحضور للطالب ⁦$studentName⁩؟ ستُزال درجته المرتبطة بهذا الموضوع أيضاً.';
  }

  @override
  String get attendanceStudentAddedToast => 'تمت إضافة الطالب إلى الحضور.';

  @override
  String get attendanceScanRemovedToast => 'تمت إزالة سجل الحضور.';

  @override
  String get attendanceTopicDeletedToast => 'تم حذف موضوع الحضور.';

  @override
  String get attendanceGradesPublishedToast => 'تم نشر درجات الحضور.';

  @override
  String get attendanceCheckInSuccessToast =>
      'تم تسجيل حضورك. سيظهر في سجلك فور نشر الدرجات من المحاضر.';

  @override
  String get attendanceErrorPointsRequired =>
      'الدرجات مطلوبة عند إنشاء موضوع حضور جديد.';

  @override
  String get attendanceErrorNoQrCode =>
      'لا يوجد رمز QR لهذا الموضوع بعد. أنشئ رمز QR أولاً.';

  @override
  String get attendanceErrorAlreadyAttended =>
      'تم تسجيل حضور هذا الطالب لهذا الموضوع بالفعل.';

  @override
  String get attendanceErrorAlreadyScanned =>
      'لقد سجلت حضورك لهذا الموضوع بالفعل.';

  @override
  String get attendanceErrorInvalidQrCode =>
      'رمز الحضور هذا غير صالح أو غير موجود.';

  @override
  String get attendanceErrorQrExpired => 'انتهت صلاحية رمز الحضور هذا.';

  @override
  String get attendanceErrorQrCapacityReached =>
      'وصلت هذه الجلسة إلى الحد الأقصى لعدد المسجلين.';

  @override
  String get attendanceErrorStudentNotFound =>
      'لم يتم العثور على طالب مقبول بهذا الرقم في المقرر.';

  @override
  String get attendanceErrorTopicDeleted => 'تم حذف موضوع الحضور هذا بالفعل.';

  @override
  String get attendanceErrorScanNotRelated =>
      'هذا السجل لا ينتمي إلى الموضوع المحدد.';

  @override
  String get attendancePublishedBadge => 'منشورة';

  @override
  String get attendanceErrorAlreadyPublished =>
      'تم نشر درجات موضوع الحضور هذا بالفعل.';

  @override
  String get calendarTodayAction => 'اليوم';

  @override
  String get calendarTomorrowLabel => 'غداً';

  @override
  String get calendarYesterdayLabel => 'أمس';

  @override
  String get calendarPrevMonthTooltip => 'الشهر السابق';

  @override
  String get calendarNextMonthTooltip => 'الشهر التالي';

  @override
  String get calendarToggleWeekStartTooltip =>
      'تبديل بداية الأسبوع (السبت / الأحد)';

  @override
  String get calendarSelectMonthYearTitle => 'اختر الشهر والسنة';

  @override
  String calendarEventsCount(int count) {
    return '⁦$count⁩ حدث';
  }

  @override
  String get calendarNoEventsDayTitle => 'لا توجد أحداث في هذا اليوم';

  @override
  String get calendarNoEventsDaySubtitle =>
      'اختر يوماً آخر من التقويم أو تحقق لاحقاً.';

  @override
  String get calendarEmptyCourseTitle => 'لا توجد أحداث في المقرر بعد';

  @override
  String get calendarEmptyInstructorSubtitle =>
      'أضف المحاضرات أو المعامل أو الامتحانات أو الاجتماعات لطلابك.';

  @override
  String get calendarEmptyStudentSubtitle =>
      'ستظهر هنا مواعيد المحاضرات والمعامل والامتحانات والاختبارات والواجبات.';

  @override
  String get calendarLoadErrorTitle => 'تعذر تحميل التقويم';

  @override
  String get calendarAddEventAction => 'إضافة حدث';

  @override
  String get calendarCreateEventTitle => 'إضافة حدث تقويم';

  @override
  String get calendarEditEventTitle => 'تعديل حدث التقويم';

  @override
  String get calendarSavingLabel => 'جارٍ الحفظ...';

  @override
  String get calendarEventTitleLabel => 'العنوان';

  @override
  String get calendarEventTitleHint => 'مثال: محاضرة إضافية، جلسة معمل';

  @override
  String get calendarEventDescriptionLabel => 'الوصف (اختياري)';

  @override
  String get calendarEventDescriptionHint => 'تفاصيل مختصرة عن الحدث';

  @override
  String get calendarEventTypeLabel => 'نوع الحدث';

  @override
  String get calendarStartDateTimeLabel => 'تاريخ ووقت البداية';

  @override
  String get calendarEndDateTimeLabel => 'تاريخ ووقت النهاية';

  @override
  String get calendarRecurringToggleLabel => 'تكرار أسبوعي';

  @override
  String get calendarRecurringToggleSubtitle =>
      'ينشئ تكرارات أسبوعية حتى تاريخ الانتهاء.';

  @override
  String get calendarRecurrenceEndLabel => 'التكرار حتى';

  @override
  String get calendarSelectDateHint => 'اختر التاريخ';

  @override
  String get calendarRecurringUpdateScopeLabel => 'نطاق تحديث الحدث المتكرر';

  @override
  String get calendarEditSingleTitle => 'هذا الحدث فقط';

  @override
  String get calendarEditSingleSubtitle =>
      'تحديث العنوان والنوع والأوقات لهذا الموعد فقط.';

  @override
  String get calendarEditSeriesTitle => 'هذا الحدث والأحداث القادمة';

  @override
  String get calendarEditSeriesSubtitle =>
      'تحديث العنوان والوصف والنوع للمواعيد القادمة في السلسلة.';

  @override
  String get calendarEditSeriesTimePreservedNote =>
      'تحافظ تعديلات السلسلة على تاريخ ووقت كل موعد كما هو.';

  @override
  String get calendarDeleteConfirmTitle => 'حذف الحدث؟';

  @override
  String calendarDeleteConfirmMessage(String eventTitle) {
    return 'حذف \"⁦$eventTitle⁩\"؟ لا يمكن التراجع عن هذا الإجراء.';
  }

  @override
  String get calendarDeleteSingleTitle => 'هذا الحدث فقط';

  @override
  String get calendarDeleteSingleSubtitle => 'إزالة هذا الموعد فقط من التقويم.';

  @override
  String get calendarDeleteSeriesTitle => 'السلسلة المتكررة بالكامل';

  @override
  String get calendarDeleteSeriesSubtitle =>
      'إزالة جميع المواعيد السابقة والقادمة في هذه السلسلة.';

  @override
  String get calendarEventCreatedToast => 'تمت إضافة حدث التقويم.';

  @override
  String get calendarEventUpdatedToast => 'تم تحديث حدث التقويم.';

  @override
  String get calendarEventDeletedToast => 'تم حذف حدث التقويم.';

  @override
  String get calendarTypeLecture => 'محاضرة';

  @override
  String get calendarTypeLab => 'معمل';

  @override
  String get calendarTypeExam => 'امتحان';

  @override
  String get calendarTypeMeeting => 'اجتماع';

  @override
  String get calendarTypeAssignment => 'واجب';

  @override
  String get calendarTypeQuiz => 'اختبار';

  @override
  String get calendarTypeOther => 'أخرى';

  @override
  String get calendarAutoSyncedBadge => 'مزامنة تلقائية';

  @override
  String get calendarRecurringBadge => 'متكرر';

  @override
  String calendarCreatedByLabel(String name) {
    return 'أضافه ⁦$name⁩';
  }

  @override
  String get calendarCreatedByYou => 'أضيف بواسطتك';

  @override
  String get calendarValidationTitleRequired => 'العنوان مطلوب.';

  @override
  String get calendarValidationTitleMax =>
      'يجب ألا يتجاوز العنوان ⁦256⁩ حرفاً.';

  @override
  String get calendarValidationEndAfterStart =>
      'يجب أن يكون وقت النهاية بعد وقت البداية.';

  @override
  String get calendarValidationRecurrenceRequired =>
      'تاريخ انتهاء التكرار مطلوب للأحداث المتكررة.';

  @override
  String get calendarValidationRecurrenceAfterEnd =>
      'يجب أن يكون تاريخ انتهاء التكرار بعد تاريخ ووقت نهاية الحدث.';

  @override
  String get calendarErrorCannotEditAutoEvent =>
      'لا يمكن تعديل أحداث الاختبارات والواجبات المزامنة تلقائياً يدوياً.';

  @override
  String get calendarErrorCannotDeleteAutoEvent =>
      'لا يمكن حذف أحداث الاختبارات والواجبات المزامنة تلقائياً يدوياً.';

  @override
  String get calendarErrorEventDeleted => 'تم حذف حدث التقويم هذا بالفعل.';

  @override
  String get calendarErrorEventNotFound => 'تعذر العثور على حدث التقويم.';

  @override
  String get calendarFilterAll => 'الكل';

  @override
  String get calendarFilterPersonal => 'شخصي';

  @override
  String get calendarFilterCourses => 'المقررات';

  @override
  String get calendarFilterAllCourses => 'كل المقررات';

  @override
  String get calendarPersonalBadge => 'شخصي';

  @override
  String get calendarOpenCourseAction => 'فتح تقويم المقرر';

  @override
  String get calendarEventColorLabel => 'اللون';

  @override
  String get calendarEmptyGlobalSubtitle =>
      'اضغط على إضافة حدث لتسجيل تذكير شخصي أو تصفح يوماً آخر.';

  @override
  String get calendarAddPersonalTooltip => 'إضافة حدث شخصي';

  @override
  String get calendarFilterLabel => 'تصفية';

  @override
  String get calendarClearFilters => 'مسح';

  @override
  String get classworkAssignmentsSegment => 'الواجبات';

  @override
  String get classworkQuizzesSegment => 'الاختبارات';

  @override
  String get classworkQuizzesComingSoonTitle => 'الاختبارات قريباً';

  @override
  String get classworkQuizzesComingSoonBody =>
      'ستظهر الاختبارات الموقوتة والمراقبة هنا في التحديث القادم.';

  @override
  String get classworkEmptyTitle => 'لا توجد واجبات بعد';

  @override
  String get classworkEmptyInstructorSubtitle =>
      'أنشئ واجباً مع مواعيد التسليم والدرجات والمرفقات لطلابك.';

  @override
  String get classworkEmptyStudentSubtitle =>
      'ستظهر واجبات المقرر ومواعيد التسليم هنا.';

  @override
  String get classworkLoadErrorTitle => 'تعذر تحميل الأعمال الدراسية';

  @override
  String get classworkNewAssignmentAction => 'واجب جديد';

  @override
  String get classworkEditAssignmentTitle => 'تعديل الواجب';

  @override
  String get classworkAssignmentCreatedToast => 'تم إنشاء الواجب.';

  @override
  String get classworkAssignmentUpdatedToast => 'تم تحديث الواجب.';

  @override
  String get classworkAssignmentDeletedToast => 'تم حذف الواجب.';

  @override
  String get classworkSubmittedToast => 'تم تسليم الواجب.';

  @override
  String get classworkSubmissionDeletedToast =>
      'تم حذف التسليم. يمكنك إعادة التسليم الآن.';

  @override
  String classworkDueLabel(String date) {
    return 'الموعد النهائي ⁦$date⁩';
  }

  @override
  String get classworkPastDueBadge => 'منتهي';

  @override
  String classworkPointsBadge(String points) {
    return '⁦$points⁩ درجة';
  }

  @override
  String get classworkLateAllowedBadge => 'يسمح بالتأخير';

  @override
  String get classworkPlagiarismBadge => 'فحص الانتحال';

  @override
  String classworkSubmissionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '⁦$count⁩ تسليم',
      many: '⁦$count⁩ تسليماً',
      few: '⁦$count⁩ تسليمات',
      two: 'تسليمان',
      one: 'تسليم واحد',
      zero: 'لا توجد تسليمات',
    );
    return '$_temp0';
  }

  @override
  String classworkAttachmentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '⁦$count⁩ ملف',
      many: '⁦$count⁩ ملفاً',
      few: '⁦$count⁩ ملفات',
      two: 'ملفان',
      one: 'ملف واحد',
    );
    return '$_temp0';
  }

  @override
  String get classworkLoadingDetails => 'جارٍ تحميل التفاصيل...';

  @override
  String get classworkDeleteAssignmentTitle => 'حذف الواجب؟';

  @override
  String classworkDeleteAssignmentMessage(String title) {
    return 'هل تريد حذف ⁦$title⁩؟ سيتم إزالة جميع التسليمات والدرجات المرتبطة بهذا الواجب.';
  }

  @override
  String get classworkTitleLabel => 'العنوان';

  @override
  String get classworkTitleHint => 'مثال: الواجب الأول: اجتياز الرسوم البيانية';

  @override
  String get classworkTitleRequiredError => 'عنوان الواجب مطلوب.';

  @override
  String classworkTitleMaxLengthError(int max) {
    return 'يجب ألا يتجاوز العنوان ⁦$max⁩ حرفاً.';
  }

  @override
  String get classworkInstructionsLabel => 'التعليمات (اختياري)';

  @override
  String get classworkInstructionsHint =>
      'اشرح المتطلبات أو المخرجات أو معايير التقييم...';

  @override
  String classworkInstructionsMaxLengthError(int max) {
    return 'يجب ألا تتجاوز التعليمات ⁦$max⁩ حرفاً.';
  }

  @override
  String get classworkDueDateLabel => 'تاريخ التسليم';

  @override
  String get classworkDueTimeLabel => 'وقت التسليم';

  @override
  String get classworkSelectDateHint => 'اختر التاريخ';

  @override
  String get classworkDueDateFutureError =>
      'يجب أن يكون تاريخ ووقت التسليم في المستقبل.';

  @override
  String get classworkPastDueEditHint =>
      'تجاوز هذا الواجب موعده النهائي. اختر تاريخاً ووقتاً مستقبليين لحفظ التعديلات.';

  @override
  String get classworkMaxPointsLabel => 'الدرجة القصوى';

  @override
  String get classworkMaxPointsHint => '100';

  @override
  String get classworkAllowLateLabel => 'السماح بالتسليم المتأخر';

  @override
  String get classworkLatePenaltyDaysLabel => 'مهلة التأخير (أيام)';

  @override
  String get classworkLatePenaltyPercentLabel => 'نسبة الخصم / يوم';

  @override
  String get classworkCheckPlagiarismLabel => 'تفعيل فحص الانتحال';

  @override
  String get classworkPlagiarismThresholdLabel => 'حد الخطورة (%)';

  @override
  String get classworkCreateAction => 'إنشاء الواجب';

  @override
  String get classworkCreatingAction => 'جارٍ الإنشاء...';

  @override
  String get classworkSubmittedBadge => 'تم التسليم';

  @override
  String get classworkLateBadge => 'متأخر';

  @override
  String classworkLateMinutesBadge(int minutes) {
    return 'متأخر (⁦$minutes⁩ د)';
  }

  @override
  String get classworkMissingBadge => 'مفقود';

  @override
  String get classworkPendingGradeBadge => 'بانتظار التقييم';

  @override
  String classworkPublishedGrade(String score, String maxPoints) {
    return 'الدرجة: ⁦$score/$maxPoints⁩';
  }

  @override
  String get classworkSubmitAction => 'تسليم الواجب';

  @override
  String get classworkViewSubmissionAction => 'عرض تسليمي';

  @override
  String get classworkSubmissionsClosedHint =>
      'أُغلق التسليم — انتهى الموعد النهائي';

  @override
  String get classworkSubmitSheetTitle => 'تسليم الواجب';

  @override
  String get classworkSubmitFilesLabel => 'ملفات التسليم';

  @override
  String get classworkSubmitFilesRequiredError =>
      'أرفق ملفاً واحداً على الأقل للتسليم.';

  @override
  String get classworkSubmitConfirmAction => 'إرسال التسليم';

  @override
  String get classworkSubmittingAction => 'جارٍ الإرسال...';

  @override
  String get classworkLateSubmitWarning =>
      'انتهى الموعد النهائي. سيتم تسجيل هذا التسليم كمتأخر.';

  @override
  String get classworkMySubmissionTitle => 'تسليمي';

  @override
  String get classworkSubmittedOnLabel => 'تاريخ التسليم';

  @override
  String get classworkGradedAtLabel => 'تاريخ التقييم';

  @override
  String get classworkSubmittedFilesLabel => 'الملفات المسلمة';

  @override
  String get classworkDeleteSubmissionAction => 'حذف وإعادة التسليم';

  @override
  String get classworkDeletingSubmissionAction => 'جارٍ الحذف...';

  @override
  String get classworkDeleteSubmissionConfirmTitle => 'حذف التسليم؟';

  @override
  String get classworkDeleteSubmissionConfirmMessage =>
      'سيتم حذف تسليمك الحالي لتتمكن من رفع تسليم جديد قبل انتهاء المهلة.';

  @override
  String get classworkErrorAssignmentDeleted => 'تم حذف هذا الواجب.';

  @override
  String get classworkErrorDuplicateSubmission =>
      'لقد قمت بتسليم هذا الواجب بالفعل. احذف تسليمك الحالي لإعادة التسليم.';

  @override
  String get classworkErrorSubmissionClosed =>
      'انتهى الموعد النهائي ولا يُسمح بالتسليم المتأخر.';

  @override
  String get classworkErrorLatePeriodExpired =>
      'انتهت مهلة التسليم المتأخر لهذا الواجب.';

  @override
  String get classworkErrorSubmissionGraded =>
      'لا يمكن حذف تسليم تم تقييمه بالفعل.';

  @override
  String get classworkErrorDeletionNotAllowed =>
      'لا يمكن حذف التسليم بعد انتهاء الموعد النهائي.';

  @override
  String get classworkPublishedBadge => 'منشور';

  @override
  String get classworkLatePolicyCaption => 'يُسمح بالتسليم المتأخر';

  @override
  String classworkLatePenaltyDetailCaption(int days, String percent) {
    return 'متأخر (⁦$days⁩ أيام · ⁦-$percent%⁩/يوم)';
  }

  @override
  String classworkReviewSubmissionsAction(int count) {
    return 'مراجعة التسليمات (⁦$count⁩)';
  }

  @override
  String get classworkViewSubmissionsMenuAction => 'عرض التسليمات';

  @override
  String get classworkSubmissionsTitle => 'التسليمات';

  @override
  String get classworkSubmissionsSubmittedStat => 'مسلّمة';

  @override
  String get classworkSubmissionsGradedStat => 'مُقيّمة';

  @override
  String get classworkSubmissionsPendingStat => 'قيد الانتظار';

  @override
  String get classworkSubmissionsSearchHint =>
      'ابحث باسم الطالب أو الرقم الجامعي...';

  @override
  String get classworkSubmissionsFilterAll => 'الكل';

  @override
  String get classworkSubmissionsFilterGraded => 'مُقيّمة';

  @override
  String get classworkSubmissionsFilterPending => 'قيد الانتظار';

  @override
  String get classworkSubmissionsFilterFlagged => 'مُعلّمة';

  @override
  String get classworkSubmissionsEmptyTitle => 'لا توجد تسليمات بعد';

  @override
  String get classworkSubmissionsEmptyMessage =>
      'ستظهر تسليمات الطلاب هنا فور إرسالها.';

  @override
  String get classworkSubmissionsNoMatchesTitle => 'لا توجد تسليمات مطابقة';

  @override
  String get classworkSubmissionsNoMatchesMessage =>
      'جرّب مسح البحث أو تغيير الفلتر.';

  @override
  String get classworkSubmissionsLoadErrorTitle => 'تعذّر تحميل التسليمات';

  @override
  String classworkPreDeadlineLockBanner(String date) {
    return 'التقييم متاح الآن؛ ويُفتح نشر الدرجات بعد انتهاء الموعد النهائي (⁦$date⁩).';
  }

  @override
  String get classworkPublishGradesAction => 'نشر الدرجات';

  @override
  String get classworkPublishingGradesAction => 'جارٍ النشر...';

  @override
  String get classworkPublishConfirmTitle => 'نشر درجات الواجب؟';

  @override
  String classworkPublishConfirmMessage(int graded, int pending) {
    return 'سيتمكن الطلاب من رؤية درجاتهم.\nمُقيّم: ⁦$graded⁩ · قيد الانتظار: ⁦$pending⁩';
  }

  @override
  String get classworkGradesPublishedToast => 'تم نشر الدرجات بنجاح.';

  @override
  String get classworkGradesAlreadyPublishedToast => 'تم نشر الدرجات مسبقاً.';

  @override
  String get classworkGradeAssignedToast => 'تم حفظ الدرجة.';

  @override
  String get classworkGradeAction => 'تقييم';

  @override
  String get classworkEditGradeAction => 'تعديل الدرجة';

  @override
  String get classworkSaveGradeAction => 'حفظ الدرجة';

  @override
  String get classworkSavingGradeAction => 'جارٍ الحفظ...';

  @override
  String get classworkScoreLabel => 'الدرجة';

  @override
  String classworkScoreHint(String maxPoints) {
    return '0 – ⁦$maxPoints⁩';
  }

  @override
  String classworkScoreRangeError(String maxPoints) {
    return 'أدخل درجة بين ⁦0⁩ و ⁦$maxPoints⁩.';
  }

  @override
  String classworkScoreFormat(String score, String maxPoints) {
    return '⁦$score / $maxPoints⁩';
  }

  @override
  String classworkStudentIdLabel(String studentId) {
    return 'الرقم: ⁦$studentId⁩';
  }

  @override
  String get classworkFlaggedBadge => 'انتحال';

  @override
  String get classworkSubmissionDetailTitle => 'تفاصيل التسليم';

  @override
  String get classworkNoAttachmentsLabel => 'لا توجد ملفات مرفقة.';

  @override
  String get classworkPlagiarismReportTitle => 'تقرير الانتحال';

  @override
  String get classworkPlagiarismReportAction => 'تقرير الانتحال';

  @override
  String get classworkRiskScoreLabel => 'مؤشر الخطورة';

  @override
  String classworkRiskScoreOutOf100(String score) {
    return '⁦$score⁩ / ⁦100⁩';
  }

  @override
  String get classworkCategoryLabel => 'التصنيف';

  @override
  String get classworkConfidenceLabel => 'نسبة الثقة';

  @override
  String classworkPercentValue(String percent) {
    return '⁦$percent%⁩';
  }

  @override
  String get classworkInstructorOverrideLabel => 'تحديد كحالة غش';

  @override
  String get classworkInstructorOverrideSubtitle =>
      'تعديل النتيجة التلقائية يدوياً';

  @override
  String get classworkFlaggedAsCheatedStatus => 'محدد كحالة غش';

  @override
  String get classworkNotCheatedStatus => 'غير محدد كغش';

  @override
  String get classworkPlagiarismStatusUpdatedToast => 'تم تحديث حالة الانتحال.';

  @override
  String get classworkReportNotReadyTitle => 'التقرير غير جاهز بعد';

  @override
  String get classworkReportNotReadyMessage =>
      'تقرير فحص الانتحال ما زال قيد المعالجة أو غير متاح حالياً. يُرجى المحاولة لاحقاً.';

  @override
  String get classworkOverallRiskLevelLabel => 'مستوى الخطورة العام';

  @override
  String get classworkSubmissionTypeLabel => 'نوع التسليم';

  @override
  String classworkArchiveTypeLabel(int count) {
    return 'أرشيف (⁦$count⁩ ملفات)';
  }

  @override
  String get classworkSingleFileTypeLabel => 'ملف واحد';

  @override
  String classworkFilesAnalyzedSummary(int total, int flagged) {
    return 'فُحص ⁦$total⁩ · اشتباه ⁦$flagged⁩';
  }

  @override
  String classworkMatchesFoundTitle(int count) {
    return 'التطابقات (⁦$count⁩)';
  }

  @override
  String get classworkNoMatchesDetected => 'لم يتم اكتشاف تطابقات مشبوهة.';

  @override
  String get classworkMatchedWithLabel => 'تطابق مع';

  @override
  String get classworkDetectorBreakdownTitle => 'تفاصيل المحللات';

  @override
  String get classworkDetectorSyntax => 'بنية الكود';

  @override
  String get classworkDetectorFingerprint => 'أنماط الكود';

  @override
  String get classworkDetectorSemantic => 'المعنى الدلالي';

  @override
  String get classworkDetectorStructural => 'الهيكل العام';

  @override
  String get classworkVerdictSuspicious => 'مشتبه به';

  @override
  String get classworkVerdictFlagged => 'مُعلّم';

  @override
  String get classworkVerdictClear => 'سليم';

  @override
  String get classworkRiskCritical => 'حرج';

  @override
  String get classworkRiskHigh => 'مرتفع';

  @override
  String get classworkRiskMedium => 'متوسط';

  @override
  String get classworkRiskLow => 'منخفض';

  @override
  String get classworkRawJsonToggleLabel => 'ملف JSON الخام';

  @override
  String get classworkErrorDeadlineNotPassed =>
      'لا يمكن التقييم أو النشر قبل انتهاء الموعد النهائي للواجب.';

  @override
  String get classworkErrorScoreExceedsMax =>
      'الدرجة تتجاوز الحد الأقصى للنقاط لهذا الواجب.';

  @override
  String get classworkErrorInstructorOnly =>
      'يمكن لمنشئ المقرر والمعلمين فقط عرض تسليمات الطلاب.';

  @override
  String get classworkErrorGradeItemMissing =>
      'إعدادات التقييم مفقودة لهذا الواجب.';

  @override
  String get classworkNewQuizAction => 'اختبار جديد';

  @override
  String get classworkCreateQuizTitle => 'إنشاء اختبار';

  @override
  String get classworkEditQuizTitle => 'تعديل الاختبار';

  @override
  String get classworkDeleteQuizTitle => 'حذف الاختبار';

  @override
  String classworkDeleteQuizMessage(String title) {
    return 'هل تريد حذف \"$title\"؟ سيؤدي ذلك إلى إزالة الاختبار وجميع المحاولات والحدث المرتبط بالتقويم.';
  }

  @override
  String get classworkQuizCreatedToast => 'تم إنشاء الاختبار.';

  @override
  String get classworkQuizUpdatedToast => 'تم تحديث الاختبار.';

  @override
  String get classworkQuizDeletedToast => 'تم حذف الاختبار.';

  @override
  String get classworkQuizzesLoadErrorTitle => 'تعذّر تحميل الاختبارات';

  @override
  String get classworkQuizzesEmptyTitle => 'لا توجد اختبارات بعد';

  @override
  String get classworkQuizzesEmptyInstructorSubtitle =>
      'أنشئ اختباراً بأسئلة اختيار من متعدد أو مقالية لهذا المقرر.';

  @override
  String get classworkQuizzesEmptyStudentSubtitle =>
      'لم يقم المعلم بإضافة أي اختبارات بعد.';

  @override
  String classworkQuizDurationMinutes(int minutes) {
    return '⁦$minutes⁩ دقيقة';
  }

  @override
  String classworkQuizQuestionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '⁦$count⁩ سؤال',
      many: '⁦$count⁩ سؤالاً',
      few: '⁦$count⁩ أسئلة',
      two: 'سؤالان',
      one: 'سؤال واحد',
      zero: '⁦0⁩ أسئلة',
    );
    return '$_temp0';
  }

  @override
  String get classworkQuizStatusUpcoming => 'قادم';

  @override
  String get classworkQuizStatusActive => 'نشط';

  @override
  String get classworkQuizStatusEnded => 'منتهي';

  @override
  String get classworkQuizStatusCompleted => 'مكتمل';

  @override
  String get classworkQuizTypeMcqOnly => 'اختيار من متعدد';

  @override
  String get classworkQuizTypeWrittenOnly => 'مقالي';

  @override
  String get classworkQuizTypeBoth => 'مختلط';

  @override
  String get classworkQuizPolicyRandomized => 'ترتيب عشوائي';

  @override
  String get classworkQuizPolicyShowAnswers => 'عرض الإجابات بعد الانتهاء';

  @override
  String get classworkQuizPolicyAutoGradeWritten => 'تصحيح تلقائي للمقالي';

  @override
  String get classworkQuizPolicyCameraRecorded =>
      'كاميرا مكافحة الغش (فيديو فقط)';

  @override
  String get classworkQuizTitleHint => 'مثال: اختبار منتصف الفصل';

  @override
  String get classworkQuizDescriptionLabel => 'الوصف';

  @override
  String get classworkQuizDescriptionHint => 'تعليمات اختيارية للطلاب';

  @override
  String get classworkQuizStartDateLabel => 'تاريخ البدء';

  @override
  String get classworkQuizStartTimeLabel => 'وقت البدء';

  @override
  String get classworkQuizStartPastError =>
      'يجب أن يكون وقت البدء في المستقبل.';

  @override
  String get classworkQuizDurationLabel => 'المدة (بالدقائق)';

  @override
  String get classworkQuizDurationHint => '30';

  @override
  String get classworkQuizDurationRequiredError =>
      'أدخل مدة أكبر من ⁦0⁩ دقيقة.';

  @override
  String get classworkQuizSettingsTitle => 'إعدادات الاختبار';

  @override
  String get classworkQuizRandomizeLabel => 'ترتيب الأسئلة عشوائياً';

  @override
  String get classworkQuizShowAnswersLabel =>
      'إظهار الإجابات الصحيحة بعد انتهاء الاختبار';

  @override
  String get classworkQuizAutoGradeWrittenLabel =>
      'التصحيح التلقائي للأسئلة المقالية';

  @override
  String get classworkQuizCheatDetectionLabel =>
      'تسجيل الكاميرا لمكافحة الغش (فيديو فقط)';

  @override
  String get classworkQuizCheatDetectionHelper =>
      'يسجل الكاميرا الأمامية للطلاب (فيديو فقط دون صوت) أثناء الاختبار لاكتشاف محاولات الغش.';

  @override
  String get classworkQuizCheatConfirmTitle =>
      'تفعيل تسجيل الكاميرا لمكافحة الغش؟';

  @override
  String get classworkQuizCheatConfirmMessage =>
      'سيتم تسجيل الكاميرا الأمامية للطلاب (فيديو فقط دون صوت) لاكتشاف الغش، وسيتم إنهاء الاختبار فوراً إذا غادر الطالب الشاشة أو التطبيق.\n\nيُنصح بتفعيل هذا الخيار للاختبارات المهمة فقط وإبلاغ الطلاب مسبقاً.';

  @override
  String get classworkQuizCheatConfirmAction => 'تفعيل التسجيل';

  @override
  String get classworkQuizCheatDetectionEndedNote =>
      'لا يمكن تفعيل تسجيل الكاميرا بعد انتهاء وقت الاختبار.';

  @override
  String classworkQuizQuestionsSectionTitle(int count) {
    return 'الأسئلة (⁦$count⁩)';
  }

  @override
  String classworkQuizTotalPointsSummary(String points) {
    return 'الإجمالي: ⁦$points⁩ نقطة';
  }

  @override
  String get classworkQuizAddQuestionAction => 'إضافة سؤال';

  @override
  String classworkQuizQuestionNumberLabel(int number) {
    return 'السؤال ⁦$number⁩';
  }

  @override
  String get classworkQuizQuestionTypeMcq => 'اختيار متعدد';

  @override
  String get classworkQuizQuestionTypeWritten => 'مقالي';

  @override
  String get classworkQuizQuestionTextLabel => 'نص السؤال';

  @override
  String get classworkQuizQuestionTextHint => 'أدخل نص السؤال...';

  @override
  String get classworkQuizQuestionTextRequiredError => 'نص السؤال مطلوب.';

  @override
  String get classworkQuizQuestionPointsLabel => 'النقاط';

  @override
  String get classworkQuizQuestionPointsError =>
      'يجب أن تكون النقاط أكبر من ⁦0⁩.';

  @override
  String classworkQuizOptionLabel(int number) {
    return 'الخيار ⁦$number⁩';
  }

  @override
  String get classworkQuizOptionRequiredError => 'نص الخيار مطلوب.';

  @override
  String get classworkQuizAddOptionAction => 'إضافة خيار';

  @override
  String get classworkQuizExpectedAnswerLabel => 'الإجابة النموذجية (اختياري)';

  @override
  String get classworkQuizExpectedAnswerHint => 'إجابة مرجعية اختيارية للتصحيح';

  @override
  String get classworkQuizAttachImageAction => 'إرفاق صورة';

  @override
  String get classworkQuizReplaceImageAction => 'استبدال الصورة';

  @override
  String get classworkQuizExistingImageLabel => 'صورة السؤال الحالية';

  @override
  String get classworkQuizAtLeastOneQuestionError =>
      'أضف سؤالاً واحداً على الأقل.';

  @override
  String get classworkQuizMcqMinOptionsError =>
      'يتطلب كل سؤال اختيار من متعدد خيارين على الأقل.';

  @override
  String get classworkQuizMcqCorrectOptionError =>
      'اختر الإجابة الصحيحة لكل سؤال اختيار من متعدد.';

  @override
  String get classworkQuizErrorCheatDetectionChange =>
      'لا يمكن تفعيل تسجيل الكاميرا بعد مرور وقت انتهاء الاختبار.';

  @override
  String get classworkQuizErrorNotActive => 'هذا الاختبار غير نشط حالياً.';

  @override
  String get classworkQuizErrorDeleted => 'تم حذف هذا الاختبار.';

  @override
  String get classworkQuizErrorInstructorOnly =>
      'يمكن لمنشئ المقرر والمعلمين فقط إدارة الاختبارات.';

  @override
  String get classworkQuizStartAction => 'بدء الاختبار';

  @override
  String get classworkQuizViewAnswersAction => 'عرض الإجابات';

  @override
  String get classworkQuizAnswersNotEnabled =>
      'لم يتم تفعيل عرض الإجابات الصحيحة لهذا الاختبار.';

  @override
  String get classworkQuizProctoringConsentTitle =>
      'يتطلب تسجيل الكاميرا لمكافحة الغش';

  @override
  String get classworkQuizProctoringConsentSubtitle =>
      'يرجى مراجعة هذه القواعد قبل فتح الاختبار:';

  @override
  String get classworkQuizConsentBulletVideoOnly =>
      'ستسجل الكاميرا الأمامية فيديو فقط (بدون صوت أو ميكروفون) طوال مدة الاختبار.';

  @override
  String get classworkQuizConsentBulletUpload =>
      'يتم رفع التسجيل عند التسليم للتحليل التلقائي لمكافحة الغش، وقد يراجع معلمك اللقطات المُعلّمة.';

  @override
  String get classworkQuizConsentBulletLeaveScreen =>
      'مغادرة التطبيق أو تبديل الشاشة أو قفل الجهاز ينهي جلسة الاختبار فوراً.';

  @override
  String get classworkQuizConsentConfirmAction =>
      'أفهم ذلك — السماح بالكاميرا والبدء';

  @override
  String get classworkQuizProctoringPreparing =>
      'جاري تجهيز مراقبة الكاميرا (فيديو فقط)...';

  @override
  String get classworkQuizRecordingPillLabel => 'تسجيل · فيديو فقط';

  @override
  String get classworkQuizCameraPermissionDenied =>
      'تم رفض إذن الكاميرا. يرجى تفعيل الوصول للكاميرا لأداء هذا الاختبار المراقب.';

  @override
  String get classworkQuizCameraInitFailed =>
      'تعذر تشغيل الكاميرا للمراقبة. حاول مرة أخرى على جهاز مزود بكاميرا تعمل.';

  @override
  String classworkQuizTimeRemainingLabel(String time) {
    return 'الوقت المتبقي ⁦$time⁩';
  }

  @override
  String classworkQuizEndsAtLabel(String time) {
    return 'ينتهي ⁦$time⁩';
  }

  @override
  String classworkQuizAnsweredProgress(int answered, int total) {
    return 'تمت إجابة ⁦$answered⁩ من ⁦$total⁩';
  }

  @override
  String get classworkQuizLeaveConfirmTitle => 'مغادرة الاختبار النشط؟';

  @override
  String get classworkQuizLeaveConfirmMessage =>
      'لم يتم تسليم إجاباتك بعد. المغادرة الآن ستلغي جلستك الحالية.';

  @override
  String get classworkQuizLeaveConfirmAction => 'مغادرة الاختبار';

  @override
  String get classworkQuizSubmitAction => 'تسليم الاختبار';

  @override
  String get classworkQuizSubmittingStatus => 'جاري تسليم اختبارك...';

  @override
  String get classworkQuizAutoSubmittingStatus =>
      'انتهى الوقت! جاري تسليم إجاباتك...';

  @override
  String get classworkQuizSubmittedTitle => 'تم تسليم الاختبار';

  @override
  String get classworkQuizSubmittedMessage => 'تم تسجيل إجاباتك بنجاح.';

  @override
  String get classworkQuizAutoSubmittedMessage =>
      'انتهى الوقت وتم تسليم الأسئلة المجابة تلقائياً.';

  @override
  String get classworkQuizTimeExpiredEmptyTitle => 'انتهى الوقت';

  @override
  String get classworkQuizTimeExpiredEmptyMessage =>
      'انتهى الوقت بدون أي إجابات مسجلة، لذا لم يتم تسليم شيء.';

  @override
  String get classworkQuizAnswerRequiredToast =>
      'أجب عن سؤال واحد على الأقل قبل التسليم.';

  @override
  String get classworkQuizTerminatedTitle => 'انتهت الجلسة';

  @override
  String get classworkQuizTerminatedMessage =>
      'غادرت شاشة الاختبار أو انتقلت إلى تطبيق آخر أثناء الجلسة المراقبة. تم إنهاء الجلسة دون تسليم.';

  @override
  String get classworkQuizReturnToClasswork =>
      'العودة إلى الواجبات والاختبارات';

  @override
  String get classworkQuizErrorEnded => 'انتهى وقت هذا الاختبار بالفعل.';

  @override
  String get classworkQuizErrorNotLaunched => 'لم يبدأ هذا الاختبار بعد.';

  @override
  String get classworkQuizErrorAlreadySubmitted =>
      'لقد قمت بتسليم هذا الاختبار بالفعل.';

  @override
  String get classworkQuizErrorNotAvailable => 'هذا الاختبار غير متاح حالياً.';

  @override
  String get classworkQuizAnswerReviewTitle => 'الإجابات الصحيحة';

  @override
  String get classworkQuizCorrectOptionBadge => 'الإجابة الصحيحة';

  @override
  String get classworkQuizReferenceAnswerLabel => 'الإجابة النموذجية';

  @override
  String get classworkQuizNoReferenceAnswer => 'لم يتم إدخال إجابة نموذجية.';

  @override
  String get classworkQuizTextAnswerHint => 'اكتب إجابتك هنا...';

  @override
  String get classworkQuizSubmissionsTitle => 'تسليمات الاختبار';

  @override
  String get classworkQuizPublishConfirmTitle => 'نشر درجات الاختبار؟';

  @override
  String get classworkQuizProctoringAction => 'المراقبة';

  @override
  String get classworkQuizCheatingReportTitle => 'تقرير المراقبة';

  @override
  String get classworkQuizReportNotReadyMessage =>
      'لا يزال تحليل المراقبة بالذكاء الاصطناعي قيد المعالجة أو غير متاح لهذا التسليم.';

  @override
  String get classworkQuizTotalScoreLabel => 'الدرجة الإجمالية';

  @override
  String get classworkQuizOverallScoreLabel => 'تعديل الدرجة الإجمالية';

  @override
  String get classworkQuizSaveAnswerScoreAction => 'حفظ';

  @override
  String get classworkQuizAnswerGradeSavedToast => 'تم حفظ درجة السؤال.';

  @override
  String get classworkQuizOverallGradeSavedToast => 'تم حفظ الدرجة الإجمالية.';

  @override
  String get classworkQuizStudentAnswerLabel => 'إجابة الطالب';

  @override
  String get classworkQuizChosenAnswerBadge => 'إجابة الطالب';

  @override
  String get classworkQuizNoAnswerProvided => 'لم يتم تقديم إجابة.';

  @override
  String get classworkQuizMcqSectionTitle => 'أسئلة الاختيار من متعدد';

  @override
  String get classworkQuizWrittenSectionTitle => 'الأسئلة المقالية';

  @override
  String get classworkQuizSuspiciousBehaviorTitle => 'السلوك المشبوه';

  @override
  String get classworkQuizNoSuspiciousBehavior => 'لم يتم رصد أي سلوك مشبوه.';

  @override
  String get classworkQuizDetectedObjectsTitle => 'الأجسام المرصودة';

  @override
  String get classworkQuizNoDetectedObjects => 'لم يتم رصد أي أجسام محظورة.';

  @override
  String get classworkQuizViolationCapturesTitle => 'لقطات المخالفات';

  @override
  String get classworkQuizNoViolationCaptures =>
      'لم يتم التقاط أي صور للمخالفات.';

  @override
  String get classworkQuizCaptureLoadFailed => 'تعذّر تحميل اللقطة';

  @override
  String get classworkQuizAnalysisSummaryTitle => 'ملخص التحليل';

  @override
  String classworkQuizViolationsTimelineTitle(int count) {
    return 'الأحداث المرصودة (⁦$count⁩)';
  }

  @override
  String get classworkQuizFramesProcessedLabel => 'الإطارات المعالجة';

  @override
  String get classworkQuizTotalViolationsLabel => 'إجمالي المخالفات';

  @override
  String classworkQuizOccurrencesCount(int count) {
    return '⁦$count⁩×';
  }

  @override
  String get classworkQuizErrorScoreExceedsPoints =>
      'الدرجة تتجاوز الحد الأقصى لنقاط هذا السؤال.';

  @override
  String get classworkQuizErrorScoreExceedsTotal =>
      'الدرجة تتجاوز إجمالي نقاط هذا الاختبار.';

  @override
  String get classworkQuizErrorGradeItemMissing =>
      'إعدادات الدرجات مفقودة لهذا الاختبار.';

  @override
  String get classworkQuizErrorHasSubmissions =>
      'لا يمكن تعديل الأسئلة أو إجمالي النقاط أو إعدادات المراقبة بعد تسليم الطلاب.';

  @override
  String get classworkQuizErrorAlreadyPublished =>
      'لا يمكن تعديل اختبار تم نشر درجاته بالفعل.';

  @override
  String get classworkQuizPendingStatusBadge => 'قيد المراجعة';

  @override
  String get classworkQuizGradedStatusBadge => 'مُصحّح';

  @override
  String get gradesLoadErrorTitle => 'تعذّر تحميل الدرجات';

  @override
  String get gradesEmptyStudentTitle => 'لا توجد درجات منشورة بعد';

  @override
  String get gradesEmptyStudentSubtitle =>
      'ستظهر درجاتك هنا بمجرد أن ينشر المحاضر درجات الواجبات أو الاختبارات أو الحضور.';

  @override
  String get gradesEmptyInstructorTitle => 'لا توجد عناصر درجات بعد';

  @override
  String get gradesEmptyInstructorSubtitle =>
      'تظهر الواجبات والاختبارات والحضور المنشورة هنا تلقائيًا، أو يمكنك استيراد درجات خارجية من ملف Excel.';

  @override
  String get gradesEmptyStudentsTitle => 'لا يوجد طلاب مسجلون بعد';

  @override
  String get gradesEmptyStudentsSubtitle =>
      'سيظهر الطلاب المسجلون هنا فور انضمامهم إلى المقرر.';

  @override
  String get gradesNoSearchResultsTitle => 'لا يوجد طلاب مطابقون';

  @override
  String get gradesNoSearchResultsSubtitle =>
      'جرّب البحث باسم الطالب أو رقمه الجامعي.';

  @override
  String get gradesSearchHint => 'ابحث عن الطلاب بالاسم أو الرقم...';

  @override
  String get gradesViewByStudent => 'حسب الطالب';

  @override
  String get gradesViewByItem => 'حسب العنصر';

  @override
  String get gradesTypeAssignment => 'واجب';

  @override
  String get gradesTypeQuiz => 'اختبار';

  @override
  String get gradesTypeAttendance => 'حضور';

  @override
  String get gradesTypeExternal => 'خارجي';

  @override
  String get gradesOverallSummaryTitle => 'التقدير العام';

  @override
  String gradesGradedProgressLabel(int graded, int total) {
    return 'تم تقييم ⁦$graded⁩ من ⁦$total⁩';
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
    return '⁦$points⁩ نقطة';
  }

  @override
  String get gradesNotGradedLabel => 'غير مُقيّم';

  @override
  String gradesClassAverageLabel(String score, String total) {
    return 'المتوسط ⁦$score⁩ / ⁦$total⁩';
  }

  @override
  String get gradesExportExcelAction => 'تصدير (⁦.xlsx⁩)';

  @override
  String get gradesExportSuccessToast => 'تم تصدير سجل الدرجات بنجاح.';

  @override
  String get gradesExportEmptyError => 'تعذّر تصدير ملف سجل الدرجات.';

  @override
  String get gradesImportExternalAction => 'استيراد درجات خارجية';

  @override
  String get gradesImportSheetTitle => 'استيراد درجات خارجية (⁦.xlsx⁩)';

  @override
  String get gradesImportGuideTitle => 'متطلبات تنسيق ملف Excel';

  @override
  String get gradesImportGuideCol1 =>
      'العمود 1: الرقم الجامعي للطالب في المقرر (يجب أن يطابق الطلاب المسجلين).';

  @override
  String get gradesImportGuideCol2 =>
      'الأعمدة 2+: أعمدة الدرجات (الصف الأول = اسم العنصر، الخلايا = الدرجات).';

  @override
  String get gradesImportGuideMax =>
      'يُحدَّد إجمالي النقاط تلقائيًا من أعلى درجة في كل عمود.';

  @override
  String get gradesImportPickFileAction => 'اختر ملف ⁦.xlsx⁩';

  @override
  String get gradesImportChangeFileAction => 'تغيير الملف';

  @override
  String get gradesImportSubmitAction => 'استيراد الدرجات';

  @override
  String get gradesImportSuccessToast => 'تم استيراد الدرجات الخارجية.';

  @override
  String get gradesEditScoreSheetTitle => 'تعديل الدرجة';

  @override
  String gradesScoreFieldLabel(String maxPoints) {
    return 'الدرجة (0 – ⁦$maxPoints⁩)';
  }

  @override
  String get gradesSaveScoreAction => 'حفظ الدرجة';

  @override
  String get gradesScoreSavedToast => 'تم تحديث الدرجة.';

  @override
  String get gradesEditTotalPointsAction => 'تعديل إجمالي النقاط';

  @override
  String get gradesTotalPointsFieldLabel => 'إجمالي النقاط';

  @override
  String get gradesTotalPointsRescaleNote =>
      'سيتم تعديل درجات الطلاب الحالية لهذا العنصر تناسبيًا لتتوافق مع إجمالي النقاط الجديد.';

  @override
  String get gradesSaveTotalPointsAction => 'تحديث إجمالي النقاط';

  @override
  String get gradesTotalPointsUpdatedToast => 'تم تحديث إجمالي النقاط.';

  @override
  String get gradesReorderAction => 'إعادة ترتيب الأعمدة';

  @override
  String get gradesReorderSheetTitle => 'إعادة ترتيب عناصر الدرجات';

  @override
  String get gradesReorderHint =>
      'اسحب العناصر أو استخدم الأسهم لترتيب ظهورها في سجل الدرجات.';

  @override
  String get gradesSaveOrderAction => 'حفظ الترتيب';

  @override
  String get gradesReorderedToast => 'تمت إعادة ترتيب عناصر الدرجات.';

  @override
  String get gradesErrorInstructorOnly =>
      'يمكن لمحاضري المقرر فقط إدارة الدرجات.';

  @override
  String get gradesErrorItemNotFound => 'عنصر الدرجات هذا لم يعد متوفرًا.';

  @override
  String get gradesErrorScoreExceedsTotal =>
      'لا يمكن أن تتجاوز الدرجة إجمالي نقاط العنصر.';

  @override
  String get gradesErrorStudentNotEnrolled =>
      'هذا الطالب لم يعد مسجلًا في المقرر.';

  @override
  String get gradesErrorDuplicateOrder =>
      'تم العثور على عناصر درجات مكررة في قائمة الترتيب.';

  @override
  String get gradesErrorItemNotInCourse =>
      'عنصر أو أكثر من عناصر الدرجات لا ينتمي إلى هذا المقرر.';

  @override
  String get gradesErrorInvalidExcel =>
      'يجب أن يحتوي ملف Excel على صف عناوين وصف بيانات واحد على الأقل وعمودين على الأقل.';

  @override
  String get gradesErrorStudentNotFound =>
      'لم يتم العثور على أحد أرقام الطلاب في ملف Excel ضمن هذا المقرر.';

  @override
  String get gradesErrorInvalidScore =>
      'تحتوي خلية واحدة أو أكثر في ملف Excel على قيم درجات غير صالحة.';

  @override
  String get gradesErrorNegativeScore =>
      'لا يمكن أن تكون الدرجات في ملف Excel سالبة.';

  @override
  String get notificationsMarkAllRead => 'تحديد الكل كمقروء';

  @override
  String get notificationsEmptyTitle => 'لا توجد إشعارات بعد';

  @override
  String get notificationsEmptySubtitle =>
      'ستظهر هنا التحديثات المتعلقة بمقرراتك والمواعيد النهائية والدرجات.';

  @override
  String get notificationsLoadErrorTitle => 'تعذر تحميل الإشعارات';

  @override
  String get notificationsLoadMoreAction => 'تحميل المزيد';

  @override
  String get notificationsAllCaughtUp => 'تم الاطلاع على جميع الإشعارات';

  @override
  String get notificationsMarkedAllReadToast =>
      'تم تحديد جميع الإشعارات كمقروءة.';

  @override
  String get notificationsSystemBadge => 'إعلان نظام';

  @override
  String notificationsUnreadSemantics(int count) {
    return '⁦$count⁩ إشعارات غير مقروءة';
  }

  @override
  String notificationsCourseTag(String courseName) {
    return '⁦$courseName⁩';
  }

  @override
  String get courseArchiveAction => 'أرشفة المقرر';

  @override
  String get courseUnarchiveAction => 'إلغاء أرشفة المقرر';

  @override
  String get courseArchiveConfirmTitle => 'أرشفة المقرر؟';

  @override
  String courseArchiveConfirmMessage(String courseName) {
    return 'هل أنت متأكد من أرشفة \"⁦$courseName⁩\"؟ سينتقل المقرر إلى المقررات المؤرشفة بوضع القراءة فقط ويمكن استعادته في أي وقت.';
  }

  @override
  String get courseUnarchiveConfirmTitle => 'إلغاء أرشفة المقرر؟';

  @override
  String courseUnarchiveConfirmMessage(String courseName) {
    return 'هل تريد استعادة \"⁦$courseName⁩\" إلى المقررات النشطة؟';
  }

  @override
  String get courseArchivedSuccessToast => 'تمت أرشفة المقرر بنجاح.';

  @override
  String get courseUnarchivedSuccessToast =>
      'تمت استعادة المقرر إلى المقررات النشطة.';

  @override
  String get courseArchiveCreatorOnlyError =>
      'يمكن لمنشئ المقرر فقط أرشفة المقرر أو إلغاء أرشفته.';

  @override
  String get courseAlreadyArchivedError => 'هذا المقرر مؤرشف بالفعل.';

  @override
  String get courseAlreadyActiveError => 'هذا المقرر نشط بالفعل.';

  @override
  String get allowDownloadsLabel => 'السماح بتنزيل الملفات';

  @override
  String get allowDownloadsSubtitle =>
      'السماح للطلاب المسجلين بحفظ ملفات المقرر مباشرةً على أجهزتهم';

  @override
  String get courseDownloadsStatusLabel => 'تنزيل الملفات';

  @override
  String get courseDownloadsAllowed => 'مسموح';

  @override
  String get courseDownloadsRestricted => 'مقيّد';

  @override
  String get restrictToSingleDeviceLabel => 'قفل الجهاز الواحد';

  @override
  String get restrictToSingleDeviceSubtitle =>
      'ربط كل طالب بأول جهاز يستخدمه للوصول إلى هذا المقرر';

  @override
  String get courseSingleDeviceLockLabel => 'قفل الجهاز الواحد';

  @override
  String get courseSingleDeviceLockEnabled => 'مفعّل';

  @override
  String get courseSingleDeviceLockDisabled => 'معطّل';

  @override
  String peopleBoundDeviceLabel(String device) {
    return 'الجهاز المرتبط: ⁦$device⁩';
  }

  @override
  String get peopleBoundDeviceUnknown => 'جهاز مسجّل';

  @override
  String get peopleResetDeviceAction => 'إعادة تعيين الجهاز';

  @override
  String get peopleResetDeviceConfirmTitle => 'إعادة تعيين الجهاز المرتبط؟';

  @override
  String peopleResetDeviceConfirmMessage(String name) {
    return 'هل تريد إلغاء ربط الجهاز المسجّل للطالب ⁦$name⁩؟ سيتم ربط الجهاز التالي الذي يفتحه تلقائياً.';
  }

  @override
  String get peopleResetDeviceSuccessToast =>
      'تمت إعادة تعيين الجهاز المرتبط للطالب بنجاح.';

  @override
  String get peopleNotAStudentError =>
      'ينطبق ربط الجهاز الواحد على الطلاب فقط.';

  @override
  String get contentIsDownloadableLabel => 'السماح بالتنزيل على الجهاز';

  @override
  String get contentIsDownloadableSubtitle =>
      'السماح للطلاب بحفظ نسخة من هذا الملف على أجهزتهم';

  @override
  String get contentIsScreenProtectedLabel => 'حماية الشاشة';

  @override
  String get contentIsScreenProtectedSubtitle =>
      'اشتراط تطبيق Greyboard المحمي ومنع التقاط الشاشة على الجوال';

  @override
  String get contentEditRestrictionsAction => 'تعديل القيود';

  @override
  String get contentEditRestrictionsTitle => 'قيود الملف';

  @override
  String get contentRestrictionsUpdatedToast => 'تم تحديث قيود الملف بنجاح.';

  @override
  String get contentSaveToDeviceAction => 'حفظ على الجهاز';

  @override
  String get contentSavedToDeviceToast => 'تم حفظ الملف على الجهاز.';

  @override
  String get contentSaveToDeviceFailedError =>
      'تعذر حفظ الملف على الجهاز. يرجى المحاولة مرة أخرى.';

  @override
  String get contentScreenProtectedBadge => 'محمي';

  @override
  String get contentDownloadDisabledBadge => 'عرض فقط';

  @override
  String get deviceLockedError =>
      'تم رفض الوصول: هذا المقرر مقفل على جهاز آخر مسجّل. افتحه من ذلك الجهاز أو اطلب من المحاضر إعادة تعيين جهازك المرتبط.';

  @override
  String get deviceIdRequiredError =>
      'معرّف الجهاز مطلوب لهذا المقرر المقفل على جهاز واحد. يرجى تحديث Greyboard أو إعادة تشغيله والمحاولة مرة أخرى.';

  @override
  String get downloadDisabledError =>
      'تم تعطيل تنزيل هذا الملف من قبل المحاضر. يمكنك عرضه داخل Greyboard فقط.';

  @override
  String get protectedClientRequiredError =>
      'هذا المحتوى محمي ضد التقاط الشاشة ويمكن فتحه فقط عبر تطبيق Greyboard للجوال أو سطح المكتب.';

  @override
  String get courseTabLiveSessions => 'الجلسات المباشرة';

  @override
  String get liveSessionStatusLive => 'مباشر';

  @override
  String get liveSessionStatusScheduled => 'مجدولة';

  @override
  String get liveSessionStatusEnded => 'منتهية';

  @override
  String get liveSessionStrictProtectedBadge => 'منع صارم للتسجيل';

  @override
  String get liveSessionWatermarkBadge => 'علامة مائية';

  @override
  String get liveSessionModeratorBadge => 'محاضر';

  @override
  String get liveSessionCaptureProtectedBadge => 'محمي ضد الالتقاط';

  @override
  String get liveSessionJoinRoomAction => 'دخول الغرفة';

  @override
  String get liveSessionStartAndJoinAction => 'بدء والدخول';

  @override
  String get liveSessionJoinAction => 'انضمام للجلسة';

  @override
  String get liveSessionStartAction => 'بدء';

  @override
  String get liveSessionEndAction => 'إنهاء';

  @override
  String liveSessionAlertsCountAction(int count) {
    return 'التنبيهات (⁦$count⁩)';
  }

  @override
  String liveSessionStartedAtLabel(String time) {
    return 'بدأت ⁦$time⁩';
  }

  @override
  String liveSessionScheduledAtLabel(String time) {
    return 'مجدولة ⁦$time⁩';
  }

  @override
  String liveSessionEndedAtLabel(String time) {
    return 'انتهت ⁦$time⁩';
  }

  @override
  String get liveSessionCreateTitle => 'جلسة مباشرة جديدة';

  @override
  String get liveSessionCreatedToast => 'تم إنشاء الجلسة المباشرة بنجاح.';

  @override
  String get liveSessionStartedToast => 'تم بدء الجلسة المباشرة.';

  @override
  String get liveSessionEndedToast => 'تم إنهاء الجلسة المباشرة.';

  @override
  String get liveSessionDeletedToast => 'تم حذف الجلسة المباشرة.';

  @override
  String get liveSessionTitleLabel => 'عنوان الجلسة';

  @override
  String get liveSessionTitleHint => 'مثال: محاضرة الأسبوع الخامس المباشرة';

  @override
  String get liveSessionTitleRequiredError => 'عنوان الجلسة مطلوب.';

  @override
  String liveSessionTitleMaxLengthError(int max) {
    return 'لا يمكن أن يتجاوز عنوان الجلسة ⁦$max⁩ حرفاً.';
  }

  @override
  String get liveSessionDescriptionLabel => 'الوصف (اختياري)';

  @override
  String get liveSessionDescriptionHint =>
      'الموضوعات التي تتناولها هذه الجلسة...';

  @override
  String get liveSessionStartImmediatelyLabel => 'بدء الجلسة فوراً';

  @override
  String get liveSessionStartImmediatelySubtitle =>
      'يمكن للطلاب الانضمام مباشرة فور الإنشاء.';

  @override
  String get liveSessionScheduledDateLabel => 'التاريخ';

  @override
  String get liveSessionScheduledTimeLabel => 'الوقت';

  @override
  String get liveSessionEnableWatermarkLabel => 'علامة مائية متحركة للطالب';

  @override
  String get liveSessionEnableWatermarkSubtitle =>
      'تعرض اسم الطالب ورقمه وبريده والوقت الحي فوق الفيديو.';

  @override
  String get liveSessionStrictProtectedLabel => 'وضع منع التسجيل الصارم';

  @override
  String get liveSessionStrictProtectedSubtitle =>
      'يشترط تطبيق Greyboard المحمي لسطح المكتب أو الجوال ويمنع التقاط الشاشة.';

  @override
  String get liveSessionCreateSubmitAction => 'إنشاء جلسة مباشرة';

  @override
  String get liveSessionEndConfirmTitle => 'إنهاء الجلسة المباشرة؟';

  @override
  String liveSessionEndConfirmMessage(String title) {
    return 'هل تريد إنهاء \"⁦$title⁩\" لجميع المشاركين؟ لن يتمكن الطلاب من الانضمام بعد ذلك.';
  }

  @override
  String get liveSessionDeleteConfirmTitle => 'حذف الجلسة المباشرة؟';

  @override
  String liveSessionDeleteConfirmMessage(String title) {
    return 'هل تريد حذف \"⁦$title⁩\" نهائياً؟ سيتم إزالة تنبيهات المخالفات لهذه الجلسة من العرض.';
  }

  @override
  String get liveSessionViolationsSheetTitle => 'تنبيهات الأمان والمخالفات';

  @override
  String get liveSessionViolationsLoading => 'جاري تحميل تنبيهات الأمان...';

  @override
  String get liveSessionViolationsLoadErrorTitle => 'تعذر تحميل المخالفات';

  @override
  String get liveSessionViolationsEmptyTitle => 'لا توجد مخالفات أمنية';

  @override
  String get liveSessionViolationsEmptyMessage =>
      'لم يتم رصد أي محاولات تسجيل أو مخالفات أمنية في هذه الجلسة.';

  @override
  String liveSessionViolationStudentId(String studentId) {
    return 'الرقم الجامعي: ⁦$studentId⁩';
  }

  @override
  String get liveSessionViolationTypeScreenRecorder => 'تم رصد مسجل شاشة';

  @override
  String get liveSessionViolationTypeWatermarkTampered =>
      'تلاعب بالعلامة المائية';

  @override
  String get liveSessionViolationTypeVirtualCamera => 'تم رصد كاميرا افتراضية';

  @override
  String get liveSessionViolationTypeScreenCapture => 'محاولة التقاط الشاشة';

  @override
  String get liveSessionViolationTypeDevTools => 'فتح أدوات المطور';

  @override
  String get liveSessionViolationTypeUnauthorizedClient => 'عميل غير مصرح به';

  @override
  String get liveSessionsLoadErrorTitle => 'تعذر تحميل الجلسات المباشرة';

  @override
  String get liveSessionsEmptyTitle => 'لا توجد جلسات مباشرة بعد';

  @override
  String get liveSessionsArchivedEmptyMessage =>
      'لم يتم تسجيل أي جلسات مباشرة في هذا المقرر المؤرشف.';

  @override
  String get liveSessionsEmptyInstructorMessage =>
      'أنشئ جلسة فصل دراسي مباشر مع خيار العلامة المائية وحماية منع التسجيل.';

  @override
  String get liveSessionsEmptyStudentMessage =>
      'لم يبدأ المحاضر أو يجدول أي جلسات مباشرة بعد.';

  @override
  String get liveSessionsArchivedReadOnlyNotice =>
      'هذا المقرر مؤرشف. الجلسات المباشرة للعرض فقط.';

  @override
  String get liveSessionConnectingMessage => 'جاري الاتصال بالفصل المباشر...';

  @override
  String get liveSessionPermissionsRequiredTitle =>
      'مطلوب إذن الكاميرا والميكروفون';

  @override
  String get liveSessionPermissionsRequiredMessage =>
      'اسمح بالوصول إلى الكاميرا والميكروفون للانضمام إلى الجلسة المباشرة.';

  @override
  String get liveSessionCaptureViolationTitle =>
      'تم فصل الجلسة — تم رصد التقاط للشاشة';

  @override
  String get liveSessionCaptureViolationMessage =>
      'تم رصد تسجيل للشاشة أو مشاركة عرض أثناء تفعيل وضع منع التسجيل الصارم. تم إشعار المحاضر.';

  @override
  String get liveSessionRejoinAction => 'إعادة الانضمام للجلسة';

  @override
  String get liveSessionReturnAction => 'العودة إلى الجلسات المباشرة';

  @override
  String get liveSessionJoinErrorTitle => 'تعذر الانضمام إلى الجلسة';

  @override
  String get liveSessionLeftTitle => 'تم إغلاق الجلسة';

  @override
  String get liveSessionLeftMessage => 'لقد غادرت الفصل المباشر.';

  @override
  String get liveSessionLeaveConfirmTitle => 'مغادرة الجلسة المباشرة؟';

  @override
  String get liveSessionLeaveConfirmMessage =>
      'هل تريد قطع الاتصال بهذه الجلسة المباشرة والعودة إلى المقرر؟';

  @override
  String get liveSessionLeaveConfirmAction => 'مغادرة الجلسة';

  @override
  String get liveSessionToggleParticipantsStripTooltip =>
      'إظهار أو إخفاء شريط المشاركين';

  @override
  String get liveSessionToggleTileViewTooltip => 'تبديل عرض الشبكة';

  @override
  String get liveSessionErrorInstructorOnly =>
      'يمكن لمنشئ المقرر أو المحاضرين فقط إدارة الجلسات المباشرة.';

  @override
  String get liveSessionErrorNotFound => 'تعذر العثور على هذه الجلسة المباشرة.';

  @override
  String get liveSessionErrorEnded => 'انتهت هذه الجلسة المباشرة بالفعل.';

  @override
  String get liveSessionErrorNotLive =>
      'لم تبدأ هذه الجلسة المباشرة بعد. يرجى انتظار المحاضر.';
}
