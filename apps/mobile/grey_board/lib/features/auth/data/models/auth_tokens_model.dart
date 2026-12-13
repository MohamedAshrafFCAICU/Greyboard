import '../../../../core/utils/jwt_claims_decoder.dart';
import '../../domain/entities/auth_session.dart';

/// DTO parsing `LoginResponse`, `ExternalLoginResponse`, and `CompleteProfile`
/// token payloads from `FCAI.Greyboard.API`.
class AuthTokensModel {
  final String accessToken;
  final String refreshToken;
  final DateTime? expiresAt;
  final String userFullName;
  final String email;
  final String role;
  final bool isNewUser;

  const AuthTokensModel({
    required this.accessToken,
    required this.refreshToken,
    this.expiresAt,
    required this.userFullName,
    required this.email,
    required this.role,
    this.isNewUser = false,
  });

  factory AuthTokensModel.fromJson(Map<String, dynamic> json) {
    final rawAccess = (json['accessToken'] ?? json['AccessToken'] ?? '')
        .toString()
        .trim();
    final rawRefresh = (json['refreshToken'] ?? json['RefreshToken'] ?? '')
        .toString()
        .trim();
    final rawExpires = json['expiresAt'] ?? json['ExpiresAt'];
    final parsedExpires = _parseUtcDateTime(rawExpires);

    return AuthTokensModel(
      accessToken: rawAccess,
      refreshToken: rawRefresh,
      expiresAt: parsedExpires,
      userFullName: (json['userFullName'] ?? json['UserFullName'] ?? '')
          .toString()
          .trim(),
      email: (json['email'] ?? json['Email'] ?? '').toString().trim(),
      role: (json['role'] ?? json['Role'] ?? 'User').toString().trim(),
      isNewUser: _parseBool(json['isNewUser'] ?? json['IsNewUser']),
    );
  }

  AuthSession toSession() {
    final claims = JwtClaimsDecoder.decode(accessToken);
    final resolvedUid = claims?.userId?.trim() ?? '';
    final resolvedRole = (role.isNotEmpty)
        ? role
        : (claims?.primaryRole ?? 'User');
    final resolvedFullName = (userFullName.isNotEmpty)
        ? userFullName
        : (claims?.fullName ?? '');
    final resolvedEmail = (email.isNotEmpty) ? email : (claims?.email ?? '');

    return AuthSession(
      userId: resolvedUid,
      userFullName: resolvedFullName,
      email: resolvedEmail,
      role: resolvedRole,
      expiresAt: expiresAt ?? claims?.expiresAt,
      isNewUser: isNewUser,
    );
  }

  static DateTime? _parseUtcDateTime(dynamic raw) {
    if (raw == null) return null;
    final str = raw.toString().trim();
    if (str.isEmpty) return null;
    final hasTz =
        str.endsWith('Z') || RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(str);
    return DateTime.tryParse(hasTz ? str : '${str}Z');
  }

  static bool _parseBool(dynamic raw) {
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    if (raw is String) {
      final lower = raw.trim().toLowerCase();
      return lower == 'true' || lower == '1';
    }
    return false;
  }
}
