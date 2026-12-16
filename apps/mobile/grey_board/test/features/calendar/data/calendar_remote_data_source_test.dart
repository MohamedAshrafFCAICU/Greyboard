import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/api_constants.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/network/api_client.dart';
import 'package:grey_board/features/calendar/data/datasources/calendar_remote_data_source.dart';
import 'package:grey_board/features/calendar/domain/entities/calendar_event.dart';
import 'package:grey_board/features/calendar/domain/entities/calendar_inputs.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockDio extends Mock implements Dio {}

void main() {
  late _MockApiClient apiClient;
  late _MockDio dio;
  late CalendarRemoteDataSourceImpl dataSource;

  setUp(() {
    apiClient = _MockApiClient();
    dio = _MockDio();
    when(() => apiClient.dio).thenReturn(dio);
    dataSource = CalendarRemoteDataSourceImpl(apiClient: apiClient);
  });

  test('getAggregatedEvents parses mixed course & personal events with UTC normalization', () async {
    when(() => dio.get<dynamic>(ApiConstants.personalCalendar)).thenAnswer(
      (_) async => Response<dynamic>(
        requestOptions: RequestOptions(path: ApiConstants.personalCalendar),
        statusCode: 200,
        data: {
          'statusCode': 200,
          'success': true,
          'data': [
            {
              'id': 'c_ev1',
              'title': 'Algorithms Lecture',
              'startDateTime': '2026-12-20T09:00:00',
              'endDateTime': '2026-12-20T10:30:00',
              'color': '#4A90D9',
              'eventSource': 'course',
              'courseId': 'c1',
              'courseName': 'Algorithms',
              'eventType': 'Lecture',
              'isRecurring': false,
            },
            {
              'id': 'p_ev1',
              'title': 'Dentist',
              'startDateTime': '2026-12-21T14:00:00Z',
              'endDateTime': '2026-12-21T15:00:00Z',
              'color': '',
              'eventSource': 'personal',
              'isRecurring': false,
            },
          ],
        },
      ),
    );

    final result = await dataSource.getAggregatedEvents();
    expect(result, hasLength(2));
    expect(result.first.isCourse, isTrue);
    expect(result.first.courseId, equals('c1'));
    expect(result.first.courseName, equals('Algorithms'));
    expect(result.first.eventType, equals(CalendarCourseEventType.lecture));
    expect(result.first.startDateTime.isUtc, isTrue);

    expect(result.last.isPersonal, isTrue);
    expect(result.last.colorHex, equals(CalendarEvent.defaultPersonalColorHex));
  });

  test('createPersonalEvent defaults UserCalendarEventResponse eventSource to personal', () async {
    when(
      () => dio.post<dynamic>(
        ApiConstants.personalCalendarEvents,
        data: any(named: 'data'),
      ),
    ).thenAnswer(
      (_) async => Response<dynamic>(
        requestOptions: RequestOptions(
          path: ApiConstants.personalCalendarEvents,
        ),
        statusCode: 201,
        data: {
          'statusCode': 201,
          'success': true,
          'data': [
            {
              'id': 'p1',
              'title': 'Study Block',
              'startDateTime': '2026-12-22T09:00:00Z',
              'endDateTime': '2026-12-22T10:00:00Z',
              'color': '#8b5cf6',
              'isRecurring': false,
            },
          ],
        },
      ),
    );

    final created = await dataSource.createPersonalEvent(
      CreatePersonalEventInput(
        title: 'Study Block',
        startDateTime: DateTime.utc(2026, 12, 22, 9),
        endDateTime: DateTime.utc(2026, 12, 22, 10),
        colorHex: '#8b5cf6',
      ),
    );

    expect(created, hasLength(1));
    expect(created.first.isPersonal, isTrue);
    expect(created.first.colorHex, equals('#8b5cf6'));
  });

  test('normalizes 404 EVENT_NOT_FOUND, 422 EventDeleted, and transport NetworkException', () async {
    when(
      () => dio.delete<dynamic>(
        ApiConstants.personalCalendarEventById('p1'),
        queryParameters: {'deleteAll': false},
      ),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(
          path: ApiConstants.personalCalendarEventById('p1'),
        ),
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: RequestOptions(
            path: ApiConstants.personalCalendarEventById('p1'),
          ),
          statusCode: 404,
          data: {'message': 'Not found'},
        ),
      ),
    );

    await expectLater(
      dataSource.deletePersonalEvent(
        const DeletePersonalEventInput(eventId: 'p1'),
      ),
      throwsA(
        isA<ServerException>().having(
          (e) => e.errorCode,
          'errorCode',
          CalendarRemoteDataSourceImpl.eventNotFoundCode,
        ),
      ),
    );

    when(
      () => dio.put<dynamic>(
        ApiConstants.personalCalendarEventById('p1'),
        data: any(named: 'data'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(
          path: ApiConstants.personalCalendarEventById('p1'),
        ),
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: RequestOptions(
            path: ApiConstants.personalCalendarEventById('p1'),
          ),
          statusCode: 422,
          data: {'code': 'EventDeleted', 'message': 'Deleted'},
        ),
      ),
    );

    await expectLater(
      dataSource.updatePersonalEvent(
        UpdatePersonalEventInput(
          eventId: 'p1',
          title: 'X',
          startDateTime: DateTime.utc(2026, 12, 22, 9),
          endDateTime: DateTime.utc(2026, 12, 22, 10),
        ),
      ),
      throwsA(
        isA<ServerException>().having(
          (e) => e.errorCode,
          'errorCode',
          CalendarRemoteDataSourceImpl.eventDeletedCode,
        ),
      ),
    );

    when(() => dio.get<dynamic>(ApiConstants.personalCalendar)).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: ApiConstants.personalCalendar),
        type: DioExceptionType.connectionError,
      ),
    );

    await expectLater(
      dataSource.getAggregatedEvents(),
      throwsA(
        isA<ServerException>().having(
          (e) => e.statusCode,
          'statusCode',
          isNull,
        ),
      ),
    );
  });
}
