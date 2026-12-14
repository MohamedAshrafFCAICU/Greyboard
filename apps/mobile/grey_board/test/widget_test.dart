import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/app.dart';
import 'package:grey_board/core/auth/i_session_controller.dart';
import 'package:grey_board/core/di/injection_container.dart';
import 'package:grey_board/core/l10n/locale_cubit.dart';
import 'package:grey_board/core/routing/app_router.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/theme/theme_cubit.dart';
import 'package:grey_board/features/auth/domain/entities/auth_session.dart';
import 'package:grey_board/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:grey_board/features/auth/presentation/bloc/auth_event.dart';
import 'package:grey_board/features/auth/presentation/bloc/auth_session_controller.dart';
import 'package:grey_board/features/auth/presentation/bloc/auth_state.dart';
import 'package:grey_board/features/courses/presentation/bloc/courses_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/courses_event.dart';
import 'package:grey_board/features/courses/presentation/bloc/courses_state.dart';
import 'package:grey_board/features/profile/domain/entities/user_profile.dart';
import 'package:grey_board/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:grey_board/features/profile/presentation/bloc/profile_event.dart';
import 'package:grey_board/features/profile/presentation/bloc/profile_state.dart';
import 'package:grey_board/features/profile/presentation/screens/profile_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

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

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockProfileBloc extends MockBloc<ProfileEvent, ProfileState>
    implements ProfileBloc {}

class _MockCoursesBloc extends MockBloc<CoursesEvent, CoursesState>
    implements CoursesBloc {}

void main() {
  late _InMemoryStarterStorage storage;
  late ThemeCubit themeCubit;
  late LocaleCubit localeCubit;
  late _MockAuthBloc authBloc;
  late _MockProfileBloc profileBloc;
  late _MockCoursesBloc coursesBloc;

  setUpAll(() {
    registerFallbackValue(const AuthFeedbackCleared());
    registerFallbackValue(const ProfileLoadRequested());
    registerFallbackValue(const CoursesLoadRequested());
  });

  setUp(() async {
    await sl.reset();
    storage = _InMemoryStarterStorage();
    themeCubit = ThemeCubit(
      storageService: storage,
      nativeThemeBridge: const _NoopNativeThemeBridge(),
    );
    localeCubit = LocaleCubit(storageService: storage);
    authBloc = _MockAuthBloc();
    profileBloc = _MockProfileBloc();
    coursesBloc = _MockCoursesBloc();

    when(() => authBloc.state).thenReturn(
      const AuthState(
        status: AuthStatus.authenticated,
        session: AuthSession(
          userId: 'u-1',
          userFullName: 'Student One',
          email: 's1@fcai.edu.eg',
          role: 'User',
        ),
      ),
    );
    when(() => authBloc.stream).thenAnswer((_) => const Stream.empty());

    when(() => profileBloc.state).thenReturn(
      const ProfileState(
        status: ProfileStatus.loaded,
        profile: UserProfile(
          userId: 'u-1',
          firstName: 'Student',
          lastName: 'One',
          email: 's1@fcai.edu.eg',
          country: 'Egypt',
        ),
      ),
    );
    when(() => profileBloc.stream).thenAnswer((_) => const Stream.empty());

    when(() => coursesBloc.state)
        .thenReturn(const CoursesState(status: CoursesStatus.loaded));
    when(() => coursesBloc.stream).thenAnswer((_) => const Stream.empty());

    sl.registerSingleton<StorageService>(storage);
    sl.registerSingleton<ThemeCubit>(themeCubit);
    sl.registerSingleton<LocaleCubit>(localeCubit);
    sl.registerSingleton<AuthBloc>(authBloc);
    sl.registerSingleton<ISessionController>(AuthSessionController(authBloc));
    sl.registerFactory<ProfileBloc>(() => profileBloc);
    sl.registerFactory<CoursesBloc>(() => coursesBloc);
  });

  tearDown(() async {
    await themeCubit.close();
    await localeCubit.close();
    await sl.reset();
  });

  testWidgets(
    'GreyboardApp renders User Shell without AppBar Settings gear & embeds Settings in Profile in EN and AR',
    (tester) async {
      final router = AppRouter.createRouter(
        authBloc: authBloc,
        navigatorKey: GlobalKey<NavigatorState>(),
      );

      await tester.pumpWidget(GreyboardApp(router: router));
      await tester.pumpAndSettle();

      // Verify English LTR Courses tab & no Settings gear icon in User AppBar.
      expect(
        Directionality.of(tester.element(find.byType(Scaffold).first)),
        equals(TextDirection.ltr),
      );
      expect(find.text('Courses'), findsWidgets);
      expect(find.byIcon(AppIcons.notifications), findsOneWidget);
      expect(find.byIcon(AppIcons.settings), findsNothing);

      // Navigate via Profile tab and verify embedded AppearanceCard & inline language switch.
      await tester.tap(find.byIcon(AppIcons.profile));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('Open Settings'), findsNothing);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('OLED'), findsOneWidget);
      expect(find.text('Dark Gray'), findsNothing);
      // Signature palettes collapsed initially.
      expect(find.text('Obsidian Plum'), findsNothing);

      await tester.ensureVisible(
        find.byKey(const Key('signature_palettes_header')),
      );
      await tester.tap(find.byKey(const Key('signature_palettes_header')));
      await tester.pumpAndSettle();
      expect(find.text('Obsidian Plum'), findsOneWidget);
      expect(find.text('Warm Espresso'), findsOneWidget);
      expect(find.text('Midnight Nordic'), findsOneWidget);

      // Switch to Arabic (RTL) directly via inline segmented control.
      final profileScrollable = find.descendant(
        of: find.byType(ProfileScreen),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('language_segmented_button')),
        200,
        scrollable: profileScrollable,
      );
      await tester.drag(profileScrollable, const Offset(0, -160));
      await tester.pumpAndSettle();
      await tester.tap(find.text('العربية'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(
        Directionality.of(tester.element(find.byType(Scaffold).first)),
        equals(TextDirection.rtl),
      );
      expect(find.text('المظهر واللغة'), findsOneWidget);

      // Verify standalone /settings route still works for Admin continuity.
      router.go(AppRouter.settingsPath);
      await tester.pumpAndSettle();
      expect(find.text('الإعدادات'), findsWidgets);
    },
  );
}
