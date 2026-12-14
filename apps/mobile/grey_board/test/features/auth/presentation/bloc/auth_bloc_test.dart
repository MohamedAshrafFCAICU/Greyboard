import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/network/auth_event_bus.dart';
import 'package:grey_board/features/auth/domain/entities/auth_session.dart';
import 'package:grey_board/features/auth/domain/entities/resend_confirmation_result.dart';
import 'package:grey_board/features/auth/domain/entities/social_auth_provider_type.dart';
import 'package:grey_board/features/auth/domain/entities/user_profile_summary.dart';
import 'package:grey_board/features/auth/domain/repositories/i_auth_repository.dart';
import 'package:grey_board/features/auth/domain/usecases/complete_profile_usecase.dart';
import 'package:grey_board/features/auth/domain/usecases/confirm_email_usecase.dart';
import 'package:grey_board/features/auth/domain/usecases/external_login_usecase.dart';
import 'package:grey_board/features/auth/domain/usecases/forgot_password_usecase.dart';
import 'package:grey_board/features/auth/domain/usecases/get_profile_usecase.dart';
import 'package:grey_board/features/auth/domain/usecases/login_usecase.dart';
import 'package:grey_board/features/auth/domain/usecases/logout_usecase.dart';
import 'package:grey_board/features/auth/domain/usecases/register_usecase.dart';
import 'package:grey_board/features/auth/domain/usecases/resend_confirmation_email_usecase.dart';
import 'package:grey_board/features/auth/domain/usecases/reset_password_usecase.dart';
import 'package:grey_board/features/auth/domain/usecases/restore_local_session_usecase.dart';
import 'package:grey_board/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:grey_board/features/auth/presentation/bloc/auth_event.dart';
import 'package:grey_board/features/auth/presentation/bloc/auth_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements IAuthRepository {}

void main() {
  late _MockAuthRepository repo;
  late AuthEventBus eventBus;

  const userSession = AuthSession(
    userId: 'u-1',
    userFullName: 'User One',
    email: 'u1@fcai.edu.eg',
    role: 'User',
  );

  const newSsoSession = AuthSession(
    userId: 'u-2',
    userFullName: 'New SSO',
    email: 'sso@fcai.edu.eg',
    role: 'User',
    isNewUser: true,
  );

  AuthBloc buildBloc() {
    return AuthBloc(
      restoreLocalSessionUseCase: RestoreLocalSessionUseCase(repo),
      loginUseCase: LoginUseCase(repo),
      externalLoginUseCase: ExternalLoginUseCase(repo),
      registerUseCase: RegisterUseCase(repo),
      confirmEmailUseCase: ConfirmEmailUseCase(repo),
      resendConfirmationEmailUseCase: ResendConfirmationEmailUseCase(repo),
      forgotPasswordUseCase: ForgotPasswordUseCase(repo),
      resetPasswordUseCase: ResetPasswordUseCase(repo),
      getProfileUseCase: GetProfileUseCase(repo),
      completeProfileUseCase: CompleteProfileUseCase(repo),
      logoutUseCase: LogoutUseCase(repo),
      authEventBus: eventBus,
    );
  }

  setUp(() {
    repo = _MockAuthRepository();
    eventBus = AuthEventBus();
  });

  tearDown(() => eventBus.dispose());

  group('AuthBloc', () {
    blocTest<AuthBloc, AuthState>(
      'cold boot emits unauthenticated when restoreLocalSession returns null',
      build: () {
        when(() => repo.restoreLocalSession())
            .thenAnswer((_) async => const Right(null));
        return buildBloc();
      },
      act: (bloc) => bloc.add(const AuthCheckRequested()),
      expect: () => [const AuthState(status: AuthStatus.unauthenticated)],
    );

    blocTest<AuthBloc, AuthState>(
      'SSO new user transitions to needsProfileCompletion and skips if DOB exists on mount check',
      build: () {
        when(
          () => repo.externalLogin(
            provider: SocialAuthProviderType.google,
            rememberMe: true,
          ),
        ).thenAnswer((_) async => const Right(newSsoSession));
        when(() => repo.getProfile()).thenAnswer(
          (_) async => Right(
            UserProfileSummary(
              userId: 'u-2',
              firstName: 'New',
              lastName: 'SSO',
              email: 'sso@fcai.edu.eg',
              dateOfBirth: DateTime(2000, 1, 1),
            ),
          ),
        );
        when(() => repo.markProfileCompleted())
            .thenAnswer((_) async => const Right(null));
        return buildBloc();
      },
      act: (bloc) async {
        bloc.add(
          const AuthSsoSubmitted(
            provider: SocialAuthProviderType.google,
            rememberMe: true,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(const AuthCompleteProfileCheckRequested());
      },
      verify: (bloc) {
        expect(bloc.state.status, equals(AuthStatus.authenticated));
        expect(bloc.state.session?.isNewUser, isFalse);
        verify(() => repo.markProfileCompleted()).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'confirmEmailChange routes through /user/confirm-email-change with confirmEmailChange origin',
      build: () {
        when(() => repo.confirmEmailChange(code: 'chg-123'))
            .thenAnswer((_) async => const Right('Email changed.'));
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthConfirmEmailRequested(code: 'chg-123', isEmailChange: true),
      ),
      verify: (bloc) {
        expect(
          bloc.state.actionOrigin,
          equals(AuthActionOrigin.confirmEmailChange),
        );
        expect(bloc.state.emailConfirmed, isTrue);
        expect(bloc.state.successMessage, equals('Email changed.'));
      },
    );

    blocTest<AuthBloc, AuthState>(
      'concurrent logout & unauthorized events do not double-wipe',
      build: () {
        when(() => repo.restoreLocalSession())
            .thenAnswer((_) async => const Right(userSession));
        when(() => repo.logout()).thenAnswer((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return const Right(null);
        });
        when(() => repo.handleUnauthorizedWipe())
            .thenAnswer((_) async => const Right(null));
        return buildBloc();
      },
      act: (bloc) async {
        bloc.add(const AuthCheckRequested());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const AuthLogoutRequested());
        bloc.add(const AuthUnauthorizedReceived(reasonCode: 'sessionExpired'));
      },
      wait: const Duration(milliseconds: 50),
      verify: (bloc) {
        expect(bloc.state.status, equals(AuthStatus.unauthenticated));
        verify(() => repo.logout()).called(1);
        verifyNever(() => repo.handleUnauthorizedWipe());
      },
    );

    blocTest<AuthBloc, AuthState>(
      'sets needsEmailVerification when login fails with EmailNotConfirmedFailure and clears on next attempt',
      build: () {
        when(
          () => repo.login(
            username: 'omar',
            password: 'Password1!',
            rememberMe: false,
          ),
        ).thenAnswer(
          (_) async => const Left(EmailNotConfirmedFailure('Not confirmed')),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const AuthLoginSubmitted(
          username: 'omar',
          password: 'Password1!',
          rememberMe: false,
        ),
      ),
      expect: () => [
        isA<AuthState>()
            .having((s) => s.isSubmitting, 'isSubmitting', isTrue)
            .having(
              (s) => s.needsEmailVerification,
              'needsEmailVerification',
              isFalse,
            ),
        isA<AuthState>()
            .having((s) => s.isSubmitting, 'isSubmitting', isFalse)
            .having(
              (s) => s.actionOrigin,
              'actionOrigin',
              AuthActionOrigin.login,
            )
            .having(
              (s) => s.needsEmailVerification,
              'needsEmailVerification',
              isTrue,
            ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthResendConfirmationRequested emits cooldownSeconds on success and RateLimitFailure retryAfterSeconds on 429',
      build: () {
        when(() => repo.resendConfirmationEmail(email: 'omar@fcai.edu.eg'))
            .thenAnswer(
              (_) async => const Right(
                ResendConfirmationResult(message: 'Sent!', cooldownSeconds: 60),
              ),
            );
        when(
          () => repo.resendConfirmationEmail(usernameOrEmail: 'omar'),
        ).thenAnswer(
          (_) async =>
              const Left(RateLimitFailure('Wait 42s', retryAfterSeconds: 42)),
        );
        return buildBloc();
      },
      act: (bloc) async {
        bloc.add(
          const AuthResendConfirmationRequested(email: 'omar@fcai.edu.eg'),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const AuthResendConfirmationRequested(usernameOrEmail: 'omar'),
        );
      },
      expect: () => [
        isA<AuthState>()
            .having((s) => s.isResendingCode, 'isResendingCode', isTrue)
            .having((s) => s.isSubmitting, 'isSubmitting', isFalse),
        isA<AuthState>()
            .having((s) => s.isResendingCode, 'isResendingCode', isFalse)
            .having(
              (s) => s.actionOrigin,
              'actionOrigin',
              AuthActionOrigin.resendConfirmation,
            )
            .having((s) => s.resendCooldownSeconds, 'cooldown', 60)
            .having((s) => s.otpAttemptsLockedOut, 'lockedOut', isFalse),
        isA<AuthState>().having(
          (s) => s.isResendingCode,
          'isResendingCode',
          isTrue,
        ),
        isA<AuthState>()
            .having((s) => s.isResendingCode, 'isResendingCode', isFalse)
            .having((s) => s.resendCooldownSeconds, 'cooldown', 42)
            .having((s) => s.errorMessage, 'errorMessage', 'Wait 42s'),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthResendResetCodeRequested does not toggle isSubmitting and clears lockout on success',
      build: () {
        when(
          () => repo.confirmEmail(code: '000000', email: 'omar@fcai.edu.eg'),
        ).thenAnswer(
          (_) async =>
              const Left(OtpAttemptsExceededFailure('Max attempts exceeded')),
        );
        when(() => repo.forgotPassword(email: 'omar@fcai.edu.eg'))
            .thenAnswer((_) async => const Right('Reset code sent'));
        return buildBloc();
      },
      act: (bloc) async {
        bloc.add(
          const AuthConfirmEmailRequested(
            code: '000000',
            email: 'omar@fcai.edu.eg',
          ),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(const AuthResendResetCodeRequested(email: 'omar@fcai.edu.eg'));
      },
      expect: () => [
        isA<AuthState>().having((s) => s.isSubmitting, 'isSubmitting', isTrue),
        isA<AuthState>()
            .having((s) => s.isSubmitting, 'isSubmitting', isFalse)
            .having((s) => s.otpAttemptsLockedOut, 'lockedOut', isTrue),
        isA<AuthState>()
            .having((s) => s.isResendingCode, 'isResendingCode', isTrue)
            .having((s) => s.isSubmitting, 'isSubmitting', isFalse),
        isA<AuthState>()
            .having((s) => s.isResendingCode, 'isResendingCode', isFalse)
            .having((s) => s.isSubmitting, 'isSubmitting', isFalse)
            .having(
              (s) => s.actionOrigin,
              'actionOrigin',
              AuthActionOrigin.resendResetCode,
            )
            .having((s) => s.resendCooldownSeconds, 'cooldown', 60)
            .having((s) => s.otpAttemptsLockedOut, 'lockedOut', isFalse),
      ],
    );
  });
}
