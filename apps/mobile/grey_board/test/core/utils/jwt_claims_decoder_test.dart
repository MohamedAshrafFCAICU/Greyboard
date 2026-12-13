import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/utils/jwt_claims_decoder.dart';

String _buildJwt(Map<String, dynamic> payload) {
  final header = base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'));
  final body = base64Url.encode(utf8.encode(jsonEncode(payload)));
  return '$header.$body.signature';
}

void main() {
  group('JwtClaimsDecoder', () {
    test('extracts uid, roles (string), and user metadata cleanly', () {
      final jwt = _buildJwt({
        'uid': 'user-123',
        'sid': 'sess-456',
        'username': 'moharram',
        'fullname': 'Moharram Ali',
        'email': 'm@fcai.edu.eg',
        'role': 'Admin',
        'exp': 1800000000,
      });

      final claims = JwtClaimsDecoder.decode('Bearer $jwt');
      expect(claims, isNotNull);
      expect(claims!.userId, equals('user-123'));
      expect(claims.sessionId, equals('sess-456'));
      expect(claims.username, equals('moharram'));
      expect(claims.fullName, equals('Moharram Ali'));
      expect(claims.email, equals('m@fcai.edu.eg'));
      expect(claims.primaryRole, equals('Admin'));
      expect(claims.isAdmin, isTrue);
      expect(claims.expiresAt, isNotNull);
    });

    test('handles list role claims case-insensitively', () {
      final jwt = _buildJwt({
        'uid': 'user-99',
        'role': ['User', 'admin'],
      });
      final claims = JwtClaimsDecoder.decode(jwt);
      expect(claims, isNotNull);
      expect(claims!.roles, equals(['User', 'admin']));
      expect(claims.isAdmin, isTrue);
    });

    test('returns null on invalid or malformed JWT strings', () {
      expect(JwtClaimsDecoder.decode(null), isNull);
      expect(JwtClaimsDecoder.decode(''), isNull);
      expect(JwtClaimsDecoder.decode('not-a-jwt'), isNull);
      expect(JwtClaimsDecoder.decode('a.!!!invalid-base64!!!.c'), isNull);
    });
  });
}
