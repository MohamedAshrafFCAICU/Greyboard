import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/media_limits.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/models/api_response.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/optional/multipart_upload_helper.dart';
import '../../../../core/utils/dio_error_parser.dart';
import '../../domain/entities/avatar_upload_input.dart';
import '../../domain/repositories/i_profile_repository.dart';
import '../models/user_profile_model.dart';

abstract class IProfileRemoteDataSource {
  Future<UserProfileModel> getProfile();

  Future<UserProfileModel> updateProfile(UpdateProfileParams params);

  Future<UserProfileModel> uploadProfilePicture(AvatarUploadInput input);

  Future<UserProfileModel> deleteProfilePicture();

  Future<String> changeEmail(String newEmail);

  Future<String> changePassword(ChangePasswordParams params);
}

class ProfileRemoteDataSourceImpl implements IProfileRemoteDataSource {
  final ApiClient apiClient;

  const ProfileRemoteDataSourceImpl({required this.apiClient});

  Dio get _dio => apiClient.dio;

  @override
  Future<UserProfileModel> getProfile() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiConstants.userProfile,
      );
      return _parseEnvelope<UserProfileModel>(
        response,
        (raw) => UserProfileModel.fromJson(_asMap(raw)),
      );
    } on DioException catch (e) {
      throw _toServerException(e);
    }
  }

  @override
  Future<UserProfileModel> updateProfile(UpdateProfileParams params) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        ApiConstants.userProfile,
        data: UserProfileModel.toUpdateRequestJson(params),
      );
      return _parseEnvelope<UserProfileModel>(
        response,
        (raw) => UserProfileModel.fromJson(_asMap(raw)),
      );
    } on DioException catch (e) {
      throw _toServerException(e);
    }
  }

  @override
  Future<UserProfileModel> uploadProfilePicture(AvatarUploadInput input) async {
    final resolvedPath = input.filePath.trim().isNotEmpty
        ? input.filePath
        : input.fileName;
    final xFile = input.bytes != null
        ? XFile.fromData(input.bytes!, name: input.fileName, path: resolvedPath)
        : XFile(resolvedPath, name: input.fileName);

    try {
      final response = await MultipartUploadHelper.postSingleImageMultipart(
        dio: _dio,
        endpoint: ApiConstants.userProfilePicture,
        fields: const <String, dynamic>{},
        imageFile: xFile,
        fileFieldName: 'file',
        filePrefix: 'avatar',
        maxBytes: MediaLimits.maxProfilePictureBytes,
      );
      final body = _asMap(response.data);
      final envelope = ApiResponse<UserProfileModel>.fromJson(
        body,
        (raw) => UserProfileModel.fromJson(_asMap(raw)),
      );
      if (!envelope.isSuccess || envelope.data == null) {
        throw ServerException(
          envelope.message ?? 'Profile picture upload failed.',
          statusCode: envelope.statusCode,
          validationErrors: envelope.extractValidationErrors(),
        );
      }
      return envelope.data!;
    } on MediaValidationFailure {
      rethrow;
    } on DioException catch (e) {
      throw _toServerException(e);
    }
  }

  @override
  Future<UserProfileModel> deleteProfilePicture() async {
    try {
      final response = await _dio.delete<Map<String, dynamic>>(
        ApiConstants.userProfilePicture,
      );
      return _parseEnvelope<UserProfileModel>(
        response,
        (raw) => UserProfileModel.fromJson(_asMap(raw)),
      );
    } on DioException catch (e) {
      throw _toServerException(e);
    }
  }

  @override
  Future<String> changeEmail(String newEmail) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.changeEmail,
        data: <String, dynamic>{'newEmail': newEmail.trim()},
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
  Future<String> changePassword(ChangePasswordParams params) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.changePassword,
        data: <String, dynamic>{
          'currentPassword': params.currentPassword,
          'newPassword': params.newPassword,
          'confirmNewPassword': params.confirmNewPassword,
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
      throw ServerException(
        envelope.message ?? 'Request failed.',
        statusCode: envelope.statusCode,
        validationErrors: envelope.extractValidationErrors(),
      );
    }
    return envelope.data as T;
  }

  Map<String, dynamic> _asMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return const <String, dynamic>{};
  }

  ServerException _toServerException(DioException e) {
    final parsed = DioErrorParser.parse(e);
    return ServerException(
      parsed.message,
      statusCode: parsed.statusCode,
      errorCode: parsed.code,
      validationErrors: parsed.fieldErrors.isEmpty ? null : parsed.fieldErrors,
    );
  }
}
