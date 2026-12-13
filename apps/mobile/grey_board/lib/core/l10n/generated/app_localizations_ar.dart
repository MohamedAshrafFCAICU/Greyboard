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
}
