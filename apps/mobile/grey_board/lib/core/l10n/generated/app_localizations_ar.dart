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
      'البريد الإلكتروني أو كلمة المرور غير صحيحة. يرجى المحاولة مرة أخرى.';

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
}
