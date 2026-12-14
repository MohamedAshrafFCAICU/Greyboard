/// Typed route arguments for `/confirm-email` carrying an optional pre-filled
/// identifier, deep-link code, and initial resend cooldown.
class ConfirmEmailRouteArgs {
  final String? code;
  final String? identifier;
  final bool isIdentifierEmail;
  final int initialCooldownSeconds;

  const ConfirmEmailRouteArgs({
    this.code,
    this.identifier,
    this.isIdentifierEmail = true,
    this.initialCooldownSeconds = 0,
  });
}

/// Typed route arguments for `/reset-password` carrying an optional pre-filled
/// email, deep-link code, and initial resend cooldown.
class ResetPasswordRouteArgs {
  final String? code;
  final String? email;
  final int initialCooldownSeconds;

  const ResetPasswordRouteArgs({
    this.code,
    this.email,
    this.initialCooldownSeconds = 0,
  });
}
