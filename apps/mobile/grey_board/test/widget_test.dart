import 'package:grey_board/app.dart';
import 'package:grey_board/core/di/injection_container.dart';
import 'package:grey_board/core/l10n/locale_cubit.dart';
import 'package:grey_board/core/routing/app_router.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/theme/theme_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _InMemoryStarterStorage extends Fake implements StorageService {
  String? _theme;
  String? _locale;
  bool _notificationsEnabled = true;

  @override
  String? getTheme() => _theme;

  @override
  Future<void> saveTheme(String theme) async => _theme = theme;

  @override
  String? getSavedLocale() => _locale;

  @override
  String getLanguage() => _locale ?? 'en';

  @override
  Future<void> saveLanguage(String lang) async => _locale = lang;

  @override
  Future<void> saveLocale(String lang) => saveLanguage(lang);

  @override
  bool areNotificationsEnabled() => _notificationsEnabled;

  @override
  Future<void> setNotificationsEnabled(bool enabled) async =>
      _notificationsEnabled = enabled;
}

class _NoopNativeThemeBridge extends NativeThemeBridge {
  const _NoopNativeThemeBridge();

  @override
  Future<void> syncThemeMode(String mode) async {}
}

void main() {
  late _InMemoryStarterStorage storage;
  late ThemeCubit themeCubit;
  late LocaleCubit localeCubit;

  setUp(() async {
    await sl.reset();
    storage = _InMemoryStarterStorage();
    themeCubit = ThemeCubit(
      storageService: storage,
      nativeThemeBridge: const _NoopNativeThemeBridge(),
    );
    localeCubit = LocaleCubit(storageService: storage);

    sl.registerSingleton<StorageService>(storage);
    sl.registerSingleton<ThemeCubit>(themeCubit);
    sl.registerSingleton<LocaleCubit>(localeCubit);
  });

  tearDown(() async {
    await themeCubit.close();
    await localeCubit.close();
    await sl.reset();
  });

  testWidgets(
    'GreyboardApp renders Home & Settings showcase cleanly in English (LTR) and Arabic (RTL)',
    (tester) async {
      final router = AppRouter.createRouter(
        navigatorKey: GlobalKey<NavigatorState>(),
      );

      await tester.pumpWidget(GreyboardApp(router: router));
      await tester.pumpAndSettle();

      // Verify English LTR Home tab
      expect(
        Directionality.of(tester.element(find.byType(Scaffold).first)),
        equals(TextDirection.ltr),
      );
      expect(find.text('Home'), findsWidgets);

      // Navigate to Settings tab and verify AppearanceCard renders Light <-> OLED + signature palettes
      router.go(AppRouter.settingsPath);
      await tester.pumpAndSettle();
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('OLED'), findsOneWidget);
      expect(find.text('Dark Gray'), findsNothing);
      expect(find.text('Obsidian Plum'), findsOneWidget);
      expect(find.text('Warm Espresso'), findsOneWidget);
      expect(find.text('Midnight Nordic'), findsOneWidget);

      // Switch to Arabic (RTL) and verify directionality + localized Settings
      localeCubit.setLocale('ar');
      await tester.pumpAndSettle();
      expect(
        Directionality.of(tester.element(find.byType(Scaffold).first)),
        equals(TextDirection.rtl),
      );
      expect(find.text('الإعدادات'), findsWidgets);
    },
  );
}
