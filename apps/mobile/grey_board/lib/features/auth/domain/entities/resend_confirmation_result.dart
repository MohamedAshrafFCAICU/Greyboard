import 'package:equatable/equatable.dart';

/// Pure-Dart result returned by `POST /api/auth/resend-confirmation-email`.
class ResendConfirmationResult extends Equatable {
  final String message;
  final int cooldownSeconds;

  const ResendConfirmationResult({
    required this.message,
    required this.cooldownSeconds,
  });

  @override
  List<Object?> get props => [message, cooldownSeconds];
}
