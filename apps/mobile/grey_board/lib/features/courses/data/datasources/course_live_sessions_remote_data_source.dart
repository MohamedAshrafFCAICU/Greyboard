import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/models/api_response.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/services/device_context_service.dart';
import '../../../../core/utils/dio_error_parser.dart';
import '../../domain/entities/course_live_session.dart';
import '../models/course_live_session_model.dart';
import 'course_live_sessions_remote_helper.dart';

abstract class ICourseLiveSessionsRemoteDataSource {
  Future<List<CourseLiveSessionModel>> getLiveSessions(String courseId);

  Future<CourseLiveSessionModel> createLiveSession(
    CreateLiveSessionInput input,
  );

  Future<CourseLiveSessionModel> startLiveSession(
    String courseId,
    String sessionId,
  );

  Future<CourseLiveSessionModel> endLiveSession(
    String courseId,
    String sessionId,
  );

  Future<void> deleteLiveSession(String courseId, String sessionId);

  Future<JoinLiveSessionInfoModel> joinLiveSession(
    String courseId,
    String sessionId,
  );

  Future<void> reportViolation(ReportLiveSessionViolationInput input);

  Future<List<LiveSessionViolationModel>> getViolations(
    String courseId,
    String sessionId,
  );
}

class CourseLiveSessionsRemoteDataSourceImpl
    implements ICourseLiveSessionsRemoteDataSource {
  static const String instructorOnlyErrorCode =
      LiveSessionRemoteMapper.instructorOnlyErrorCode;
  static const String sessionNotFoundErrorCode =
      LiveSessionRemoteMapper.sessionNotFoundErrorCode;
  static const String sessionEndedErrorCode =
      LiveSessionRemoteMapper.sessionEndedErrorCode;
  static const String sessionNotLiveErrorCode =
      LiveSessionRemoteMapper.sessionNotLiveErrorCode;

  final ApiClient apiClient;
  final DeviceContextService? deviceContextService;

  const CourseLiveSessionsRemoteDataSourceImpl({
    required this.apiClient,
    this.deviceContextService,
  });

  String _resolveClientPlatform() {
    final fromService = deviceContextService?.clientPlatform.trim();
    if (fromService != null && fromService.isNotEmpty) return fromService;
    final fromApi = apiClient.devicePlatformProvider?.call()?.trim();
    if (fromApi != null && fromApi.isNotEmpty) return fromApi;
    return 'FlutterAndroid';
  }

  @override
  Future<List<CourseLiveSessionModel>> getLiveSessions(String courseId) async {
    try {
      final response = await apiClient.dio.get<dynamic>(
        ApiConstants.courseLiveSessions(courseId),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected live sessions response.');
      }
      final envelope = ApiResponse<List<CourseLiveSessionModel>>.fromJson(
        data,
        (raw) {
          if (raw is! List) return const <CourseLiveSessionModel>[];
          return raw
              .whereType<Map>()
              .map(
                (item) => CourseLiveSessionModel.fromJson(
                  Map<String, dynamic>.from(item),
                  fallbackCourseId: courseId,
                ),
              )
              .where((s) => s.id.isNotEmpty)
              .toList(growable: false);
        },
      );
      if (!envelope.isSuccess || envelope.data == null) {
        throw ServerException(
          envelope.message ?? DioErrorParser.serverErrorMessage,
          statusCode: response.statusCode,
          validationErrors: envelope.extractValidationErrors(),
        );
      }
      return envelope.data!;
    } on DioException catch (e) {
      throw LiveSessionRemoteMapper.toServerException(
        e,
        isCourseLevelRead: true,
      );
    }
  }

  @override
  Future<CourseLiveSessionModel> createLiveSession(
    CreateLiveSessionInput input,
  ) async {
    try {
      final payload = <String, dynamic>{
        'title': input.title.trim(),
        if (input.description != null && input.description!.trim().isNotEmpty)
          'description': input.description!.trim(),
        if (input.scheduledAtUtc != null)
          'scheduledAt': input.scheduledAtUtc!.toUtc().toIso8601String(),
        'startImmediately': input.startImmediately,
        'isStrictProtected': input.isStrictProtected,
        'enableWatermark': input.enableWatermark,
      };
      final response = await apiClient.dio.post<dynamic>(
        ApiConstants.courseLiveSessions(input.courseId),
        data: payload,
      );
      return LiveSessionRemoteMapper.parseSessionResponse(
        response,
        fallbackCourseId: input.courseId,
      );
    } on DioException catch (e) {
      throw LiveSessionRemoteMapper.toServerException(
        e,
        isCourseLevelRead: false,
      );
    }
  }

  @override
  Future<CourseLiveSessionModel> startLiveSession(
    String courseId,
    String sessionId,
  ) async {
    try {
      final response = await apiClient.dio.post<dynamic>(
        ApiConstants.startLiveSession(courseId, sessionId),
        data: const <String, dynamic>{},
      );
      return LiveSessionRemoteMapper.parseSessionResponse(
        response,
        fallbackCourseId: courseId,
      );
    } on DioException catch (e) {
      throw LiveSessionRemoteMapper.toServerException(
        e,
        isCourseLevelRead: false,
      );
    }
  }

  @override
  Future<CourseLiveSessionModel> endLiveSession(
    String courseId,
    String sessionId,
  ) async {
    try {
      final response = await apiClient.dio.post<dynamic>(
        ApiConstants.endLiveSession(courseId, sessionId),
        data: const <String, dynamic>{},
      );
      return LiveSessionRemoteMapper.parseSessionResponse(
        response,
        fallbackCourseId: courseId,
      );
    } on DioException catch (e) {
      throw LiveSessionRemoteMapper.toServerException(
        e,
        isCourseLevelRead: false,
      );
    }
  }

  @override
  Future<void> deleteLiveSession(String courseId, String sessionId) async {
    try {
      final response = await apiClient.dio.delete<dynamic>(
        ApiConstants.liveSessionById(courseId, sessionId),
      );
      LiveSessionRemoteMapper.ensureVoidEnvelopeSuccess(
        response.data,
        response.statusCode,
      );
    } on DioException catch (e) {
      throw LiveSessionRemoteMapper.toServerException(
        e,
        isCourseLevelRead: false,
      );
    }
  }

  @override
  Future<JoinLiveSessionInfoModel> joinLiveSession(
    String courseId,
    String sessionId,
  ) async {
    try {
      final clientPlatform = _resolveClientPlatform();
      final response = await apiClient.dio.post<dynamic>(
        ApiConstants.joinLiveSession(courseId, sessionId),
        data: <String, dynamic>{'clientPlatform': clientPlatform},
        options: Options(
          headers: <String, dynamic>{
            ApiConstants.greyboardClientHeader: clientPlatform,
          },
        ),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected join live session response.');
      }
      final envelope = ApiResponse<JoinLiveSessionInfoModel>.fromJson(data, (
        raw,
      ) {
        if (raw is! Map) {
          throw const ServerException('Unexpected join live session payload.');
        }
        return JoinLiveSessionInfoModel.fromJson(
          Map<String, dynamic>.from(raw),
        );
      });
      if (!envelope.isSuccess || envelope.data == null) {
        throw ServerException(
          envelope.message ?? DioErrorParser.serverErrorMessage,
          statusCode: response.statusCode,
          validationErrors: envelope.extractValidationErrors(),
        );
      }
      return envelope.data!;
    } on DioException catch (e) {
      throw LiveSessionRemoteMapper.toServerException(
        e,
        isCourseLevelRead: false,
      );
    }
  }

  @override
  Future<void> reportViolation(ReportLiveSessionViolationInput input) async {
    try {
      final response = await apiClient.dio.post<dynamic>(
        ApiConstants.liveSessionViolations(input.courseId, input.sessionId),
        data: <String, dynamic>{
          'violationType': input.violationType.wireValue,
          'details': input.details.trim(),
          'clientPlatform': _resolveClientPlatform(),
        },
      );
      LiveSessionRemoteMapper.ensureVoidEnvelopeSuccess(
        response.data,
        response.statusCode,
      );
    } on DioException catch (e) {
      throw LiveSessionRemoteMapper.toServerException(
        e,
        isCourseLevelRead: false,
      );
    }
  }

  @override
  Future<List<LiveSessionViolationModel>> getViolations(
    String courseId,
    String sessionId,
  ) async {
    try {
      final response = await apiClient.dio.get<dynamic>(
        ApiConstants.liveSessionViolations(courseId, sessionId),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Unexpected violations response.');
      }
      final envelope = ApiResponse<List<LiveSessionViolationModel>>.fromJson(
        data,
        (raw) {
          if (raw is! List) return const <LiveSessionViolationModel>[];
          return raw
              .whereType<Map>()
              .map(
                (item) => LiveSessionViolationModel.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .where((v) => v.id.isNotEmpty)
              .toList(growable: false);
        },
      );
      if (!envelope.isSuccess || envelope.data == null) {
        throw ServerException(
          envelope.message ?? DioErrorParser.serverErrorMessage,
          statusCode: response.statusCode,
          validationErrors: envelope.extractValidationErrors(),
        );
      }
      return envelope.data!;
    } on DioException catch (e) {
      throw LiveSessionRemoteMapper.toServerException(
        e,
        isCourseLevelRead: false,
      );
    }
  }
}
