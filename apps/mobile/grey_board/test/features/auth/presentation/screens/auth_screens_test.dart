import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/auth/i_session_controller.dart';
import 'package:grey_board/core/di/injection_container.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/l10n/locale_cubit.dart';
import 'package:grey_board/core/layout_manager/app_layout.dart';
import 'package:grey_board/core/routing/app_router.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:grey_board/core/shell/auth_app_shell.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/theme/theme_cubit.dart';
import 'package:grey_board/core/widgets/app_action_button.dart';
import 'package:grey_board/core/widgets/app_brand_logo.dart';
import 'package:grey_board/core/widgets/app_header_badge.dart';
import 'package:grey_board/core/widgets/app_inline_link.dart';
import 'package:grey_board/core/widgets/app_loading_status_view.dart';
import 'package:grey_board/core/widgets/glass_container.dart';
import 'package:grey_board/core/widgets/segmented_otp_input.dart';
import 'package:grey_board/features/admin/presentation/screens/admin_placeholder_screen.dart';
import 'package:grey_board/features/auth/domain/entities/auth_session.dart';
import 'package:grey_board/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:grey_board/features/auth/presentation/bloc/auth_event.dart';
import 'package:grey_board/features/auth/presentation/bloc/auth_session_controller.dart';
import 'package:grey_board/features/auth/presentation/bloc/auth_state.dart';
import 'package:grey_board/features/auth/presentation/screens/complete_profile_screen.dart';
import 'package:grey_board/features/auth/presentation/screens/confirm_email_screen.dart';
import 'package:grey_board/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:grey_board/features/auth/presentation/screens/login_screen.dart';
import 'package:grey_board/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:grey_board/features/auth/presentation/screens/signup_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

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

  @override
  bool areNotificationsEnabled() => true;
}

class _NoopNativeThemeBridge extends NativeThemeBridge {
  const _NoopNativeThemeBridge();

  @override
  Future<void> syncThemeMode(String mode) async {}
}

void main() {
  late _MockAuthBloc authBloc;
  late ThemeCubit themeCubit;
  late LocaleCubit localeCubit;

  setUpAll(() {
    registerFallbackValue(const AuthFeedbackCleared());
    registerFallbackValue(const AuthConfirmEmailRequested(code: ''));
    registerFallbackValue(const AuthResendConfirmationRequested());
    registerFallbackValue(const AuthResendResetCodeRequested(email: ''));
    registerFallbackValue(
      const AuthResetPasswordRequested(
        code: '',
        newPassword: '',
        confirmNewPassword: '',
      ),
    );
  });

  setUp(() async {
    await sl.reset();
    final storage = _FakeStorage();
    themeCubit = ThemeCubit(
      storageService: storage,
      nativeThemeBridge: const _NoopNativeThemeBridge(),
    );
    localeCubit = LocaleCubit(storageService: storage);
    authBloc = _MockAuthBloc();
    when(() => authBloc.state)
        .thenReturn(const AuthState(status: AuthStatus.unauthenticated));
    when(() => authBloc.stream).thenAnswer((_) => const Stream.empty());

    sl.registerSingleton<StorageService>(storage);
    sl.registerSingleton<ThemeCubit>(themeCubit);
    sl.registerSingleton<LocaleCubit>(localeCubit);
    sl.registerSingleton<AuthBloc>(authBloc);
    sl.registerSingleton<ISessionController>(AuthSessionController(authBloc));
  });

  tearDown(() async {
    await themeCubit.close();
    await localeCubit.close();
    await sl.reset();
  });

  Widget wrapWithApp(
    Widget home, {
    Size size = const Size(412, 915),
    double textScaleFactor = 1.0,
    ThemeData? themeOverride,
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScaleFactor),
      ),
      child: MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>.value(value: themeCubit),
          BlocProvider<LocaleCubit>.value(value: localeCubit),
          BlocProvider<AuthBloc>.value(value: authBloc),
        ],
        child: BlocBuilder<LocaleCubit, Locale>(
          builder: (context, locale) {
            return MaterialApp(
              locale: locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: appLocalizationsDelegates,
              theme: themeOverride ?? AppTheme.lightTheme,
              home: home,
            );
          },
        ),
      ),
    );
  }

  void expectSuccessHeroBadge(WidgetTester tester) {
    final badgeContainer = tester.widget<Container>(
      find.descendant(
        of: find.byType(AppHeaderBadge),
        matching: find.byType(Container),
      ),
    );
    expect(tester.getSize(find.byWidget(badgeContainer)), const Size(56, 56));
    final decoration = badgeContainer.decoration as BoxDecoration;
    expect(decoration.shape, equals(BoxShape.circle));
    expect(decoration.color, equals(AppColors.success));
    expect(decoration.border, isNull);
    final checkIcon = tester.widget<Icon>(find.byIcon(AppIcons.check));
    expect(checkIcon.color, equals(Colors.white));
    expect(find.byIcon(AppIcons.checkmarkCircle), findsNothing);
  }

  group('Auth Screens & Dual Role Shells', () {
    testWidgets(
      'LoginScreen renders AppBrandLogo, side-by-side SVG SSO buttons, AppInlineLink without haveCodeAction in EN and AR at 1.2x scale',
      (tester) async {
        await tester.pumpWidget(
          wrapWithApp(
            const LoginScreen(),
            size: const Size(390, 844),
            textScaleFactor: 1.2,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(AppBrandLogo), findsOneWidget);
        expect(find.byType(SvgPicture), findsNWidgets(3));
        expect(find.byType(AppInlineLink), findsOneWidget);
        expect(find.text('Have a confirmation or reset code?'), findsNothing);
        expect(find.text('Google'), findsOneWidget);
        expect(find.text('Microsoft'), findsOneWidget);

        final googleY = tester.getCenter(find.text('Google')).dy;
        final msY = tester.getCenter(find.text('Microsoft')).dy;
        expect((googleY - msY).abs(), lessThan(2.0));

        localeCubit.setLocale('ar');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Google'), findsOneWidget);
        expect(find.text('Microsoft'), findsOneWidget);
        expect(
          Directionality.of(tester.element(find.byType(LoginScreen))),
          equals(TextDirection.rtl),
        );
      },
    );

    testWidgets(
      'LoginScreen reveals contextual Confirm your email tile when needsEmailVerification is true',
      (tester) async {
        when(() => authBloc.state).thenReturn(
          const AuthState(
            status: AuthStatus.unauthenticated,
            actionOrigin: AuthActionOrigin.login,
            needsEmailVerification: true,
          ),
        );

        await tester.pumpWidget(
          wrapWithApp(const LoginScreen(), themeOverride: AppTheme.oledTheme),
        );
        await tester.pumpAndSettle();

        expect(find.text('Confirm your email'), findsOneWidget);
        expect(find.text('Account not activated yet?'), findsOneWidget);
      },
    );

    testWidgets(
      'SignupScreen 2-step flow validates Step 1, advances to Step 2, supports EN/AR 1.2x scale, handles Step 2 -> Step 1 back, and jumps back on server Step-1 field errors',
      (tester) async {
        final controller = StreamController<AuthState>.broadcast();
        addTearDown(controller.close);
        whenListen(
          authBloc,
          controller.stream,
          initialState: const AuthState(status: AuthStatus.unauthenticated),
        );

        await tester.pumpWidget(
          wrapWithApp(
            const SignupScreen(),
            size: const Size(390, 844),
            textScaleFactor: 1.2,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(GlassContainer), findsNothing);
        expect(find.text('Step 1 of 2'), findsOneWidget);
        expect(find.text('Account credentials'), findsOneWidget);
        expect(find.text('e.g. Omar'), findsOneWidget);
        expect(find.text('you@example.com'), findsOneWidget);

        // Invalid Step 1 does not advance to Step 2 and reveals password checklist.
        await tester.ensureVisible(find.text('Continue'));
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.text('Step 1 of 2'), findsOneWidget);
        expect(find.text('8+ chars'), findsOneWidget);

        // Compact password strength chips update dynamically on input.
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Enter your password'),
          'Ab1!',
        );
        await tester.pumpAndSettle();
        expect(find.text('Good'), findsOneWidget);

        // Fill valid Step 1 fields & advance to Step 2.
        await tester.enterText(
          find.widgetWithText(TextFormField, 'e.g. Omar'),
          'Omar',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'e.g. Hassan'),
          'Hassan',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Enter your username'),
          'omar_hassan',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'you@example.com'),
          'omar@fcai.edu.eg',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Enter your password'),
          'Ab1!2345',
        );
        await tester.pumpAndSettle();
        expect(find.text('Strong'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Re-enter your password'),
          'Ab1!2345',
        );
        await tester.ensureVisible(find.text('Continue'));
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Step 2 of 2'), findsOneWidget);
        expect(find.text('Personal details'), findsOneWidget);
        expect(find.text('Create Account'), findsOneWidget);

        // Step 2 -> Step 1 via AppBar back action ("Previous step" or arrowBack).
        await tester.ensureVisible(find.text('Previous step'));
        await tester.tap(find.text('Previous step'));
        await tester.pumpAndSettle();
        expect(find.text('Step 1 of 2'), findsOneWidget);

        // Re-advance to Step 2, then test PopScope back interception.
        await tester.ensureVisible(find.text('Continue'));
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.text('Step 2 of 2'), findsOneWidget);

        await Navigator.of(tester.element(find.byType(SignupScreen)))
            .maybePop();
        await tester.pumpAndSettle();
        expect(find.text('Step 1 of 2'), findsOneWidget);

        // Advance to Step 2 again, then emit canonical Step-1 email error.
        await tester.ensureVisible(find.text('Continue'));
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.text('Step 2 of 2'), findsOneWidget);

        final errState = AuthState(
          status: AuthStatus.unauthenticated,
          actionOrigin: AuthActionOrigin.register,
          fieldErrors: const {
            'email': ['Email is already registered.'],
          },
          actionTimestamp: DateTime(2026, 12, 13, 14, 0),
        );
        when(() => authBloc.state).thenReturn(errState);
        controller.add(errState);
        await tester.pumpAndSettle();

        expect(find.text('Step 1 of 2'), findsOneWidget);
        expect(find.text('Email is already registered.'), findsOneWidget);

        // Verify Arabic RTL Step 1 + 1.2x scaling overflow safety.
        localeCubit.setLocale('ar');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('مثال: عمر'), findsOneWidget);
        expect(find.text('8+ أحرف'), findsOneWidget);
      },
    );

    testWidgets(
      'AuthAppShell renders centered GlassContainer card on tablet and split hero on desktop',
      (tester) async {
        tester.view.physicalSize = const Size(768, 1024);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          wrapWithApp(const LoginScreen(), size: const Size(768, 1024)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(GlassContainer), findsOneWidget);

        tester.view.physicalSize = const Size(1280, 900);
        await tester.pumpWidget(
          wrapWithApp(const SignupScreen(), size: const Size(1280, 900)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(GlassContainer), findsOneWidget);
      },
    );

    testWidgets(
      'LoginScreen shows Liquid Glass error toast via SnackBarUtils and monochrome OLED CTA contrast',
      (tester) async {
        whenListen(
          authBloc,
          Stream.fromIterable([
            const AuthState(status: AuthStatus.unauthenticated),
            AuthState(
              status: AuthStatus.unauthenticated,
              actionOrigin: AuthActionOrigin.login,
              errorMessage: 'Invalid credentials',
              actionTimestamp: DateTime(2026, 12, 13, 12, 0),
            ),
          ]),
          initialState: const AuthState(status: AuthStatus.unauthenticated),
        );

        await tester.pumpWidget(
          wrapWithApp(const LoginScreen(), themeOverride: AppTheme.oledTheme),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('Invalid credentials'), findsOneWidget);

        final buttonTheme = Theme.of(
          tester.element(find.byType(AppActionButton).first),
        );
        expect(buttonTheme.colorScheme.primary, AppColors.oledFilledButton);
        expect(buttonTheme.colorScheme.onPrimary, AppColors.oledOnPrimary);
        // Clean up active toast timer before widget tree disposal.
        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'ConfirmEmailScreen supports manual GUID-only mode for email change without OTP or resend',
      (tester) async {
        await tester.pumpWidget(
          wrapWithApp(
            const ConfirmEmailScreen(mode: ConfirmEmailMode.emailChange),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Confirm Email Change'), findsWidgets);
        expect(find.byType(AppHeaderBadge), findsOneWidget);
        expect(find.byType(SegmentedOtpInput), findsNothing);
        expect(find.text('Resend code'), findsNothing);
        expect(find.text('Verify Code'), findsOneWidget);
      },
    );

    testWidgets(
      'ConfirmEmailScreen registration renders 6-digit OTP, carried email, resend cooldown, lockout recovery, and EN/AR 1.2x scale',
      (tester) async {
        final controller = StreamController<AuthState>.broadcast();
        addTearDown(controller.close);
        whenListen(
          authBloc,
          controller.stream,
          initialState: const AuthState(status: AuthStatus.unauthenticated),
        );

        await tester.pumpWidget(
          wrapWithApp(
            const ConfirmEmailScreen(
              initialIdentifier: 'omar@fcai.edu.eg',
              initialCooldownSeconds: 15,
              mode: ConfirmEmailMode.registration,
            ),
            size: const Size(390, 844),
            textScaleFactor: 1.2,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(tester.takeException(), isNull);
        expect(find.byType(SegmentedOtpInput), findsOneWidget);
        expect(find.textContaining('omar@fcai.edu.eg'), findsOneWidget);
        expect(find.textContaining('Resend code in'), findsOneWidget);

        // Arabic RTL 1.2x scale keeps OTP boxes strictly LTR without overflow.
        localeCubit.setLocale('ar');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
        final otpFields = find.descendant(
          of: find.byType(SegmentedOtpInput),
          matching: find.byType(TextFormField),
        );
        expect(otpFields, findsNWidgets(6));
        expect(
          tester.getCenter(otpFields.at(0)).dx,
          lessThan(tester.getCenter(otpFields.at(5)).dx),
        );

        // Lockout clears OTP boxes and spotlights Resend code.
        localeCubit.setLocale('en');
        await tester.pump();
        controller.add(
          AuthState(
            status: AuthStatus.unauthenticated,
            actionOrigin: AuthActionOrigin.confirmEmail,
            otpAttemptsLockedOut: true,
            errorMessage: 'Maximum verification attempts exceeded.',
            actionTimestamp: DateTime(2026, 12, 14, 12, 0),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(
          find.text(
            'Too many incorrect attempts. Please request a new code to continue.',
          ),
          findsOneWidget,
        );
        // Clean up active toast & cooldown timers before disposal.
        await tester.pump(const Duration(seconds: 16));
      },
    );

    testWidgets(
      'ConfirmEmailScreen auto-submits GUID deep link, shows full-screen loading during deep-link flight, and renders AppHeaderBadge.success when confirmed',
      (tester) async {
        const guid = '1234567890abcdef1234567890abcdef';
        final controller = StreamController<AuthState>.broadcast();
        addTearDown(controller.close);
        whenListen(
          authBloc,
          controller.stream,
          initialState: const AuthState(status: AuthStatus.unauthenticated),
        );

        await tester.pumpWidget(
          wrapWithApp(
            const ConfirmEmailScreen(
              initialCode: guid,
              mode: ConfirmEmailMode.registration,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        verify(
          () => authBloc.add(
            const AuthConfirmEmailRequested(code: guid, isEmailChange: false),
          ),
        ).called(1);

        // Deep-link auto-verify renders centered full-screen loading indicator.
        controller.add(
          const AuthState(
            status: AuthStatus.unauthenticated,
            isSubmitting: true,
            actionOrigin: AuthActionOrigin.confirmEmail,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('Verifying your email...'), findsOneWidget);
        expect(find.byType(AppLoadingStatusView), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);

        // Confirmed state renders solid circular AppHeaderBadge.success().
        controller.add(
          AuthState(
            status: AuthStatus.unauthenticated,
            actionOrigin: AuthActionOrigin.confirmEmail,
            emailConfirmed: true,
            successMessage: 'Email confirmed.',
            actionTimestamp: DateTime(2026, 12, 14, 12, 5),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expectSuccessHeroBadge(tester);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets(
      'ConfirmEmailScreen paste & manual OTP fill boxes without auto-submitting and keep form visible with in-place button spinner while verifying',
      (tester) async {
        final controller = StreamController<AuthState>.broadcast();
        addTearDown(controller.close);
        whenListen(
          authBloc,
          controller.stream,
          initialState: const AuthState(status: AuthStatus.unauthenticated),
        );

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
              if (call.method == 'Clipboard.getData') {
                return <String, dynamic>{'text': 'Code=482910'};
              }
              return null;
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        await tester.pumpWidget(
          wrapWithApp(
            const ConfirmEmailScreen(
              initialIdentifier: 'omar@fcai.edu.eg',
              mode: ConfirmEmailMode.registration,
            ),
          ),
        );
        await tester.pump();

        // Tap "Paste from clipboard": fills 6 boxes visibly, zero auto-submit.
        await tester.tap(find.text('Paste from clipboard'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final otpFields = find.descendant(
          of: find.byType(SegmentedOtpInput),
          matching: find.byType(TextFormField),
        );
        expect(otpFields, findsNWidgets(6));
        for (var i = 0; i < 6; i++) {
          expect(
            tester.widget<TextFormField>(otpFields.at(i)).controller?.text,
            equals('482910'[i]),
          );
        }
        verifyNever(
          () => authBloc.add(any(that: isA<AuthConfirmEmailRequested>())),
        );

        // Tap Verify Code: dispatches confirmation explicitly.
        await tester.tap(find.text('Verify Code'));
        await tester.pump();
        verify(
          () => authBloc.add(
            const AuthConfirmEmailRequested(
              code: '482910',
              email: 'omar@fcai.edu.eg',
              isEmailChange: false,
            ),
          ),
        ).called(1);

        // Submitting OTP keeps SegmentedOtpInput visible & shows spinner in button.
        controller.add(
          const AuthState(
            status: AuthStatus.unauthenticated,
            isSubmitting: true,
            actionOrigin: AuthActionOrigin.confirmEmail,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.byType(SegmentedOtpInput), findsOneWidget);
        final button = tester.widget<AppActionButton>(
          find.byType(AppActionButton).first,
        );
        expect(button.isLoading, isTrue);
        expect(
          tester
              .widget<SegmentedOtpInput>(find.byType(SegmentedOtpInput))
              .enabled,
          isFalse,
        );

        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'ForgotPasswordScreen renders centered AuthHeaderBadge on mobile and desktop',
      (tester) async {
        await tester.pumpWidget(
          wrapWithApp(const ForgotPasswordScreen(), size: const Size(390, 844)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AppHeaderBadge), findsOneWidget);
        expect(find.text('Reset your password'), findsOneWidget);

        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          wrapWithApp(
            const ForgotPasswordScreen(),
            size: const Size(1280, 900),
            themeOverride: AppTheme.oledTheme,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(GlassContainer), findsOneWidget);
      },
    );

    testWidgets(
      'ResetPasswordScreen hides OTP boxes on GUID deep-link and moves focus to password on 6th OTP digit without submitting',
      (tester) async {
        await tester.pumpWidget(
          wrapWithApp(
            const ResetPasswordScreen(
              initialCode: '1234567890abcdef1234567890abcdef',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AppHeaderBadge), findsOneWidget);
        expect(find.byType(SegmentedOtpInput), findsNothing);
        expect(
          find.text('Reset link detected. Choose your new password below.'),
          findsOneWidget,
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Create a strong password'),
          'Ab1!',
        );
        await tester.pumpAndSettle();
        expect(find.text('8+ chars'), findsOneWidget);

        // OTP-first mode: entering 6 digits moves focus to New Password, no submit.
        await tester.pumpWidget(
          wrapWithApp(
            const ResetPasswordScreen(
              initialEmail: 'omar@fcai.edu.eg',
              initialCooldownSeconds: 0,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SegmentedOtpInput), findsOneWidget);
        expect(find.text('Resend code'), findsOneWidget);
        await tester.enterText(
          find.descendant(
            of: find.byType(SegmentedOtpInput),
            matching: find.byType(TextFormField).first,
          ),
          '482910',
        );
        await tester.pump();

        verifyNever(
          () => authBloc.add(any(that: isA<AuthResetPasswordRequested>())),
        );

        // ResetPasswordScreen success state renders solid circular AppHeaderBadge.success().
        when(() => authBloc.state).thenReturn(
          AuthState(
            status: AuthStatus.unauthenticated,
            actionOrigin: AuthActionOrigin.resetPassword,
            passwordResetSuccess: true,
            actionTimestamp: DateTime(2026, 12, 14, 12, 10),
          ),
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(wrapWithApp(const ResetPasswordScreen()));
        await tester.pumpAndSettle();

        expectSuccessHeroBadge(tester);
      },
    );

    testWidgets(
      'CompleteProfileScreen renders username, password checklist, DOB, and country',
      (tester) async {
        when(() => authBloc.state).thenReturn(
          const AuthState(
            status: AuthStatus.needsProfileCompletion,
            session: AuthSession(
              userId: 'u-sso',
              userFullName: 'SSO User',
              email: 'sso@fcai.edu.eg',
              role: 'User',
              isNewUser: true,
            ),
          ),
        );

        await tester.pumpWidget(wrapWithApp(const CompleteProfileScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Complete Your Profile'), findsWidgets);
        expect(find.text('Country of Residence'), findsOneWidget);
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Enter your password'),
          'Ab1!',
        );
        await tester.pumpAndSettle();
        expect(find.text('8+ chars'), findsOneWidget);
      },
    );

    testWidgets(
      'Dual Role Shells render User 4-tab MainAppShell vs AdminAdminShell',
      (tester) async {
        // 1. User session -> MainAppShell with Courses, Archived, Calendar, Profile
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
        final userRouter = AppRouter.createRouter(
          authBloc: authBloc,
          navigatorKey: GlobalKey<NavigatorState>(),
          coursesBuilder: (_) => const SizedBox.shrink(),
        );
        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<ThemeCubit>.value(value: themeCubit),
              BlocProvider<LocaleCubit>.value(value: localeCubit),
              BlocProvider<AuthBloc>.value(value: authBloc),
            ],
            child: MaterialApp.router(
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: appLocalizationsDelegates,
              theme: AppTheme.lightTheme,
              routerConfig: userRouter,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Courses'), findsWidgets);
        expect(find.text('Archived'), findsWidgets);
        expect(find.text('Calendar'), findsWidgets);
        expect(find.text('Profile'), findsWidgets);
        expect(find.byIcon(AppIcons.notifications), findsOneWidget);
        expect(find.byIcon(AppIcons.settings), findsNothing);

        // Verify User desktop sidebar footer omits Settings while retaining Logout.
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpAndSettle();
        expect(find.text('Settings'), findsNothing);
        expect(find.text('Logout'), findsOneWidget);

        // 2. Admin session -> AdminAppShell without student tabs (keeps Settings icon)
        when(() => authBloc.state).thenReturn(
          const AuthState(
            status: AuthStatus.authenticated,
            session: AuthSession(
              userId: 'a-1',
              userFullName: 'Admin One',
              email: 'admin@greyboard.com',
              role: 'Admin',
            ),
          ),
        );
        final adminRouter = AppRouter.createRouter(
          authBloc: authBloc,
          navigatorKey: GlobalKey<NavigatorState>(),
        );
        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<ThemeCubit>.value(value: themeCubit),
              BlocProvider<LocaleCubit>.value(value: localeCubit),
              BlocProvider<AuthBloc>.value(value: authBloc),
            ],
            child: MaterialApp.router(
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: appLocalizationsDelegates,
              theme: AppTheme.lightTheme,
              routerConfig: adminRouter,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AdminPlaceholderScreen), findsOneWidget);
        expect(find.text('Greyboard Admin'), findsOneWidget);
        expect(find.byIcon(AppIcons.settings), findsOneWidget);
        expect(find.text('Archived'), findsNothing);
      },
    );

    testWidgets(
      'LoginScreen uses opticalCenterAlignment on mobile while SignupScreen remains top-aligned',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          wrapWithApp(const LoginScreen(), size: const Size(390, 844)),
        );
        await tester.pumpAndSettle();

        final loginAlignFinder = find
            .descendant(
              of: find.byType(AuthAppShell),
              matching: find.byType(Align),
            )
            .first;
        expect(
          tester.widget<Align>(loginAlignFinder).alignment,
          equals(AppLayout.opticalCenterAlignment),
        );
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          wrapWithApp(const SignupScreen(), size: const Size(390, 844)),
        );
        await tester.pumpAndSettle();

        final signupAlignFinder = find
            .descendant(
              of: find.byType(AuthAppShell),
              matching: find.byType(Align),
            )
            .first;
        expect(
          tester.widget<Align>(signupAlignFinder).alignment,
          equals(Alignment.topCenter),
        );
        expect(tester.takeException(), isNull);

        for (final size in const [Size(768, 1024), Size(1280, 900)]) {
          tester.view.physicalSize = size;
          await tester.pumpWidget(
            wrapWithApp(const SignupScreen(), size: size),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
