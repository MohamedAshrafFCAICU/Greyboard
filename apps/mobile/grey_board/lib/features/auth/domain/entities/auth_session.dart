import 'package:equatable/equatable.dart';

/// Authenticated user session summary held in memory by [AuthBloc].
class AuthSession extends Equatable {
  final String userId;
  final String userFullName;
  final String email;
  final String role;
  final DateTime? expiresAt;
  final bool isNewUser;

  const AuthSession({
    required this.userId,
    required this.userFullName,
    required this.email,
    required this.role,
    this.expiresAt,
    this.isNewUser = false,
  });

  bool get isAdmin => role.trim().toLowerCase() == 'admin';

  AuthSession copyWith({
    String? userId,
    String? userFullName,
    String? email,
    String? role,
    DateTime? expiresAt,
    bool? isNewUser,
  }) {
    return AuthSession(
      userId: userId ?? this.userId,
      userFullName: userFullName ?? this.userFullName,
      email: email ?? this.email,
      role: role ?? this.role,
      expiresAt: expiresAt ?? this.expiresAt,
      isNewUser: isNewUser ?? this.isNewUser,
    );
  }

  @override
  List<Object?> get props => [
    userId,
    userFullName,
    email,
    role,
    expiresAt,
    isNewUser,
  ];
}
