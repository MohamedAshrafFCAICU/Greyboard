import 'package:equatable/equatable.dart';

/// Evaluates Greyboard's canonical ASP.NET Identity password policy:
/// `>= 8` chars, uppercase, lowercase, digit, and non-alphanumeric character.
class PasswordPolicyStatus extends Equatable {
  final bool hasMinLength;
  final bool hasUppercase;
  final bool hasLowercase;
  final bool hasDigit;
  final bool hasSpecialChar;

  const PasswordPolicyStatus({
    required this.hasMinLength,
    required this.hasUppercase,
    required this.hasLowercase,
    required this.hasDigit,
    required this.hasSpecialChar,
  });

  factory PasswordPolicyStatus.evaluate(String password) {
    return PasswordPolicyStatus(
      hasMinLength: password.length >= 8,
      hasUppercase: RegExp(r'[A-Z]').hasMatch(password),
      hasLowercase: RegExp(r'[a-z]').hasMatch(password),
      hasDigit: RegExp(r'[0-9]').hasMatch(password),
      hasSpecialChar: RegExp(r'[^a-zA-Z0-9]').hasMatch(password),
    );
  }

  bool get isValid =>
      hasMinLength &&
      hasUppercase &&
      hasLowercase &&
      hasDigit &&
      hasSpecialChar;

  @override
  List<Object?> get props => [
    hasMinLength,
    hasUppercase,
    hasLowercase,
    hasDigit,
    hasSpecialChar,
  ];
}
