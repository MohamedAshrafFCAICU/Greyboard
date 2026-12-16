import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/api_constants.dart';
import 'package:grey_board/core/network/api_client.dart';
import 'package:grey_board/features/notifications/data/datasources/notifications_remote_data_source.dart';
import 'package:grey_board/features/notifications/domain/entities/app_notification.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockDio extends Mock implements Dio {}

void main() {
  late _MockApiClient apiClient;
  late _MockDio dio;
  late NotificationsRemoteDataSourceImpl dataSource;

  setUp(() {
    apiClient = _MockApiClient();
    dio = _MockDio();
    when(() => apiClient.dio).thenReturn(dio);
    dataSource = NotificationsRemoteDataSourceImpl(apiClient: apiClient);
  });

  test('getTopNotifications parses ApiResponse data array payload and markAllAsRead hits PATCH read-all', () async {
    when(() => dio.get<dynamic>(ApiConstants.notificationsTop(15))).thenAnswer(
      (_) async => Response<dynamic>(
        requestOptions: RequestOptions(path: ApiConstants.notificationsTop(15)),
        statusCode: 200,
        data: {
          'statusCode': 200,
          'success': true,
          'data': [
            {
              'id': 'n-1',
              'userId': 'u-1',
              'courseId': '00000000-0000-0000-0000-000000000000',
              'courseName': 'System',
              'type': 'SystemAnnouncement',
              'title': 'Platform Maintenance',
              'message': 'Brief downtime tonight',
              'isRead': false,
              'resourceId': 'sa-1',
              'createdOn': '2026-12-16T12:00:00Z',
            },
          ],
        },
      ),
    );
    when(() => dio.patch<dynamic>(ApiConstants.notificationsMarkAllRead))
        .thenAnswer(
          (_) async => Response<dynamic>(
            requestOptions: RequestOptions(
              path: ApiConstants.notificationsMarkAllRead,
            ),
            statusCode: 200,
          ),
        );

    final items = await dataSource.getTopNotifications(15);

    expect(items.length, 1);
    expect(items.first.type, AppNotificationType.systemAnnouncement);
    expect(items.first.title, 'Platform Maintenance');

    await dataSource.markAllAsRead();
    verify(() => dio.patch<dynamic>(ApiConstants.notificationsMarkAllRead))
        .called(1);
  });
}
