import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/dio_error_parser.dart';
import '../models/app_notification_model.dart';

abstract interface class INotificationsRemoteDataSource {
  Future<List<AppNotificationModel>> getTopNotifications(int top);

  Future<void> markAsRead(String notificationId);

  Future<void> markAllAsRead();
}

class NotificationsRemoteDataSourceImpl
    implements INotificationsRemoteDataSource {
  final ApiClient apiClient;

  const NotificationsRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<List<AppNotificationModel>> getTopNotifications(int top) async {
    try {
      final response = await apiClient.dio.get<dynamic>(
        ApiConstants.notificationsTop(top),
      );
      final rawList = _extractDataList(response.data);
      final models = <AppNotificationModel>[];
      for (final item in rawList) {
        if (item is! Map) continue;
        final model = AppNotificationModel.fromJson(
          Map<String, dynamic>.from(item),
        );
        if (model != null) models.add(model);
      }
      return List<AppNotificationModel>.unmodifiable(models);
    } on DioException catch (e) {
      throw _toServerException(e);
    }
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    try {
      await apiClient.dio.patch<dynamic>(
        ApiConstants.notificationMarkRead(notificationId),
      );
    } on DioException catch (e) {
      throw _toServerException(e);
    }
  }

  @override
  Future<void> markAllAsRead() async {
    try {
      await apiClient.dio.patch<dynamic>(ApiConstants.notificationsMarkAllRead);
    } on DioException catch (e) {
      throw _toServerException(e);
    }
  }

  List<dynamic> _extractDataList(dynamic body) {
    if (body is List) return body;
    if (body is Map) {
      final data = body['data'] ?? body['Data'];
      if (data is List) return data;
    }
    return const <dynamic>[];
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
