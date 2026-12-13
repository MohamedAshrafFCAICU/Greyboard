import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/repositories/i_profile_repository.dart';
import '../../domain/usecases/change_email_usecase.dart';
import '../../domain/usecases/change_password_usecase.dart';
import 'account_security_state.dart';

/// Focused factory Cubit for `/change-email` and `/change-password`,
/// independent of [ProfileLoaded] and `profile_box` so both Users and Admins
/// can execute security flows seamlessly.
class AccountSecurityCubit extends Cubit<AccountSecurityState> {
  final ChangeEmailUseCase changeEmailUseCase;
  final ChangePasswordUseCase changePasswordUseCase;

  AccountSecurityCubit({
    required this.changeEmailUseCase,
    required this.changePasswordUseCase,
  }) : super(const AccountSecurityState());

  Future<void> submitEmailChange(String newEmail) async {
    final trimmed = newEmail.trim();
    emit(
      state.copyWith(
        isSubmitting: true,
        emailChangeSent: false,
        pendingNewEmail: FieldUpdate<String?>(trimmed),
        successMessage: const FieldUpdate(null),
        errorMessage: const FieldUpdate(null),
        fieldErrors: const {},
        actionTimestamp: const FieldUpdate(null),
      ),
    );

    final result = await changeEmailUseCase(trimmed);
    result.fold(
      (failure) => _emitFailure(failure),
      (msg) => emit(
        state.copyWith(
          isSubmitting: false,
          emailChangeSent: true,
          pendingNewEmail: FieldUpdate<String?>(trimmed),
          successMessage: FieldUpdate<String?>(msg),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      ),
    );
  }

  Future<void> submitPasswordChange({
    required String currentPassword,
    required String newPassword,
    required String confirmNewPassword,
  }) async {
    emit(
      state.copyWith(
        isSubmitting: true,
        passwordChanged: false,
        successMessage: const FieldUpdate(null),
        errorMessage: const FieldUpdate(null),
        fieldErrors: const {},
        actionTimestamp: const FieldUpdate(null),
      ),
    );

    final result = await changePasswordUseCase(
      ChangePasswordParams(
        currentPassword: currentPassword,
        newPassword: newPassword,
        confirmNewPassword: confirmNewPassword,
      ),
    );

    result.fold(
      (failure) => _emitFailure(failure),
      (msg) => emit(
        state.copyWith(
          isSubmitting: false,
          passwordChanged: true,
          successMessage: FieldUpdate<String?>(msg),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      ),
    );
  }

  void clearFeedback() {
    emit(
      state.copyWith(
        successMessage: const FieldUpdate(null),
        errorMessage: const FieldUpdate(null),
        fieldErrors: const {},
        actionTimestamp: const FieldUpdate(null),
      ),
    );
  }

  void _emitFailure(Failure failure) {
    final fieldErrors = failure is ValidationFailure
        ? (failure.fieldErrors ?? const <String, List<String>>{})
        : const <String, List<String>>{};
    emit(
      state.copyWith(
        isSubmitting: false,
        errorMessage: FieldUpdate<String?>(failure.message),
        fieldErrors: fieldErrors,
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      ),
    );
  }
}
