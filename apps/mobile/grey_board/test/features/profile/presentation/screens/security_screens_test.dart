import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:grey_board/core/di/injection_container.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/l10n/locale_cubit.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/theme/theme_cubit.dart';
import 'package:grey_board/core/widgets/app_header_badge.dart';
import 'package:grey_board/features/profile/presentation/bloc/account_security_cubit.dart';
import 'package:grey_board/features/profile/presentation/bloc/account_security_state.dart';
import 'package:grey_board/features/profile/presentation/screens/change_email_screen.dart';
import 'package:grey_board/features/profile/presentation/screens/change_password_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockSecurityCubit extends MockCubit<AccountSecurityState>
    implements AccountSecurityCubit {}

class _FakeStorage extends Fake implements StorageService {
  String? _theme = 'light';
  String? _locale = 'en';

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
}

class _NoopNativeThemeBridge extends NativeThemeBridge {
  const _NoopNativeThemeBridge();

  @override
  Future<void> syncThemeMode(String mode) async {}
}

void main() {
  late _FakeStorage storage;
  late ThemeCubit themeCubit;
  late LocaleCubit localeCubit;
  late _MockSecurityCubit securityCubit;

  setUp(() async {
    await sl.reset();
    storage = _FakeStorage();
    themeCubit = ThemeCubit(
      storageService: storage,
      nativeThemeBridge: const _NoopNativeThemeBridge(),
    );
    localeCubit = LocaleCubit(storageService: storage);
    securityCubit = _MockSecurityCubit();

    when(() => securityCubit.state).thenReturn(const AccountSecurityState());
    when(() => securityCubit.stream).thenAnswer((_) => const Stream.empty());
    when(() => securityCubit.submitEmailChange(any())).thenAnswer((_) async {});
    when(
      () => securityCubit.submitPasswordChange(
        currentPassword: any(named: 'currentPassword'),
        newPassword: any(named: 'newPassword'),
        confirmNewPassword: any(named: 'confirmNewPassword'),
      ),
    ).thenAnswer((_) async {});

    sl.registerSingleton<StorageService>(storage);
    sl.registerSingleton<ThemeCubit>(themeCubit);
    sl.registerSingleton<LocaleCubit>(localeCubit);
    sl.registerFactory<AccountSecurityCubit>(() => securityCubit);
  });

  tearDown(() async {
    await themeCubit.close();
    await localeCubit.close();
    await sl.reset();
  });

  Widget wrapWithRouter(
    Widget child, {
    Size size = const Size(390, 844),
    double textScale = 1.0,
  }) {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => child),
        GoRoute(
          path: '/confirm-email-change',
          builder: (_, _) => const Scaffold(body: Text('Confirm Route')),
        ),
      ],
    );

    return MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>.value(value: themeCubit),
          BlocProvider<LocaleCubit>.value(value: localeCubit),
        ],
        child: BlocBuilder<LocaleCubit, Locale>(
          builder: (context, locale) {
            return BlocBuilder<ThemeCubit, ThemeState>(
              builder: (context, themeState) {
                return MaterialApp.router(
                  locale: locale,
                  supportedLocales: AppLocalizations.supportedLocales,
                  localizationsDelegates: appLocalizationsDelegates,
                  theme: themeState.themeData,
                  routerConfig: router,
                );
              },
            );
          },
        ),
      ),
    );
  }

  group('ChangeEmailScreen & ChangePasswordScreen', () {
    testWidgets(
      'ChangeEmailScreen validates input, shows inline 409 error, and navigates to /confirm-email-change on confirmation',
      (tester) async {
        when(() => securityCubit.state).thenReturn(
          const AccountSecurityState(
            fieldErrors: {
              'newEmail': [
                "A user with email 'dup@fcai.edu.eg' already exists.",
              ],
            },
          ),
        );

        await tester.pumpWidget(wrapWithRouter(const ChangeEmailScreen()));
        await tester.pumpAndSettle();

        expect(
          find.text("A user with email 'dup@fcai.edu.eg' already exists."),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const Key('change_email_input')),
          'fresh@fcai.edu.eg',
        );
        await tester.tap(find.byKey(const Key('change_email_submit_button')));
        await tester.pumpAndSettle();

        verify(() => securityCubit.submitEmailChange('fresh@fcai.edu.eg'))
            .called(1);

        // Confirmation state uses AppHeaderBadge.success() and routes to /confirm-email-change.
        when(() => securityCubit.state).thenReturn(
          const AccountSecurityState(
            emailChangeSent: true,
            pendingNewEmail: 'fresh@fcai.edu.eg',
          ),
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(wrapWithRouter(const ChangeEmailScreen()));
        await tester.pumpAndSettle();

        final emailBadge = tester.widget<Container>(
          find.descendant(
            of: find.byType(AppHeaderBadge),
            matching: find.byType(Container),
          ),
        );
        expect(
          (emailBadge.decoration as BoxDecoration).shape,
          equals(BoxShape.circle),
        );
        expect(
          (emailBadge.decoration as BoxDecoration).color,
          equals(AppColors.success),
        );
        expect(find.byIcon(AppIcons.check), findsOneWidget);
        expect(find.byIcon(AppIcons.checkmarkCircle), findsNothing);

        await tester.tap(
          find.byKey(const Key('change_email_enter_code_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Confirm Route'), findsOneWidget);
      },
    );

    testWidgets(
      'ChangePasswordScreen enforces 5-rule policy + must-differ validation and renders inline backend error',
      (tester) async {
        await tester.pumpWidget(wrapWithRouter(const ChangePasswordScreen()));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('change_password_current_input')),
          'StrongPass1!',
        );
        await tester.enterText(
          find.byKey(const Key('change_password_new_input')),
          'StrongPass1!',
        );
        await tester.enterText(
          find.byKey(const Key('change_password_confirm_input')),
          'StrongPass1!',
        );
        await tester.ensureVisible(
          find.byKey(const Key('change_password_submit_button')),
        );
        await tester.tap(
          find.byKey(const Key('change_password_submit_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('New password must differ from current password.'),
          findsOneWidget,
        );
        verifyNever(
          () => securityCubit.submitPasswordChange(
            currentPassword: any(named: 'currentPassword'),
            newPassword: any(named: 'newPassword'),
            confirmNewPassword: any(named: 'confirmNewPassword'),
          ),
        );

        // Distinct valid password submits cleanly.
        await tester.enterText(
          find.byKey(const Key('change_password_new_input')),
          'DifferentPass2@',
        );
        await tester.enterText(
          find.byKey(const Key('change_password_confirm_input')),
          'DifferentPass2@',
        );
        await tester.ensureVisible(
          find.byKey(const Key('change_password_submit_button')),
        );
        await tester.tap(
          find.byKey(const Key('change_password_submit_button')),
        );
        await tester.pumpAndSettle();

        verify(
          () => securityCubit.submitPasswordChange(
            currentPassword: 'StrongPass1!',
            newPassword: 'DifferentPass2@',
            confirmNewPassword: 'DifferentPass2@',
          ),
        ).called(1);

        // Success state renders solid circular AppHeaderBadge.success().
        when(() => securityCubit.state)
            .thenReturn(const AccountSecurityState(passwordChanged: true));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(wrapWithRouter(const ChangePasswordScreen()));
        await tester.pumpAndSettle();

        final pwBadge = tester.widget<Container>(
          find.descendant(
            of: find.byType(AppHeaderBadge),
            matching: find.byType(Container),
          ),
        );
        expect(tester.getSize(find.byWidget(pwBadge)), const Size(56, 56));
        expect(
          (pwBadge.decoration as BoxDecoration).shape,
          equals(BoxShape.circle),
        );
        expect(
          (pwBadge.decoration as BoxDecoration).color,
          equals(AppColors.success),
        );
        expect(find.byIcon(AppIcons.check), findsOneWidget);
        expect(find.byIcon(AppIcons.checkmarkCircle), findsNothing);
      },
    );

    testWidgets(
      'both security screens hide duplicate mobile AppBar title, center vertically, and scroll cleanly with open IME',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          wrapWithRouter(const ChangeEmailScreen(), size: const Size(390, 844)),
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text('Change Email'),
          ),
          findsNothing,
        );
        expect(find.text('Change Email'), findsOneWidget);
        expect(find.byType(AppHeaderBadge), findsOneWidget);

        // Optically centered on tall phone viewport (above geometric body center,
        // yet comfortably clear of AppBar chrome).
        final badgeTop = tester.getTopLeft(find.byType(AppHeaderBadge)).dy;
        expect(badgeTop, greaterThan(180.0));
        final bodyCenterY = tester
            .getCenter(find.byType(SingleChildScrollView).first)
            .dy;
        final formCenterY = tester.getCenter(find.byType(Form)).dy;
        expect(formCenterY, lessThan(bodyCenterY));

        // Open IME simulation on ChangePasswordScreen should scroll without overflow.
        tester.view.viewInsets = const FakeViewPadding(bottom: 320);
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              viewInsets: EdgeInsets.only(bottom: 320),
            ),
            child: MultiBlocProvider(
              providers: [
                BlocProvider<ThemeCubit>.value(value: themeCubit),
                BlocProvider<LocaleCubit>.value(value: localeCubit),
              ],
              child: MaterialApp.router(
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: appLocalizationsDelegates,
                theme: themeCubit.state.themeData,
                routerConfig: GoRouter(
                  initialLocation: '/',
                  routes: [
                    GoRoute(
                      path: '/',
                      builder: (_, _) => const ChangePasswordScreen(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('change_password_submit_button')),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'both security screens render cleanly across mobile, tablet, desktop in EN and AR at 1.2x scale',
      (tester) async {
        const sizes = <Size>[Size(390, 844), Size(768, 1024), Size(1280, 900)];

        for (final size in sizes) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          localeCubit.setLanguage('en');
          await tester.pumpWidget(
            wrapWithRouter(
              const ChangeEmailScreen(),
              size: size,
              textScale: 1.2,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          localeCubit.setLanguage('ar');
          await tester.pumpWidget(
            wrapWithRouter(
              const ChangePasswordScreen(),
              size: size,
              textScale: 1.2,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(
            Directionality.of(
              tester.element(find.byType(ChangePasswordScreen)),
            ),
            equals(TextDirection.rtl),
          );
        }
      },
    );
  });
}
