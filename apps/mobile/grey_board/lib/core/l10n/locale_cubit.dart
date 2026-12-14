import 'dart:ui';

import 'package:collection/collection.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/storage_service.dart';

/// Supported application languages.
///
/// Ships with English (`en`, default) and Arabic (`ar`, RTL). Add additional
/// enum entries + matching ARB files under `lib/core/l10n/` to expand locales.
enum AppLanguage {
  english('en', 'English', 'English', TextDirection.ltr),
  arabic('ar', 'العربية', 'Arabic', TextDirection.rtl);

  final String code;
  final String nativeName;
  final String englishName;
  final TextDirection direction;

  const AppLanguage(
    this.code,
    this.nativeName,
    this.englishName,
    this.direction,
  );

  static AppLanguage fromCode(String code) {
    final normalized = code.trim().toLowerCase();
    return AppLanguage.values.firstWhereOrNull(
          (lang) => lang.code == normalized,
        ) ??
        AppLanguage.english;
  }
}

/// Cubit managing the active application [Locale].
///
/// Provides 0ms in-memory locale switching with synchronous persistence
/// to [StorageService].
class LocaleCubit extends Cubit<Locale> {
  final StorageService _storageService;

  LocaleCubit({required StorageService storageService})
    : _storageService = storageService,
      super(Locale(_resolveInitialLocale(storageService)));

  static String _resolveInitialLocale(StorageService storageService) {
    // 1. Check explicitly saved language
    try {
      final saved = storageService.getSavedLocale();
      if (saved != null && AppLanguage.values.any((l) => l.code == saved)) {
        return saved;
      }
    } catch (_) {
      // In case storage isn't fully ready or in mocked environments
    }

    // 2. Fall back to storage getLanguage() if it returned something non-default or valid
    try {
      final lang = storageService.getLanguage();
      if (AppLanguage.values.any((l) => l.code == lang) && lang != 'en') {
        return lang;
      }
    } catch (_) {}

    // 3. Fall back to system locale if supported
    try {
      final systemCode = PlatformDispatcher.instance.locale.languageCode
          .toLowerCase();
      if (AppLanguage.values.any((l) => l.code == systemCode)) {
        return systemCode;
      }
    } catch (_) {}

    // 4. Default to English
    return 'en';
  }

  /// Current [AppLanguage] representation.
  AppLanguage get currentLanguage => AppLanguage.fromCode(state.languageCode);

  /// Whether current language requires RTL text direction (e.g. Arabic).
  bool get isRtl => currentLanguage.direction == TextDirection.rtl;

  /// Changes the active locale by ISO language code and persists the selection.
  void setLocale(String languageCode) {
    setLanguage(languageCode);
  }

  /// Sets the language. Kept for backward compatibility with [LanguageCubit].
  void setLanguage(String languageCode) {
    _storageService.saveLanguage(languageCode);
    emit(Locale(languageCode));
  }

  /// Toggles between English and Arabic.
  /// Kept for backward compatibility with existing tests and widgets.
  void toggleLanguage() {
    final nextLang = state.languageCode == 'en' ? 'ar' : 'en';
    setLanguage(nextLang);
  }

  /// Cycles through all supported languages in order.
  void cycleLocale() {
    const values = AppLanguage.values;
    final index = values.indexWhere((l) => l.code == state.languageCode);
    final nextIndex = (index + 1) % values.length;
    setLocale(values[nextIndex].code);
  }
}

/// Backward compatibility alias for [LocaleCubit].
typedef LanguageCubit = LocaleCubit;
