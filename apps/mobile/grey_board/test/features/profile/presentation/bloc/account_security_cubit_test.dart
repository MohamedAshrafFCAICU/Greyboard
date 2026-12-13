import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/features/profile/domain/repositories/i_profile_repository.dart';
import 'package:grey_board/features/profile/domain/usecases/change_email_usecase.dart';
import 'package:grey_board/features/profile/domain/usecases/change_password_usecase.dart';
import 'package:grey_board/features/profile/presentation/bloc/account_security_cubit.dart';
import 'package:grey_board/features/profile/presentation/bloc/account_security_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockProfileRepo extends Mock implements IProfileRepository {}

void main() {
  late _MockProfileRepo repo;

  setUpAll(() {
    registerFallbackValue(
      const ChangePasswordParams(
        currentPassword: 'old',
        newPassword: 'NewPassword1!',
        confirmNewPassword: 'NewPassword1!',
      ),
    );
  });

  setUp(() {
    repo = _MockProfileRepo();
  });

  AccountSecurityCubit buildCubit() => AccountSecurityCubit(
    changeEmailUseCase: ChangeEmailUseCase(repo),
    changePasswordUseCase: ChangePasswordUseCase(repo),
  );

  group('AccountSecurityCubit', () {
    blocTest<AccountSecurityCubit, AccountSecurityState>(
      'emits emailChangeSent on submitEmailChange success',
      build: () {
        when(() => repo.changeEmail('new@fcai.edu.eg'))
            .thenAnswer((_) async => const Right('Verification email sent.'));
        return buildCubit();
      },
      act: (cubit) => cubit.submitEmailChange('  new@fcai.edu.eg  '),
      expect: () => [
        isA<AccountSecurityState>()
            .having((s) => s.isSubmitting, 'isSubmitting', isTrue)
            .having((s) => s.pendingNewEmail, 'pending', 'new@fcai.edu.eg'),
        isA<AccountSecurityState>()
            .having((s) => s.isSubmitting, 'isSubmitting', isFalse)
            .having((s) => s.emailChangeSent, 'emailChangeSent', isTrue)
            .having((s) => s.successMessage, 'msg', 'Verification email sent.'),
      ],
    );

    blocTest<AccountSecurityCubit, AccountSecurityState>(
      'maps ValidationFailure fieldErrors on submitPasswordChange failure',
      build: () {
        when(() => repo.changePassword(any())).thenAnswer(
          (_) async => const Left(
            ValidationFailure(
              'The current password is incorrect.',
              fieldErrors: {
                'currentPassword': ['The current password is incorrect.'],
              },
            ),
          ),
        );
        return buildCubit();
      },
      act: (cubit) => cubit.submitPasswordChange(
        currentPassword: 'wrong',
        newPassword: 'NewPassword1!',
        confirmNewPassword: 'NewPassword1!',
      ),
      expect: () => [
        isA<AccountSecurityState>().having(
          (s) => s.isSubmitting,
          'isSubmitting',
          isTrue,
        ),
        isA<AccountSecurityState>()
            .having((s) => s.isSubmitting, 'isSubmitting', isFalse)
            .having((s) => s.passwordChanged, 'passwordChanged', isFalse)
            .having(
              (s) => s.firstFieldError('currentPassword'),
              'currentPassword error',
              'The current password is incorrect.',
            ),
      ],
    );
  });
}
