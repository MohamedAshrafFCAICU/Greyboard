import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/auth/app_lock_cubit.dart';
import 'package:grey_board/core/di/injection_container.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/l10n/locale_cubit.dart';
import 'package:grey_board/core/services/biometric_service.dart';
import 'package:grey_board/core/services/i_notification_service.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/theme/theme_cubit.dart';
import 'package:grey_board/core/widgets/settings/appearance_card.dart';
import 'package:grey_board/core/widgets/settings/biometric_lock_card.dart';
import 'package:grey_board/core/widgets/settings/notifications_preference_card.dart';
import 'package:grey_board/core/widgets/settings/preferences_section_group.dart';
import 'package:grey_board/features/auth/domain/entities/auth_session.dart';
import 'package:grey_board/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:grey_board/features/auth/presentation/bloc/auth_event.dart';
import 'package:grey_board/features/auth/presentation/bloc/auth_state.dart';
import 'package:grey_board/features/home/presentation/screens/profile_placeholder_screen.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _FakeStorage extends Fake implements StorageService {
  String? _theme = 'light';
  String? _locale = 'en';
  bool _notificationsEnabled = true;
  bool _biometricEnabled = false;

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

  @override
  bool isBiometricLockEnabled() => _biometricEnabled;

  @override
  Future<void> setBiometricLockEnabled(bool enabled) async =>
      _biometricEnabled = enabled;
}

class _NoopNativeThemeBridge extends NativeThemeBridge {
  const _NoopNativeThemeBridge();

  @override
  Future<void> syncThemeMode(String mode) async {}
}

class _FakeBiometricService implements IBiometricService {
  @override
  Future<bool> authenticate({
    required String localizedReason,
    bool biometricOnly = false,
    bool persistAcrossBackgrounding = true,
  }) async => true;

  @override
  Future<List<BiometricType>> getAvailableBiometrics() async => const [];

  @override
  Future<bool> isBiometricAvailable() async => true;
}

class _FakeNotificationService implements INotificationService {
  @override
  Future<bool> areNotificationsGranted() async => true;

  @override
  Future<void> cancel(int id) async {}

  @override
  Future<void> cancelAll() async {}

  @override
  String? consumePendingLaunchPayload() => null;

  @override
  Future<void> init({ValueChanged<String?>? onNotificationTap}) async {}

  @override
  Future<bool> openNotificationSettings() async => true;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAtUtc,
    String? payload,
  }) async {}

  @override
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {}
}

void main() {
  late _FakeStorage storage;
  late ThemeCubit themeCubit;
  late LocaleCubit localeCubit;
  late _MockAuthBloc authBloc;

  setUpAll(() {
    registerFallbackValue(const AuthLogoutRequested());
  });

  setUp(() async {
    await sl.reset();
    storage = _FakeStorage();
    themeCubit = ThemeCubit(
      storageService: storage,
      nativeThemeBridge: const _NoopNativeThemeBridge(),
    );
    localeCubit = LocaleCubit(storageService: storage);
    authBloc = _MockAuthBloc();
    when(() => authBloc.state).thenReturn(
      const AuthState(
        status: AuthStatus.authenticated,
        session: AuthSession(
          userId: 'u-1',
          userFullName: 'Omar Hassan',
          email: 'omar@fcai.edu.eg',
          role: 'User',
        ),
      ),
    );
    when(() => authBloc.stream).thenAnswer((_) => const Stream.empty());

    sl.registerSingleton<StorageService>(storage);
    sl.registerSingleton<ThemeCubit>(themeCubit);
    sl.registerSingleton<LocaleCubit>(localeCubit);
    sl.registerSingleton<AuthBloc>(authBloc);
  });

  tearDown(() async {
    await themeCubit.close();
    await localeCubit.close();
    await sl.reset();
  });

  Widget wrapProfile({
    Size size = const Size(390, 844),
    double textScale = 1.0,
    AppLockCubit? appLockCubit,
  }) {
    final providers = [
      BlocProvider<ThemeCubit>.value(value: themeCubit),
      BlocProvider<LocaleCubit>.value(value: localeCubit),
      BlocProvider<AuthBloc>.value(value: authBloc),
      if (appLockCubit != null)
        BlocProvider<AppLockCubit>.value(value: appLockCubit),
    ];

    return MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: MultiBlocProvider(
        providers: providers,
        child: BlocBuilder<LocaleCubit, Locale>(
          builder: (context, locale) {
            return BlocBuilder<ThemeCubit, ThemeState>(
              builder: (context, themeState) {
                return MaterialApp(
                  locale: locale,
                  supportedLocales: AppLocalizations.supportedLocales,
                  localizationsDelegates: appLocalizationsDelegates,
                  theme: themeState.themeData,
                  home: const Scaffold(body: ProfilePlaceholderScreen()),
                );
              },
            );
          },
        ),
      ),
    );
  }

  group('ProfilePlaceholderScreen', () {
    testWidgets(
      'embeds PreferencesSectionGroup without Open Settings and guards optional plugins',
      (tester) async {
        await tester.pumpWidget(wrapProfile());
        await tester.pumpAndSettle();

        expect(find.text('Omar Hassan'), findsOneWidget);
        expect(find.text('OH'), findsOneWidget);
        expect(find.text('\u2066omar@fcai.edu.eg\u2069'), findsOneWidget);
        expect(find.text('Role: User'), findsOneWidget);
        expect(find.text('Open Settings'), findsNothing);
        expect(find.byType(PreferencesSectionGroup), findsOneWidget);
        expect(find.byType(AppearanceCard), findsOneWidget);
        // Optional plug-ins not registered yet -> cleanly omitted.
        expect(find.byType(BiometricLockCard), findsNothing);
        expect(find.byType(NotificationsPreferenceCard), findsNothing);

        // Register optional plug-ins and rebuild.
        final appLockCubit = AppLockCubit(
          biometricService: _FakeBiometricService(),
          storageService: storage,
        );
        addTearDown(appLockCubit.close);
        sl.registerSingleton<AppLockCubit>(appLockCubit);
        sl.registerSingleton<INotificationService>(_FakeNotificationService());

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(wrapProfile(appLockCubit: appLockCubit));
        await tester.pumpAndSettle();

        expect(find.byType(BiometricLockCard), findsOneWidget);
        expect(find.byType(NotificationsPreferenceCard), findsOneWidget);
      },
    );

    testWidgets(
      'signature palettes start collapsed and expand smoothly when tapped',
      (tester) async {
        await tester.pumpWidget(wrapProfile());
        await tester.pumpAndSettle();

        expect(find.text('Light'), findsOneWidget);
        expect(find.text('OLED'), findsOneWidget);
        // Collapsed by default on Light theme.
        expect(find.text('Obsidian Plum'), findsNothing);
        expect(find.text('Warm Espresso'), findsNothing);
        expect(find.text('Midnight Nordic'), findsNothing);

        await tester.ensureVisible(
          find.byKey(const Key('signature_palettes_header')),
        );
        await tester.tap(find.byKey(const Key('signature_palettes_header')));
        await tester.pumpAndSettle();

        expect(find.text('Obsidian Plum'), findsOneWidget);
        expect(find.text('Warm Espresso'), findsOneWidget);
        expect(find.text('Midnight Nordic'), findsOneWidget);

        // Selecting a signature palette keeps Light/OLED unselected and updates theme.
        await tester.ensureVisible(find.text('Obsidian Plum'));
        await tester.tap(find.text('Obsidian Plum'));
        await tester.pumpAndSettle();
        expect(themeCubit.state.themeType, equals(AppThemeMode.obsidianPlum));

        // Collapse again and verify active palette pill stays visible in header.
        await tester.ensureVisible(
          find.byKey(const Key('signature_palettes_header')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('signature_palettes_header')));
        await tester.pumpAndSettle();
        expect(find.text('Obsidian Plum'), findsOneWidget);
        expect(find.text('Warm Espresso'), findsNothing);
      },
    );

    testWidgets(
      'inline language switch updates LocaleCubit immediately without modal sheet and fixes Arabic polish',
      (tester) async {
        final appLockCubit = AppLockCubit(
          biometricService: _FakeBiometricService(),
          storageService: storage,
        );
        addTearDown(appLockCubit.close);
        sl.registerSingleton<AppLockCubit>(appLockCubit);
        sl.registerSingleton<INotificationService>(_FakeNotificationService());

        await tester.pumpWidget(
          wrapProfile(
            size: const Size(390, 844),
            textScale: 1.2,
            appLockCubit: appLockCubit,
          ),
        );
        await tester.pumpAndSettle();

        final langToggle = find.byKey(const Key('language_segmented_button'));
        await tester.ensureVisible(langToggle);
        await tester.tap(find.text('العربية'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(localeCubit.state.languageCode, equals('ar'));
        expect(find.byType(BottomSheet), findsNothing);
        expect(find.text('المظهر واللغة'), findsOneWidget);
        expect(find.text('قفل التطبيق بالبصمة'), findsOneWidget);

        // Switch back to English via inline segment.
        await tester.ensureVisible(langToggle);
        await tester.tap(find.text('English'));
        await tester.pumpAndSettle();
        expect(localeCubit.state.languageCode, equals('en'));
      },
    );

    testWidgets('Logout confirmation dialog dispatches AuthLogoutRequested', (
      tester,
    ) async {
      await tester.pumpWidget(wrapProfile());
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Logout'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();

      expect(find.text('Sign out?'), findsOneWidget);
      await tester.tap(find.text('Logout').last);
      await tester.pumpAndSettle();

      verify(() => authBloc.add(const AuthLogoutRequested())).called(1);
    });

    testWidgets(
      'renders cleanly across mobile, tablet, and desktop breakpoints in EN and AR at 1.2x scale',
      (tester) async {
        final sizes = <Size>[
          const Size(390, 844),
          const Size(768, 1024),
          const Size(1280, 900),
        ];

        for (final size in sizes) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          localeCubit.setLanguage('en');
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(wrapProfile(size: size, textScale: 1.2));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          if (size.width >= 1024) {
            // Desktop uses constrained 2-column split layout.
            expect(
              find.byWidgetPredicate(
                (w) => w is ConstrainedBox && w.constraints.maxWidth == 1200,
              ),
              findsOneWidget,
            );
          }

          localeCubit.setLanguage('ar');
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(
            Directionality.of(
              tester.element(find.byType(ProfilePlaceholderScreen)),
            ),
            equals(TextDirection.rtl),
          );
        }
      },
    );
  });
}
