import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/api_constants.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/network/api_client.dart';
import 'package:grey_board/core/network/course_forbidden_classifier.dart';
import 'package:grey_board/features/courses/data/datasources/course_people_remote_data_source.dart';
import 'package:grey_board/features/courses/domain/entities/course_member.dart';
import 'package:grey_board/features/courses/domain/entities/course_people_inputs.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockDio extends Mock implements Dio {}

void main() {
  late _MockApiClient apiClient;
  late _MockDio dio;
  late CoursePeopleRemoteDataSourceImpl dataSource;

  setUp(() {
    apiClient = _MockApiClient();
    dio = _MockDio();
    when(() => apiClient.dio).thenReturn(dio);
    dataSource = CoursePeopleRemoteDataSourceImpl(apiClient: apiClient);
  });

  Response<dynamic> okResponse(String path, dynamic data) {
    return Response<dynamic>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: data,
    );
  }

  DioException dioError(
    String path, {
    required int statusCode,
    required dynamic data,
  }) {
    return DioException(
      requestOptions: RequestOptions(path: path),
      response: Response<dynamic>(
        requestOptions: RequestOptions(path: path),
        statusCode: statusCode,
        data: data,
      ),
      type: DioExceptionType.badResponse,
    );
  }

  test(
    'getCourseEnrollments parses numberOfStudents and profilePicUrl',
    () async {
      final path = ApiConstants.courseEnrollments('c1');
      when(() => dio.get<dynamic>(path)).thenAnswer(
        (_) async => okResponse(path, {
          'statusCode': 200,
          'success': true,
          'data': {
            'numberOfStudents': 12,
            'enrollments': [
              {
                'userId': 'u1',
                'firstName': 'Ada',
                'lastName': 'Lovelace',
                'email': 'ada@fcai.edu',
                'profilePicUrl': '/uploads/ada.png',
                'studentIdInCourse': null,
                'role': 'Instructor',
                'enrollmentRequestedAt': '2026-10-01T10:00:00',
              },
              {
                'userId': 'u2',
                'firstName': 'Alan',
                'lastName': 'Turing',
                'email': 'alan@fcai.edu',
                'profilePicUrl': null,
                'studentIdInCourse': '2026001',
                'role': 'Student',
                'enrollmentRequestedAt': '2026-10-02T11:00:00Z',
              },
            ],
          },
        }),
      );

      final result = await dataSource.getCourseEnrollments('c1');
      expect(result.numberOfStudents, 12);
      expect(result.enrollments, hasLength(2));
      expect(result.enrollments[0].role, CourseMemberRole.instructor);
      expect(result.enrollments[0].profilePicUrl, '/uploads/ada.png');
      expect(result.enrollments[0].enrollmentRequestedAt?.isUtc, isTrue);
      expect(result.enrollments[1].role, CourseMemberRole.student);
      expect(result.enrollments[1].studentIdInCourse, '2026001');
    },
  );

  test('getWaitingList returns empty list when backend throws WaitlistDisabled 422', () async {
    final path = ApiConstants.courseWaitingList('c1');
    when(() => dio.get<dynamic>(path)).thenThrow(
      dioError(
        path,
        statusCode: 422,
        data: {
          'statusCode': 422,
          'success': false,
          'message': 'Waitlist is not enabled for this course.',
          'details': 'WaitlistDisabled',
        },
      ),
    );

    final result = await dataSource.getWaitingList('c1');
    expect(result, isEmpty);
  });

  test('respondToEnrollment sends integer wire enum 0 or 1', () async {
    final path = ApiConstants.respondToEnrollment('c1');
    when(
      () => dio.post<dynamic>(path, data: any(named: 'data')),
    ).thenAnswer((_) async => okResponse(path, {'success': true, 'data': {}}));

    await dataSource.respondToEnrollment(
      courseId: 'c1',
      userId: 'u2',
      response: EnrollmentResponseChoice.accept,
    );

    verify(
      () => dio.post<dynamic>(
        path,
        data: {'enrollmentUserId': 'u2', 'response': 1},
      ),
    ).called(1);
  });

  test(
    'respondToEnrollmentsBulk parses BulkEnrollmentRespondResultModel',
    () async {
      final path = ApiConstants.respondToEnrollmentsBulk('c1');
      when(() => dio.post<dynamic>(path, data: any(named: 'data'))).thenAnswer(
        (_) async => okResponse(path, {
          'success': true,
          'data': {
            'totalProcessed': 3,
            'acceptedCount': 2,
            'rejectedCount': 0,
            'rejectedDueToCapacityCount': 1,
          },
        }),
      );

      final res = await dataSource.respondToEnrollmentsBulk(
        courseId: 'c1',
        userIds: const ['u1', 'u2', 'u3'],
        response: EnrollmentResponseChoice.accept,
      );

      expect(res.totalProcessed, 3);
      expect(res.acceptedCount, 2);
      expect(res.rejectedDueToCapacityCount, 1);
    },
  );

  test('manageEnrollment distinguishes Creator-only 403 from course access revocation', () async {
    final path = ApiConstants.manageEnrollment('c1');
    when(() => dio.post<dynamic>(path, data: any(named: 'data'))).thenThrow(
      dioError(
        path,
        statusCode: 403,
        data: {
          'statusCode': 403,
          'success': false,
          'message': 'Only the course creator can assign the instructor role.',
        },
      ),
    );

    await expectLater(
      () => dataSource.manageEnrollment(
        courseId: 'c1',
        userId: 'u2',
        action: CoursePeopleAction.assignInstructor,
      ),
      throwsA(
        isA<ServerException>().having(
          (e) => e.errorCode,
          'errorCode',
          CoursePeopleRemoteDataSourceImpl.creatorOnlyActionCode,
        ),
      ),
    );
  });

  test('getCourseEnrollments maps 403 to CourseAccessRevokedException', () async {
    final path = ApiConstants.courseEnrollments('c1');
    when(() => dio.get<dynamic>(path)).thenThrow(
      dioError(
        path,
        statusCode: 403,
        data: {
          'statusCode': 403,
          'success': false,
          'message':
              'Only the course creator or instructors can perform this action.',
        },
      ),
    );

    await expectLater(
      () => dataSource.getCourseEnrollments('c1'),
      throwsA(isA<CourseAccessRevokedException>()),
    );
  });

  test('manageEnrollment maps target enrollment 404 to ENROLLMENT_NOT_FOUND inline', () async {
    final path = ApiConstants.manageEnrollment('c1');
    when(() => dio.post<dynamic>(path, data: any(named: 'data'))).thenThrow(
      dioError(
        path,
        statusCode: 404,
        data: {
          'statusCode': 404,
          'success': false,
          'message': "Enrollment for user 'u2' was not found in this course.",
        },
      ),
    );

    await expectLater(
      () => dataSource.manageEnrollment(
        courseId: 'c1',
        userId: 'u2',
        action: CoursePeopleAction.remove,
      ),
      throwsA(
        isA<ServerException>().having(
          (e) => e.errorCode,
          'errorCode',
          CoursePeopleRemoteDataSourceImpl.enrollmentNotFoundCode,
        ),
      ),
    );
  });

  test('getCourseEnrollments parses bound device metadata and resetStudentDevice POSTs endpoint', () async {
    final listPath = ApiConstants.courseEnrollments('c1');
    when(() => dio.get<dynamic>(listPath)).thenAnswer(
      (_) async => okResponse(listPath, {
        'statusCode': 200,
        'success': true,
        'data': {
          'numberOfStudents': 1,
          'enrollments': [
            {
              'userId': 'u2',
              'firstName': 'Alan',
              'lastName': 'Turing',
              'email': 'alan@fcai.edu',
              'role': 'Student',
              'boundDeviceName': 'Google Pixel 9',
              'boundDevicePlatform': 'FlutterAndroid',
              'deviceBoundAt': '2026-12-01T08:00:00Z',
              'hasBoundDevice': true,
            },
          ],
        },
      }),
    );

    final result = await dataSource.getCourseEnrollments('c1');
    expect(result.enrollments.single.hasBoundDevice, isTrue);
    expect(result.enrollments.single.boundDeviceName, 'Google Pixel 9');
    expect(result.enrollments.single.boundDevicePlatform, 'FlutterAndroid');
    expect(result.enrollments.single.deviceBoundAt?.isUtc, isTrue);

    final resetPath = ApiConstants.resetStudentDevice('c1', 'u2');
    when(() => dio.post<dynamic>(resetPath)).thenAnswer(
      (_) async => okResponse(resetPath, {'statusCode': 200, 'success': true}),
    );

    await dataSource.resetStudentDevice(courseId: 'c1', studentUserId: 'u2');
    verify(() => dio.post<dynamic>(resetPath)).called(1);
  });

  test('getCourseEnrollments treats DEVICE_LOCKED 403 as ServerException instead of revocation', () async {
    final path = ApiConstants.courseEnrollments('c1');
    when(() => dio.get<dynamic>(path)).thenThrow(
      dioError(
        path,
        statusCode: 403,
        data: {
          'statusCode': 403,
          'success': false,
          'message':
              'This course is locked to the device registered when you joined.',
        },
      ),
    );

    await expectLater(
      () => dataSource.getCourseEnrollments('c1'),
      throwsA(
        isA<ServerException>().having(
          (e) => e.errorCode,
          'errorCode',
          CourseForbiddenClassifier.deviceLockedCode,
        ),
      ),
    );
  });
}
