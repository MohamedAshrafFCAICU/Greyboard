import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/network/api_client.dart';
import 'package:grey_board/features/courses/data/datasources/course_remote_data_source.dart';
import 'package:grey_board/features/courses/domain/entities/join_course_result.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockDio extends Mock implements Dio {}

void main() {
  late _MockApiClient apiClient;
  late _MockDio dio;
  late CourseRemoteDataSourceImpl dataSource;

  setUp(() {
    apiClient = _MockApiClient();
    dio = _MockDio();
    when(() => apiClient.dio).thenReturn(dio);
    dataSource = CourseRemoteDataSourceImpl(apiClient: apiClient);
  });

  group('CourseRemoteDataSourceImpl.joinCourse error normalization', () {
    test(
      'maps student ID required 422 to StudentIdRequiredException',
      () async {
        final requestOptions = RequestOptions(path: '/api/course/join');
        when(
          () => dio.post<dynamic>(any(), data: any(named: 'data')),
        ).thenThrow(
          DioException(
            requestOptions: requestOptions,
            type: DioExceptionType.badResponse,
            response: Response<Map<String, dynamic>>(
              requestOptions: requestOptions,
              statusCode: 422,
              data: {
                'message': 'This course requires you to enter your student ID.',
              },
            ),
          ),
        );

        await expectLater(
          () => dataSource.joinCourse(const JoinCourseInput(courseId: 'c1')),
          throwsA(isA<StudentIdRequiredException>()),
        );
      },
    );

    test(
      'maps entry code required 422 to EntryCodeRequiredException',
      () async {
        final requestOptions = RequestOptions(path: '/api/course/join');
        when(() => dio.post<dynamic>(any(), data: any(named: 'data')))
            .thenThrow(
              DioException(
                requestOptions: requestOptions,
                type: DioExceptionType.badResponse,
                response: Response<Map<String, dynamic>>(
                  requestOptions: requestOptions,
                  statusCode: 422,
                  data: {'message': 'Please use the course code to join.'},
                ),
              ),
            );

        await expectLater(
          () => dataSource.joinCourse(const JoinCourseInput(courseId: 'c1')),
          throwsA(isA<EntryCodeRequiredException>()),
        );
      },
    );

    test(
      'normalizes StudentIdInCourse taken error to canonical studentIdInCourse',
      () async {
        final requestOptions = RequestOptions(path: '/api/course/join');
        when(() => dio.post<dynamic>(any(), data: any(named: 'data')))
            .thenThrow(
              DioException(
                requestOptions: requestOptions,
                type: DioExceptionType.badResponse,
                response: Response<Map<String, dynamic>>(
                  requestOptions: requestOptions,
                  statusCode: 422,
                  data: {
                    'message': 'The provided student ID is already in use by another student in this course.',
                  },
                ),
              ),
            );

        await expectLater(
          () => dataSource.joinCourse(
            const JoinCourseInput(courseId: 'c1', studentIdInCourse: '111'),
          ),
          throwsA(
            isA<ServerException>().having(
              (e) => e.validationErrors?['studentIdInCourse'],
              'studentIdInCourse',
              isNotEmpty,
            ),
          ),
        );
      },
    );
  });
}
