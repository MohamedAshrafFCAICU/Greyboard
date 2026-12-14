import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/models/api_response.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/dio_error_parser.dart';
import '../../domain/entities/social_auth_provider_type.dart';
import '../../domain/repositories/i_auth_repository.dart';
import '../models/auth_tokens_model.dart';
import '../models/complete_profile_request_model.dart';
import '../models/register_models.dart';
import '../models/resend_confirmation_response_model.dart';
import '../models/user_profile_summary_model.dart';

abstract class IAuthRemoteDataSource {
  Future<AuthTokensModel> login({
    required String username,
    required String password,
  });

  Future<AuthTokensModel> externalLogin({
    required SocialAuthProviderType provider,
    required String idToken,
  });

  Future<RegisterResponseModel> register(RegisterParams params);

  Future<String> confirmEmail({
    required String code,
    String? email,
    String? usernameOrEmail,
  });

  Future<ResendConfirmationResponseModel> resendConfirmationEmail({
    String? email,
    String? usernameOrEmail,
  });

  Future<String> confirmEmailChange({required String code});

  Future<String> forgotPassword({required String email});

  Future<String> resetPassword({
    required String code,
    String? email,
    String? usernameOrEmail,
    required String newPassword,
    required String confirmNewPassword,
  });

  Future<UserProfileSummaryModel> getProfile();

  Future<AuthTokensModel> completeProfile(CompleteProfileParams params);
}

class AuthRemoteDataSourceImpl implements IAuthRemoteDataSource {
  final ApiClient apiClient;

  const AuthRemoteDataSourceImpl({required this.apiClient});

  Dio get _dio => apiClient.dio;

  @override
  Future<AuthTokensModel> login({
    required String username,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.login,
        data: <String, dynamic>{
          'username': username.trim(),
          'password': password,
        },
      );
      return _parseEnvelope<AuthTokensModel>(
        response,
        (raw) => AuthTokensModel.fromJson(_asMap(raw)),
      );
    } on DioException catch (e) {
      throw _toServerException(e, detectUnverifiedEmail: true);
    }
  }

  @override
  Future<AuthTokensModel> externalLogin({
    required SocialAuthProviderType provider,
    required String idToken,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.loginExternal,
        data: <String, dynamic>{
          'provider': provider.apiValue,
          'token': idToken,
        },
      );
      return _parseEnvelope<AuthTokensModel>(
        response,
        (raw) => AuthTokensModel.fromJson(_asMap(raw)),
      );
    } on DioException catch (e) {
      throw _toServerException(e);
    }
  }

  @override
  Future<RegisterResponseModel> register(RegisterParams params) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.register,
        data: RegisterRequestModel(params).toJson(),
      );
      return _parseEnvelope<RegisterResponseModel>(
        response,
        (raw) => RegisterResponseModel.fromJson(_asMap(raw)),
      );
    } on DioException catch (e) {
      throw _toServerException(e);
    }
  }

  @override
  Future<String> confirmEmail({
    required String code,
    String? email,
    String? usernameOrEmail,
  }) async {
    try {
      final cleanEmail = email?.trim();
      final cleanIdentifier = usernameOrEmail?.trim();
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.confirmEmail,
        data: <String, dynamic>{
          'code': code.trim(),
          if (cleanEmail != null && cleanEmail.isNotEmpty) 'email': cleanEmail,
          if (cleanIdentifier != null && cleanIdentifier.isNotEmpty)
            'usernameOrEmail': cleanIdentifier,
        },
      );
      return _parseEnvelope<String>(response, (raw) {
        final map = _asMap(raw);
        return (map['message'] ?? map['Message'] ?? '').toString().trim();
      });
    } on DioException catch (e) {
      throw _toServerException(e);
    }
  }

  @override
  Future<ResendConfirmationResponseModel> resendConfirmationEmail({
    String? email,
    String? usernameOrEmail,
  }) async {
    try {
      final cleanEmail = email?.trim();
      final cleanIdentifier = usernameOrEmail?.trim();
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.resendConfirmationEmail,
        data: <String, dynamic>{
          if (cleanEmail != null && cleanEmail.isNotEmpty) 'email': cleanEmail,
          if (cleanIdentifier != null && cleanIdentifier.isNotEmpty)
            'usernameOrEmail': cleanIdentifier,
        },
      );
      return _parseEnvelope<ResendConfirmationResponseModel>(
        response,
        (raw) => ResendConfirmationResponseModel.fromJson(_asMap(raw)),
      );
    } on DioException catch (e) {
      throw _toServerException(e);
    }
  }

  @override
  Future<String> confirmEmailChange({required String code}) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.confirmEmailChange,
        data: <String, dynamic>{'code': code.trim()},
      );
      final body = response.data ?? const <String, dynamic>{};
      final envelope = ApiResponse<Map<String, dynamic>>.fromJson(
        body,
        (raw) => _asMap(raw),
      );
      if (!envelope.isSuccess) {
        final normalizedErrors = _normalizeFieldErrorKeys(
          envelope.extractValidationErrors(),
        );
        throw ServerException(
          envelope.message ?? 'Email change confirmation failed.',
          statusCode: envelope.statusCode,
          validationErrors: normalizedErrors.isEmpty ? null : normalizedErrors,
        );
      }
      final dataMsg = (envelope.data?['message'] ?? envelope.data?['Message'])
          ?.toString()
          .trim();
      if (dataMsg != null && dataMsg.isNotEmpty) return dataMsg;
      return envelope.message ?? 'Your email address has been changed.';
    } on DioException catch (e) {
      throw _toServerException(e);
    }
  }

  @override
  Future<String> forgotPassword({required String email}) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.forgotPassword,
        data: <String, dynamic>{'email': email.trim()},
      );
      return _parseEnvelope<String>(response, (raw) {
        final map = _asMap(raw);
        return (map['message'] ?? map['Message'] ?? '').toString().trim();
      });
    } on DioException catch (e) {
      throw _toServerException(e);
    }
  }

  @override
  Future<String> resetPassword({
    required String code,
    String? email,
    String? usernameOrEmail,
    required String newPassword,
    required String confirmNewPassword,
  }) async {
    try {
      final cleanEmail = email?.trim();
      final cleanIdentifier = usernameOrEmail?.trim();
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.resetPassword,
        data: <String, dynamic>{
          'code': code.trim(),
          if (cleanEmail != null && cleanEmail.isNotEmpty) 'email': cleanEmail,
          if (cleanIdentifier != null && cleanIdentifier.isNotEmpty)
            'usernameOrEmail': cleanIdentifier,
          'newPassword': newPassword,
          'confirmNewPassword': confirmNewPassword,
        },
      );
      return _parseEnvelope<String>(response, (raw) {
        final map = _asMap(raw);
        return (map['message'] ?? map['Message'] ?? '').toString().trim();
      });
    } on DioException catch (e) {
      throw _toServerException(e);
    }
  }

  @override
  Future<UserProfileSummaryModel> getProfile() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiConstants.userProfile,
      );
      return _parseEnvelope<UserProfileSummaryModel>(
        response,
        (raw) => UserProfileSummaryModel.fromJson(_asMap(raw)),
      );
    } on DioException catch (e) {
      throw _toServerException(e);
    }
  }

  @override
  Future<AuthTokensModel> completeProfile(CompleteProfileParams params) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.completeProfile,
        data: CompleteProfileRequestModel(params).toJson(),
      );
      return _parseEnvelope<AuthTokensModel>(
        response,
        (raw) => AuthTokensModel.fromJson(_asMap(raw)),
      );
    } on DioException catch (e) {
      throw _toServerException(e);
    }
  }

  T _parseEnvelope<T>(
    Response<Map<String, dynamic>> response,
    T Function(dynamic rawData) mapper,
  ) {
    final body = response.data;
    if (body == null) {
      throw ServerException(
        'Empty response from server.',
        statusCode: response.statusCode,
      );
    }
    final envelope = ApiResponse<T>.fromJson(body, mapper);
    if (!envelope.isSuccess || envelope.data == null) {
      final normalizedErrors = _normalizeFieldErrorKeys(
        envelope.extractValidationErrors(),
      );
      throw ServerException(
        envelope.message ?? 'Request failed.',
        statusCode: envelope.statusCode,
        validationErrors: normalizedErrors.isEmpty ? null : normalizedErrors,
      );
    }
    return envelope.data as T;
  }

  Map<String, dynamic> _asMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return const <String, dynamic>{};
  }

  ServerException _toServerException(
    DioException e, {
    bool detectUnverifiedEmail = false,
  }) {
    final parsed = DioErrorParser.parse(e);
    final msgLower = parsed.message.toLowerCase();
    if (parsed.statusCode == 429) {
      return RateLimitException(
        parsed.message,
        retryAfterSeconds: parsed.retryAfterSeconds,
      );
    }
    if (parsed.statusCode == 400 &&
        msgLower.contains('maximum verification attempts')) {
      return OtpAttemptsExceededException(parsed.message);
    }
    if (detectUnverifiedEmail) {
      if (parsed.code == 'EMAIL_NOT_CONFIRMED' ||
          (parsed.statusCode == 400 &&
              (msgLower.contains('email is not confirmed') ||
                  msgLower.contains('confirm your email')))) {
        return EmailNotConfirmedException(parsed.message);
      }
    }
    final normalizedErrors = _normalizeFieldErrorKeys(parsed.fieldErrors);
    return ServerException(
      parsed.message,
      statusCode: parsed.statusCode,
      errorCode: parsed.code,
      validationErrors: normalizedErrors.isEmpty ? null : normalizedErrors,
    );
  }

  /// Normalizes ASP.NET Identity error codes (`DuplicateUserName`,
  /// `InvalidUserName`, `DuplicateEmail`, `InvalidEmail`, `PasswordTooShort`,
  /// `PasswordRequires*`, etc.) into canonical DTO field keys (`username`,
  /// `email`, `password`) so Presentation never inspects Identity codes.
  static Map<String, List<String>> _normalizeFieldErrorKeys(
    Map<String, List<String>>? raw,
  ) {
    if (raw == null || raw.isEmpty) return const {};
    final normalized = <String, List<String>>{};
    for (final entry in raw.entries) {
      if (entry.value.isEmpty) continue;
      final key = _canonicalAuthFieldKey(entry.key);
      final bucket = normalized.putIfAbsent(key, () => <String>[]);
      for (final msg in entry.value) {
        if (!bucket.contains(msg)) {
          bucket.add(msg);
        }
      }
    }
    return normalized.map((k, v) => MapEntry(k, List<String>.unmodifiable(v)));
  }

  static String _canonicalAuthFieldKey(String rawKey) {
    final trimmed = rawKey.trim();
    final lower = trimmed.toLowerCase();
    if (lower == 'duplicateusername' || lower == 'invalidusername') {
      return 'username';
    }
    if (lower == 'duplicateemail' || lower == 'invalidemail') {
      return 'email';
    }
    if (lower.startsWith('password') &&
        lower != 'confirmpassword' &&
        lower != 'confirmnewpassword') {
      return 'password';
    }
    return trimmed;
  }
}
