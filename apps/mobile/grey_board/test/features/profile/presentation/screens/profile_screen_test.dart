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
import 'package:grey_board/core/utils/media_url_resolver.dart';
import 'package:grey_board/core/widgets/settings/appearance_card.dart';
import 'package:grey_board/core/widgets/settings/biometric_lock_card.dart';
import 'package:grey_board/core/widgets/settings/notifications_preference_card.dart';
import 'package:grey_board/core/widgets/settings/preferences_section_group.dart';
import 'package:grey_board/features/auth/domain/entities/auth_session.dart';
import 'package:grey_board/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:grey_board/features/auth/presentation/bloc/auth_event.dart';
import 'package:grey_board/features/auth/presentation/bloc/auth_state.dart';
import 'package:grey_board/features/profile/domain/entities/avatar_upload_input.dart';
import 'package:grey_board/features/profile/domain/entities/user_profile.dart';
import 'package:grey_board/features/profile/domain/repositories/i_profile_repository.dart';
import 'package:grey_board/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:grey_board/features/profile/presentation/bloc/profile_event.dart';
import 'package:grey_board/features/profile/presentation/bloc/profile_state.dart';
import 'package:grey_board/features/profile/presentation/screens/profile_screen.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockProfileBloc extends MockBloc<ProfileEvent, ProfileState>
    implements ProfileBloc {}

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
  late _MockProfileBloc profileBloc;

  final baseProfile = UserProfile(
    userId: 'u-1',
    firstName: 'Omar',
    lastName: 'Hassan',
    email: 'omar@fcai.edu.eg',
    phoneNumber: '+201012345678',
    country: 'Egypt',
    dateOfBirth: DateTime(2001, 5, 14),
    title: 'Student',
  );

  setUpAll(() {
    registerFallbackValue(const AuthLogoutRequested());
    registerFallbackValue(const ProfileLoadRequested());
    registerFallbackValue(
      UpdateProfileParams(
        firstName: 'Omar',
        lastName: 'Hassan',
        country: 'Egypt',
        dateOfBirth: DateTime(2001, 5, 14),
      ),
    );
    registerFallbackValue(
      const AvatarUploadInput(filePath: 'a.jpg', fileName: 'a.jpg'),
    );
    registerFallbackValue(const ProfileAvatarDeleteRequested());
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
    profileBloc = _MockProfileBloc();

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

    when(() => profileBloc.state).thenReturn(
      ProfileState(status: ProfileStatus.loaded, profile: baseProfile),
    );
    when(() => profileBloc.stream).thenAnswer((_) => const Stream.empty());

    sl.registerSingleton<StorageService>(storage);
    sl.registerSingleton<ThemeCubit>(themeCubit);
    sl.registerSingleton<LocaleCubit>(localeCubit);
    sl.registerSingleton<AuthBloc>(authBloc);
    sl.registerSingleton<MediaUrlResolver>(const MediaUrlResolver());
    sl.registerFactory<ProfileBloc>(() => profileBloc);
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
    AvatarPickerCallback? pickAvatarImage,
  }) {
    final providers = [
      BlocProvider<ThemeCubit>.value(value: themeCubit),
      BlocProvider<LocaleCubit>.value(value: localeCubit),
      BlocProvider<AuthBloc>.value(value: authBloc),
      BlocProvider<ProfileBloc>.value(value: profileBloc),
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
                  home: Scaffold(
                    body: ProfileScreen(pickAvatarImage: pickAvatarImage),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  group('ProfileScreen', () {
    testWidgets(
      'displays profile details, embeds PreferencesSectionGroup, and guards optional plugins',
      (tester) async {
        await tester.pumpWidget(wrapProfile());
        await tester.pumpAndSettle();

        expect(find.text('Omar Hassan'), findsOneWidget);
        expect(find.text('OH'), findsOneWidget);
        expect(find.text('\u2066omar@fcai.edu.eg\u2069'), findsWidgets);
        expect(find.text('Role: User'), findsOneWidget);
        expect(find.text('Egypt'), findsOneWidget);
        expect(find.text('\u2066+201012345678\u2069'), findsOneWidget);
        expect(find.text('Open Settings'), findsNothing);
        expect(find.byType(PreferencesSectionGroup), findsOneWidget);
        expect(find.byType(AppearanceCard), findsOneWidget);
        expect(find.byType(BiometricLockCard), findsNothing);
        expect(find.byType(NotificationsPreferenceCard), findsNothing);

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
      'avatar sheet shows Gallery, Camera, and omits Remove Photo when pictureUrl is null',
      (tester) async {
        AvatarUploadInput? picked;
        await tester.pumpWidget(
          wrapProfile(
            pickAvatarImage: (_) async {
              picked = const AvatarUploadInput(
                filePath: 'pic.jpg',
                fileName: 'pic.jpg',
              );
              return picked;
            },
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('profile_avatar_edit_badge')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('avatar_action_gallery')), findsOneWidget);
        expect(find.byKey(const Key('avatar_action_camera')), findsOneWidget);
        expect(find.byKey(const Key('avatar_action_remove')), findsNothing);

        await tester.tap(find.byKey(const Key('avatar_action_gallery')));
        await tester.pumpAndSettle();

        verify(
          () => profileBloc.add(
            const ProfileAvatarUploadRequested(
              AvatarUploadInput(filePath: 'pic.jpg', fileName: 'pic.jpg'),
            ),
          ),
        ).called(1);
      },
    );

    testWidgets(
      'ProfileEditorSheet opens over root navigator, clears blank title/phone to null, and pops on update success',
      (tester) async {
        final streamController = StreamController<ProfileState>.broadcast();
        addTearDown(streamController.close);
        when(() => profileBloc.stream)
            .thenAnswer((_) => streamController.stream);

        await tester.pumpWidget(wrapProfile());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('profile_edit_button')));
        await tester.pumpAndSettle();

        expect(find.text('Edit Profile'), findsOneWidget);

        // Clear optional title and phone number -> should submit null (never "+20").
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Student'),
          '',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, '1012345678'),
          '',
        );
        await tester.pumpAndSettle();

        final saveBtn = find.byKey(const Key('profile_editor_save_button'));
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        final captured = verify(() => profileBloc.add(captureAny())).captured
            .whereType<ProfileUpdateSubmitted>()
            .single;
        expect(captured.params.title, isNull);
        expect(captured.params.phoneNumber, isNull);

        // Emit updateProfile success -> sheet pops cleanly.
        streamController.add(
          ProfileState(
            status: ProfileStatus.loaded,
            profile: baseProfile,
            actionOrigin: ProfileActionOrigin.updateProfile,
            actionMessage: 'profileUpdated',
            actionTimestamp: DateTime.now(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Edit Profile'), findsNothing);
      },
    );

    testWidgets(
      'signature palettes collapse/expand & inline language switch updates LocaleCubit',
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

        await tester.ensureVisible(
          find.byKey(const Key('signature_palettes_header')),
        );
        await tester.tap(find.byKey(const Key('signature_palettes_header')));
        await tester.pumpAndSettle();
        expect(find.text('Obsidian Plum'), findsOneWidget);

        final langToggle = find.byKey(const Key('language_segmented_button'));
        await tester.ensureVisible(langToggle);
        await tester.tap(find.text('العربية'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(localeCubit.state.languageCode, equals('ar'));
        expect(find.byType(BottomSheet), findsNothing);
        expect(find.text('المظهر واللغة'), findsOneWidget);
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
      'Logout renders inside Identity card with zero duplicate bottom Logout across breakpoints',
      (tester) async {
        const sizes = <Size>[Size(390, 844), Size(768, 1024), Size(1280, 900)];

        for (final size in sizes) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(wrapProfile(size: size));
          await tester.pumpAndSettle();

          final logoutFinder = find.byKey(
            const Key('profile_identity_logout_button'),
          );
          expect(logoutFinder, findsOneWidget);
          expect(find.text('Logout'), findsOneWidget);

          final logoutRect = tester.getRect(logoutFinder);
          final personalInfoRect = tester.getRect(
            find.text('Personal Information'),
          );
          if (size.width < 1024) {
            expect(logoutRect.bottom, lessThan(personalInfoRect.top));
          }
        }
      },
    );

    testWidgets(
      'avatar sheet dismisses immediately when tapping dimmed area above sheet',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(wrapProfile(size: const Size(390, 844)));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('profile_avatar_edit_badge')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('avatar_action_gallery')), findsOneWidget);

        await tester.tapAt(const Offset(200, 40));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('avatar_action_gallery')), findsNothing);
      },
    );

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
            Directionality.of(tester.element(find.byType(ProfileScreen))),
            equals(TextDirection.rtl),
          );
        }
      },
    );
  });
}
