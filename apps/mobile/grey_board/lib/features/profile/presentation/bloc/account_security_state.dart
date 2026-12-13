import 'package:equatable/equatable.dart';

import '../../../../core/utils/field_update.dart';

class AccountSecurityState extends Equatable {
  final bool isSubmitting;
  final bool emailChangeSent;
  final String? pendingNewEmail;
  final bool passwordChanged;
  final String? successMessage;
  final String? errorMessage;
  final Map<String, List<String>> fieldErrors;
  final DateTime? actionTimestamp;

  const AccountSecurityState({
    this.isSubmitting = false,
    this.emailChangeSent = false,
    this.pendingNewEmail,
    this.passwordChanged = false,
    this.successMessage,
    this.errorMessage,
    this.fieldErrors = const {},
    this.actionTimestamp,
  });

  String? firstFieldError(String field) {
    final target = field.trim().toLowerCase();
    for (final entry in fieldErrors.entries) {
      if (entry.key.toLowerCase() == target && entry.value.isNotEmpty) {
        return entry.value.first;
      }
    }
    return null;
  }

  AccountSecurityState copyWith({
    bool? isSubmitting,
    bool? emailChangeSent,
    FieldUpdate<String?>? pendingNewEmail,
    bool? passwordChanged,
    FieldUpdate<String?>? successMessage,
    FieldUpdate<String?>? errorMessage,
    Map<String, List<String>>? fieldErrors,
    FieldUpdate<DateTime?>? actionTimestamp,
  }) {
    return AccountSecurityState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      emailChangeSent: emailChangeSent ?? this.emailChangeSent,
      pendingNewEmail: pendingNewEmail != null
          ? pendingNewEmail.value
          : this.pendingNewEmail,
      passwordChanged: passwordChanged ?? this.passwordChanged,
      successMessage: successMessage != null
          ? successMessage.value
          : this.successMessage,
      errorMessage: errorMessage != null
          ? errorMessage.value
          : this.errorMessage,
      fieldErrors: fieldErrors ?? this.fieldErrors,
      actionTimestamp: actionTimestamp != null
          ? actionTimestamp.value
          : this.actionTimestamp,
    );
  }

  @override
  List<Object?> get props => [
    isSubmitting,
    emailChangeSent,
    pendingNewEmail,
    passwordChanged,
    successMessage,
    errorMessage,
    fieldErrors,
    actionTimestamp,
  ];
}
