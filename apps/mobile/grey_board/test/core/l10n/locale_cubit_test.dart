import 'package:grey_board/core/l10n/locale_cubit.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class MockLocaleStorageService extends Fake implements StorageService {
  String? savedLocale;
  String language = 'en';

  @override
  String? getSavedLocale() => savedLocale;

  @override
  String getLanguage() => savedLocale ?? language;

  @override
  Future<void> saveLanguage(String lang) async {
    savedLocale = lang;
    language = lang;
  }

  @override
  Future<void> saveLocale(String lang) => saveLanguage(lang);
}

void main() {
  late MockLocaleStorageService mockStorageService;

  setUp(() {
    mockStorageService = MockLocaleStorageService();
  });

  group('AppLanguage Enum', () {
    test('resolves built-in languages by ISO code and falls back to en', () {
      expect(AppLanguage.fromCode('en'), equals(AppLanguage.english));
      expect(AppLanguage.fromCode('ar'), equals(AppLanguage.arabic));
      expect(AppLanguage.fromCode('AR'), equals(AppLanguage.arabic));
      expect(AppLanguage.fromCode('invalid'), equals(AppLanguage.english));
    });

    test('correctly identifies RTL direction', () {
      expect(AppLanguage.arabic.direction, equals(TextDirection.rtl));
      expect(AppLanguage.english.direction, equals(TextDirection.ltr));
    });
  });

  group('LocaleCubit', () {
    test('initializes with default English locale when storage is empty', () {
      final cubit = LocaleCubit(storageService: mockStorageService);
      expect(cubit.state.languageCode, equals('en'));
      expect(cubit.isRtl, isFalse);
      cubit.close();
    });

    test('loads saved locale from storage on initialization', () {
      mockStorageService.savedLocale = 'ar';
      final cubit = LocaleCubit(storageService: mockStorageService);
      expect(cubit.state.languageCode, equals('ar'));
      expect(cubit.currentLanguage, equals(AppLanguage.arabic));
      expect(cubit.isRtl, isTrue);
      cubit.close();
    });

    test('sets locale and persists to storage', () {
      final cubit = LocaleCubit(storageService: mockStorageService);
      cubit.setLocale('ar');
      expect(cubit.state.languageCode, equals('ar'));
      expect(mockStorageService.savedLocale, equals('ar'));
      expect(cubit.currentLanguage, equals(AppLanguage.arabic));
      expect(cubit.isRtl, isTrue);
      cubit.close();
    });

    test('cycles through supported locales in order', () {
      final cubit = LocaleCubit(storageService: mockStorageService);
      expect(cubit.state.languageCode, equals('en'));

      cubit.cycleLocale();
      expect(cubit.state.languageCode, equals('ar'));

      cubit.cycleLocale();
      expect(cubit.state.languageCode, equals('en'));

      cubit.close();
    });

    test('toggleLanguage switches cleanly between en and ar', () {
      final cubit = LocaleCubit(storageService: mockStorageService);
      expect(cubit.state.languageCode, equals('en'));

      cubit.toggleLanguage();
      expect(cubit.state.languageCode, equals('ar'));

      cubit.toggleLanguage();
      expect(cubit.state.languageCode, equals('en'));

      cubit.close();
    });
  });
}
