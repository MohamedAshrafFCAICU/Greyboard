import 'dart:convert';

/// Decoded claim snapshot extracted from a Greyboard JWT access token.
class DecodedJwtClaims {
  final String? userId;
  final String? sessionId;
  final String? username;
  final String? fullName;
  final String? email;
  final String? primaryRole;
  final List<String> roles;
  final DateTime? expiresAt;

  const DecodedJwtClaims({
    this.userId,
    this.sessionId,
    this.username,
    this.fullName,
    this.email,
    this.primaryRole,
    this.roles = const [],
    this.expiresAt,
  });

  bool get isAdmin => roles.any((r) => r.trim().toLowerCase() == 'admin');
}

/// Pure-Dart base64url JWT payload decoder for Greyboard's `.NET` claims.
///
/// Reads `uid`, `sid`, `username`, `fullname`, `email`, `role` (`String` or
/// `List`), and `exp` without external JWT package overhead.
class JwtClaimsDecoder {
  const JwtClaimsDecoder._();

  static DecodedJwtClaims? decode(String? rawToken) {
    if (rawToken == null) return null;
    var token = rawToken.trim();
    if (token.toLowerCase().startsWith('bearer ')) {
      token = token.substring(7).trim();
    }
    if (token.isEmpty) return null;

    final segments = token.split('.');
    if (segments.length != 3) return null;

    try {
      final normalized = base64Url.normalize(segments[1]);
      final jsonStr = utf8.decode(base64Url.decode(normalized));
      final dynamic decoded = jsonDecode(jsonStr);
      if (decoded is! Map) return null;

      final map = Map<String, dynamic>.from(decoded);
      final roles = _parseRoles(map);
      final expSeconds = _parseInt(map['exp']);

      return DecodedJwtClaims(
        userId: _readString(map, const [
          'uid',
          'sub',
          'nameid',
          'http://schemas.xmlsoap.org/ws/2005/05/identity/claims/nameidentifier',
        ]),
        sessionId: _readString(map, const ['sid']),
        username: _readString(map, const ['username', 'unique_name']),
        fullName: _readString(map, const ['fullname', 'name']),
        email: _readString(map, const [
          'email',
          'http://schemas.xmlsoap.org/ws/2005/05/identity/claims/emailaddress',
        ]),
        primaryRole: roles.isNotEmpty ? roles.first : null,
        roles: List<String>.unmodifiable(roles),
        expiresAt: expSeconds != null
            ? DateTime.fromMillisecondsSinceEpoch(
                expSeconds * 1000,
                isUtc: true,
              )
            : null,
      );
    } catch (_) {
      return null;
    }
  }

  static List<String> _parseRoles(Map<String, dynamic> map) {
    final raw =
        map['role'] ??
        map['roles'] ??
        map['http://schemas.microsoft.com/ws/2008/06/identity/claims/role'];
    if (raw is String) {
      final trimmed = raw.trim();
      return trimmed.isEmpty ? const [] : <String>[trimmed];
    }
    if (raw is List) {
      return raw
          .map((e) => e?.toString().trim() ?? '')
          .where((s) => s.isNotEmpty)
          .toList(growable: false);
    }
    return const [];
  }

  static String? _readString(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final raw = map[key];
      if (raw is String && raw.trim().isNotEmpty) {
        return raw.trim();
      }
    }
    return null;
  }

  static int? _parseInt(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw.trim());
    return null;
  }
}
