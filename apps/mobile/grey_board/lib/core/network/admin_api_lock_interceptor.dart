import 'package:dio/dio.dart';

import '../auth/i_token_storage.dart';
import '../utils/jwt_claims_decoder.dart';
import '../widgets/rbac_guard.dart';

/// Client-side Admin API Lock matching `apps/web`'s `authInterceptor`.
///
/// When the active authenticated role is `Admin` (case-insensitive across
/// stored role or JWT `role` String/List claims), blocks every non-whitelisted
/// endpoint with a synthetic `403 Forbidden` [DioException] before any network
/// traffic leaves the device.
class AdminApiLockInterceptor extends Interceptor {
  final ITokenStorage tokenStorage;

  AdminApiLockInterceptor({required this.tokenStorage});

  static const Set<String> _allowedExactPaths = {
    '/health',
    '/api/user/profile',
    '/api/user/profile/picture',
    '/api/user/change-password',
    '/api/user/change-email',
    '/api/user/complete-profile',
    '/api/user/confirm-email-change',
  };

  /// Evaluates whether [normalizedLowerPath] is permitted during an `Admin`
  /// session. Exposed for deterministic unit testing.
  static bool isPathAllowedForAdmin(String rawPath) {
    final normalized = RbacGuard.normalizePath(rawPath).toLowerCase();
    if (normalized == '/api/admin' || normalized.startsWith('/api/admin/')) {
      return true;
    }
    if (normalized == '/api/auth' || normalized.startsWith('/api/auth/')) {
      return true;
    }
    return _allowedExactPaths.contains(normalized);
  }

  Future<bool> _isCurrentSessionAdmin() async {
    final storedRole = await tokenStorage.getUserRole();
    if (storedRole != null && storedRole.trim().toLowerCase() == 'admin') {
      return true;
    }

    final accessToken = await tokenStorage.getAccessToken();
    final claims = JwtClaimsDecoder.decode(accessToken);
    if (claims != null && claims.isAdmin) {
      return true;
    }

    return false;
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final isAdmin = await _isCurrentSessionAdmin();
    if (!isAdmin) {
      return handler.next(options);
    }

    final requestPath = options.uri.path.isNotEmpty
        ? options.uri.path
        : options.path;
    if (isPathAllowedForAdmin(requestPath)) {
      return handler.next(options);
    }

    return handler.reject(
      DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response<Map<String, dynamic>>(
          requestOptions: options,
          statusCode: 403,
          statusMessage: 'Forbidden',
          data: const <String, dynamic>{
            'statusCode': 403,
            'success': false,
            'code': 'PERMISSION_DENIED',
            'message':
                'Admins are restricted from accessing non-admin endpoints.',
          },
        ),
        error: 'Admins are restricted from accessing non-admin endpoints.',
        message: 'Admins are restricted from accessing non-admin endpoints.',
      ),
      true,
    );
  }
}
