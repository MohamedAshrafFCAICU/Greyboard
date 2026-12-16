import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/network/api_client.dart';
import 'package:grey_board/features/courses/data/datasources/course_calendar_remote_data_source.dart';
import 'package:grey_board/features/courses/domain/entities/course_calendar_event.dart';
import 'package:grey_board/features/courses/domain/entities/course_calendar_inputs.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockDio extends Mock implements Dio {}

void main() {
  late _MockApiClient apiClient;
  late _MockDio dio;
  late CourseCalendarRemoteDataSourceImpl dataSource;

  setUp(() {
    apiClient = _MockApiClient();
    dio = _MockDio();
    when(() => apiClient.dio).thenReturn(dio);
    dataSource = CourseCalendarRemoteDataSourceImpl(apiClient: apiClient);
  });

  test(
    'getCourseEvents parses UTC Z timestamps, enums, and auto-synced sources',
    () async {
      when(() => dio.get<dynamic>('/api/course/c1/calendar')).thenAnswer(
        (_) async => Response<dynamic>(
          requestOptions: RequestOptions(path: '/api/course/c1/calendar'),
          statusCode: 200,
          data: {
            'statusCode': 200,
            'success': true,
            'data': [
              {
                'id': 'ev1',
                'title': 'Assignment 1',
                'startDateTime': '2026-12-20T21:59:00',
                'endDateTime': '2026-12-20T21:59:00',
                'eventType': 'Assignment',
                'source': 'AutoAssignment',
                'linkedEntityId': 'a1',
                'color': '#F39C12',
                'isRecurring': false,
                'createdByUserName': 'System',
              },
            ],
          },
        ),
      );

      final result = await dataSource.getCourseEvents('c1');
      expect(result, hasLength(1));
      expect(
        result.first.eventType,
        equals(CourseCalendarEventType.assignment),
      );
      expect(
        result.first.source,
        equals(CourseCalendarEventSource.autoAssignment),
      );
      expect(result.first.startDateTime.isUtc, isTrue);
      expect(result.first.isAutoSynced, isTrue);
    },
  );

  test(
    'createEvent sends integer eventType 0..6 and UTC Z timestamps',
    () async {
      Map<String, dynamic>? capturedBody;
      when(
        () => dio.post<dynamic>(
          '/api/course/c1/calendar',
          data: any(named: 'data'),
        ),
      ).thenAnswer((inv) async {
        capturedBody = Map<String, dynamic>.from(
          inv.namedArguments[#data] as Map,
        );
        return Response<dynamic>(
          requestOptions: RequestOptions(path: '/api/course/c1/calendar'),
          statusCode: 201,
          data: {
            'statusCode': 201,
            'success': true,
            'data': [
              {
                'id': 'ev1',
                'title': 'Lab 1',
                'startDateTime': '2026-12-16T09:00:00Z',
                'endDateTime': '2026-12-16T10:30:00Z',
                'eventType': 'Lab',
                'source': 'Manual',
                'color': '#50C878',
                'isRecurring': true,
                'recurrenceGroupId': 'g1',
              },
            ],
          },
        );
      });

      final created = await dataSource.createEvent(
        CreateCourseCalendarEventInput(
          courseId: 'c1',
          title: 'Lab 1',
          startDateTime: DateTime.utc(2026, 12, 16, 9, 0),
          endDateTime: DateTime.utc(2026, 12, 16, 10, 30),
          eventType: CourseCalendarEventType.lab,
          isRecurring: true,
          recurrenceEndDate: DateTime.utc(2026, 12, 30, 23, 59),
        ),
      );

      expect(created, hasLength(1));
      expect(capturedBody!['eventType'], equals(1));
      expect(capturedBody!['startDateTime'], equals('2026-12-16T09:00:00Z'));
      expect(capturedBody!['isRecurring'], isTrue);
    },
  );

  test('maps 403/CourseDeleted to CourseAccessRevokedException and CannotEditAutoEvent inline', () async {
    when(() => dio.get<dynamic>('/api/course/c1/calendar')).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/api/course/c1/calendar'),
        response: Response(
          requestOptions: RequestOptions(path: '/api/course/c1/calendar'),
          statusCode: 403,
          data: {'message': 'Forbidden'},
        ),
        type: DioExceptionType.badResponse,
      ),
    );

    await expectLater(
      () => dataSource.getCourseEvents('c1'),
      throwsA(isA<CourseAccessRevokedException>()),
    );

    when(
      () => dio.put<dynamic>(
        '/api/course/c1/calendar/ev1',
        data: any(named: 'data'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/api/course/c1/calendar/ev1'),
        response: Response(
          requestOptions: RequestOptions(path: '/api/course/c1/calendar/ev1'),
          statusCode: 422,
          data: {
            'errorCode': 'CannotEditAutoEvent',
            'message': 'Auto-generated events from quizzes and assignments cannot be edited manually.',
          },
        ),
        type: DioExceptionType.badResponse,
      ),
    );

    await expectLater(
      () => dataSource.updateEvent(
        UpdateCourseCalendarEventInput(
          courseId: 'c1',
          eventId: 'ev1',
          title: 'Edit',
          startDateTime: DateTime.utc(2026, 12, 16, 9),
          endDateTime: DateTime.utc(2026, 12, 16, 10),
          eventType: CourseCalendarEventType.quiz,
        ),
      ),
      throwsA(
        isA<ServerException>().having(
          (e) => e.errorCode,
          'errorCode',
          CourseCalendarRemoteDataSourceImpl.cannotEditAutoEventCode,
        ),
      ),
    );
  });
}
