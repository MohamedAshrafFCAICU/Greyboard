import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/api_constants.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/network/api_client.dart';
import 'package:grey_board/features/courses/data/datasources/course_attendance_remote_data_source.dart';
import 'package:grey_board/features/courses/domain/entities/course_attendance_inputs.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockDio extends Mock implements Dio {}

void main() {
  late _MockApiClient apiClient;
  late _MockDio dio;
  late CourseAttendanceRemoteDataSourceImpl dataSource;

  setUp(() {
    apiClient = _MockApiClient();
    dio = _MockDio();
    when(() => apiClient.dio).thenReturn(dio);
    dataSource = CourseAttendanceRemoteDataSourceImpl(apiClient: apiClient);
  });

  Response<dynamic> okResponse(String path, dynamic data, {int status = 200}) {
    return Response<dynamic>(
      requestOptions: RequestOptions(path: path),
      statusCode: status,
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

  test('getAllAttendances parses topics and scans', () async {
    final path = ApiConstants.courseAttendance('c1');
    when(() => dio.get<dynamic>(path)).thenAnswer(
      (_) async => okResponse(path, {
        'statusCode': 200,
        'success': true,
        'data': [
          {
            'id': 'a1',
            'topicName': 'Lecture 1',
            'totalNumberOfAttendedStudents': 1,
            'totalPoints': 5.0,
            'scans': [
              {
                'scanId': 's1',
                'studentUserId': 'u1',
                'studentIdInCourse': 'S100',
                'studentFullName': 'Omar Ali',
              },
            ],
          },
        ],
      }),
    );

    final topics = await dataSource.getAllAttendances('c1');
    expect(topics, hasLength(1));
    expect(topics.first.topicName, 'Lecture 1');
    expect(topics.first.scans.single.studentIdInCourse, 'S100');
  });

  test('getAllAttendances maps 403 to CourseAccessRevokedException', () async {
    final path = ApiConstants.courseAttendance('c1');
    when(() => dio.get<dynamic>(path)).thenThrow(
      dioError(path, statusCode: 403, data: {'message': 'Forbidden'}),
    );

    await expectLater(
      () => dataSource.getAllAttendances('c1'),
      throwsA(isA<CourseAccessRevokedException>()),
    );
  });

  test('getStudentPublishedAttendance filters strictly to Attendance items and currentUserId', () async {
    final path = ApiConstants.courseGradebook('c1');
    when(() => dio.get<dynamic>(path)).thenAnswer(
      (_) async => okResponse(path, {
        'statusCode': 200,
        'success': true,
        'data': {
          'gradeItems': [
            {
              'gradeItemId': 'g1',
              'name': 'Lab 1',
              'totalPoints': 5,
              'type': 'Attendance',
              'attendanceId': 'a1',
            },
            {
              'gradeItemId': 'g2',
              'name': 'Lab 2',
              'totalPoints': 5,
              'type': 'Attendance',
              'attendanceId': 'a2',
            },
            {
              'gradeItemId': 'g3',
              'name': 'Quiz 1',
              'totalPoints': 10,
              'type': 'Quiz',
              'quizId': 'q1',
            },
          ],
          'students': [
            {
              'studentUserId': 'other-user',
              'grades': {'g1': 5, 'g2': 5, 'g3': 10},
            },
            {
              'studentUserId': 'me-123',
              'grades': {'g1': 5, 'g3': 8},
            },
          ],
        },
      }),
    );

    final records = await dataSource.getStudentPublishedAttendance(
      'c1',
      currentUserId: 'ME-123',
    );
    expect(records, hasLength(2));
    expect(records[0].topicName, 'Lab 1');
    expect(records[0].hasAttended, isTrue);
    expect(records[0].score, 5.0);
    expect(records[1].topicName, 'Lab 2');
    expect(records[1].hasAttended, isFalse);
    expect(records[1].score, isNull);
  });

  test(
    'generateQrCode parses UTC expiresAt defensively when Z is absent',
    () async {
      final path = ApiConstants.generateAttendanceQr('c1');
      when(() => dio.post<dynamic>(path, data: any(named: 'data'))).thenAnswer(
        (_) async => okResponse(path, {
          'statusCode': 201,
          'success': true,
          'data': {
            'qrCodeId': 'qr1',
            'generatedCode': 'ABCD2345',
            'expiresAt': '2026-12-15T18:00:00',
            'durationInMinutes': 15,
            'attendanceId': 'a1',
            'topicName': 'Lecture 1',
          },
        }, status: 201),
      );

      final res = await dataSource.generateQrCode(
        const GenerateAttendanceQrInput(
          courseId: 'c1',
          topicName: 'Lecture 1',
          durationInMinutes: 15,
          expectedNumberOfStudents: 30,
          points: 5,
        ),
      );
      expect(res.generatedCode, 'ABCD2345');
      expect(res.expiresAtUtc.isUtc, isTrue);
    },
  );

  test('addStudentManually keeps 404 inline as STUDENT_NOT_FOUND instead of CourseAccessRevokedException', () async {
    final path = ApiConstants.attendanceAddStudent('c1', 'a1');
    when(() => dio.post<dynamic>(path, data: any(named: 'data'))).thenThrow(
      dioError(
        path,
        statusCode: 404,
        data: {
          'message': "No accepted student found with ID '999' in this course.",
        },
      ),
    );

    await expectLater(
      () => dataSource.addStudentManually(
        const AddStudentAttendanceInput(
          courseId: 'c1',
          attendanceId: 'a1',
          studentIdInCourse: '999',
        ),
      ),
      throwsA(
        isA<ServerException>()
            .having(
              (e) => e,
              'not revoked',
              isNot(isA<CourseAccessRevokedException>()),
            )
            .having(
              (e) => e.errorCode,
              'errorCode',
              CourseAttendanceRemoteDataSourceImpl.studentNotFoundCode,
            ),
      ),
    );
  });

  test('scanCode normalizes 422 business error codes', () async {
    final path = ApiConstants.scanAttendanceQr('c1');
    when(() => dio.post<dynamic>(path, data: any(named: 'data'))).thenThrow(
      dioError(
        path,
        statusCode: 422,
        data: {
          'message': 'This QR code has expired.',
          'details': 'QRCodeExpired',
        },
      ),
    );

    await expectLater(
      () => dataSource.scanCode(
        const ScanAttendanceCodeInput(courseId: 'c1', code: 'abcd2345'),
      ),
      throwsA(
        isA<ServerException>().having(
          (e) => e.errorCode,
          'errorCode',
          CourseAttendanceRemoteDataSourceImpl.qrCodeExpiredCode,
        ),
      ),
    );
  });

  test('getAllAttendances parses isPublished and publishGrades normalizes AlreadyPublished 422', () async {
    final listPath = ApiConstants.courseAttendance('c1');
    when(() => dio.get<dynamic>(listPath)).thenAnswer(
      (_) async => okResponse(listPath, {
        'statusCode': 200,
        'success': true,
        'data': [
          {
            'id': 'a1',
            'topicName': 'Lecture 1',
            'totalNumberOfAttendedStudents': 1,
            'totalPoints': 5.0,
            'isPublished': true,
            'scans': [],
          },
          {
            'id': 'a2',
            'topicName': 'Lecture 2',
            'totalNumberOfAttendedStudents': 0,
            'totalPoints': 5.0,
            'isPublished': false,
            'scans': [],
          },
        ],
      }),
    );

    final topics = await dataSource.getAllAttendances('c1');
    expect(topics[0].isPublished, isTrue);
    expect(topics[1].isPublished, isFalse);

    final pubPath = ApiConstants.publishAttendanceGrades('c1', 'a1');
    when(() => dio.post<dynamic>(pubPath, data: any(named: 'data'))).thenThrow(
      dioError(
        pubPath,
        statusCode: 422,
        data: {
          'message':
              'Grades for this attendance topic have already been published.',
          'details': 'AlreadyPublished',
        },
      ),
    );

    await expectLater(
      () => dataSource.publishGrades(
        const PublishAttendanceGradesInput(courseId: 'c1', attendanceId: 'a1'),
      ),
      throwsA(
        isA<ServerException>().having(
          (e) => e.errorCode,
          'errorCode',
          CourseAttendanceRemoteDataSourceImpl.alreadyPublishedCode,
        ),
      ),
    );
  });
}
