import 'package:equatable/equatable.dart';

import '../../../../core/utils/field_update.dart';

/// Authenticated user session summary held in memory by [AuthBloc].
class AuthSession extends Equatable {
  final String userId;
  final String userFullName;
  final String email;
  final String role;
  final String? pictureUrl;
  final DateTime? expiresAt;
  final bool isNewUser;

  const AuthSession({
    required this.userId,
    required this.userFullName,
    required this.email,
    required this.role,
    this.pictureUrl,
    this.expiresAt,
    this.isNewUser = false,
  });

  bool get isAdmin => role.trim().toLowerCase() == 'admin';

  AuthSession copyWith({
    String? userId,
    String? userFullName,
    String? email,
    String? role,
    FieldUpdate<String?>? pictureUrl,
    DateTime? expiresAt,
    bool? isNewUser,
  }) {
    return AuthSession(
      userId: userId ?? this.userId,
      userFullName: userFullName ?? this.userFullName,
      email: email ?? this.email,
      role: role ?? this.role,
      pictureUrl: pictureUrl != null ? pictureUrl.value : this.pictureUrl,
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
    pictureUrl,
    expiresAt,
    isNewUser,
  ];
}
