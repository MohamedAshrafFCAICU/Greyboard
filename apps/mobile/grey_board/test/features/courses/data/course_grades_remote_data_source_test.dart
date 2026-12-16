import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/api_constants.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/network/api_client.dart';
import 'package:grey_board/features/courses/data/datasources/course_grades_remote_data_source.dart';
import 'package:grey_board/features/courses/domain/entities/course_grades_inputs.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockDio extends Mock implements Dio {}

void main() {
  late _MockApiClient apiClient;
  late _MockDio dio;
  late CourseGradesRemoteDataSourceImpl dataSource;

  setUpAll(() {
    registerFallbackValue(RequestOptions(path: ''));
    registerFallbackValue(Options());
  });

  setUp(() {
    apiClient = _MockApiClient();
    dio = _MockDio();
    when(() => apiClient.dio).thenReturn(dio);
    dataSource = CourseGradesRemoteDataSourceImpl(apiClient: apiClient);
  });

  Response<dynamic> okResponse(dynamic data, {int statusCode = 200}) =>
      Response(
        requestOptions: RequestOptions(path: ''),
        statusCode: statusCode,
        data: data,
      );

  DioException dioError({
    required int statusCode,
    required dynamic data,
    String path = '/api/course/c1/gradebook',
  }) {
    final req = RequestOptions(path: path);
    return DioException(
      requestOptions: req,
      response: Response<dynamic>(
        requestOptions: req,
        statusCode: statusCode,
        data: data,
      ),
      type: DioExceptionType.badResponse,
    );
  }

  test('getGradebook applies strict student privacy filter when isStudentView is true', () async {
    when(() => dio.get<dynamic>(ApiConstants.courseGradebook('c1'))).thenAnswer(
      (_) async => okResponse({
        'statusCode': 200,
        'success': true,
        'data': {
          'totalMaxPoints': 10,
          'gradeItems': [
            {
              'gradeItemId': 'gi1',
              'name': 'Q1',
              'totalPoints': 10,
              'orderIndex': 0,
              'type': 'Quiz',
            },
          ],
          'students': [
            {
              'studentUserId': 'u_other',
              'fullName': 'Secret Peer',
              'grades': {'gi1': 9},
              'totalScore': 9,
              'totalPercentage': 90,
            },
            {
              'studentUserId': 'u_me',
              'fullName': 'Current Student',
              'grades': {'gi1': 8},
              'totalScore': 8,
              'totalPercentage': 80,
            },
          ],
        },
      }),
    );

    final bundle = await dataSource.getGradebook(
      'c1',
      isStudentView: true,
      currentUserId: 'U_ME',
    );

    expect(bundle.students, hasLength(1));
    expect(bundle.students.single.studentUserId, 'u_me');
  });

  test('importExternalGrades posts FormData with field name file and downloadGradebook returns bytes', () async {
    when(
      () => dio.post<dynamic>(
        ApiConstants.gradebookExternalGrades('c1'),
        data: any(named: 'data'),
        options: any(named: 'options'),
      ),
    ).thenAnswer(
      (_) async => okResponse({'statusCode': 200, 'success': true, 'data': {}}),
    );

    await dataSource.importExternalGrades(
      ImportExternalGradesInput(
        courseId: 'c1',
        filePath: '',
        fileName: 'midterm.xlsx',
        bytes: Uint8List.fromList([0x50, 0x4B, 0x03, 0x04]),
      ),
    );

    final captured = verify(
      () => dio.post<dynamic>(
        ApiConstants.gradebookExternalGrades('c1'),
        data: captureAny(named: 'data'),
        options: any(named: 'options'),
      ),
    ).captured;
    final formData = captured.single as FormData;
    expect(formData.files.single.key, 'file');
    expect(formData.files.single.value.filename, 'midterm.xlsx');

    final excelBytes = Uint8List.fromList([1, 2, 3, 4]);
    when(
      () => dio.get<List<int>>(
        ApiConstants.gradebookDownload('c1'),
        options: any(named: 'options'),
      ),
    ).thenAnswer(
      (_) async => Response<List<int>>(
        requestOptions: RequestOptions(path: ''),
        statusCode: 200,
        data: excelBytes,
      ),
    );

    final downloaded = await dataSource.downloadGradebook('c1');
    expect(downloaded, excelBytes);
  });

  test('classifies 403 INSTRUCTOR_ONLY inline and course 403/404 as CourseAccessRevokedException', () async {
    when(
      () => dio.put<dynamic>(
        ApiConstants.gradebookAssignStudentGrade('c1', 'gi1', 'u1'),
        data: any(named: 'data'),
      ),
    ).thenThrow(
      dioError(
        statusCode: 403,
        data: {
          'message': 'Only instructors can manage modules in this course.',
        },
      ),
    );

    await expectLater(
      dataSource.assignStudentGrade(
        const AssignStudentGradeInput(
          courseId: 'c1',
          gradeItemId: 'gi1',
          studentUserId: 'u1',
          score: 8,
        ),
      ),
      throwsA(
        isA<ServerException>().having(
          (e) => e.errorCode,
          'errorCode',
          CourseGradesRemoteDataSourceImpl.instructorOnlyCode,
        ),
      ),
    );

    when(() => dio.get<dynamic>(ApiConstants.courseGradebook('c1'))).thenThrow(
      dioError(
        statusCode: 403,
        data: {'message': 'You do not have permission to access this course.'},
      ),
    );

    await expectLater(
      dataSource.getGradebook('c1', isStudentView: true, currentUserId: 'u1'),
      throwsA(isA<CourseAccessRevokedException>()),
    );
  });

  test(
    'normalizes business error codes including bytes-encoded download errors',
    () async {
      when(
        () => dio.put<dynamic>(
          ApiConstants.gradebookAssignStudentGrade('c1', 'gi1', 'u1'),
          data: any(named: 'data'),
        ),
      ).thenThrow(
        dioError(
          statusCode: 422,
          data: {'message': 'Score (25) cannot exceed total points (20).'},
        ),
      );

      await expectLater(
        dataSource.assignStudentGrade(
          const AssignStudentGradeInput(
            courseId: 'c1',
            gradeItemId: 'gi1',
            studentUserId: 'u1',
            score: 25,
          ),
        ),
        throwsA(
          isA<ServerException>().having(
            (e) => e.errorCode,
            'errorCode',
            CourseGradesRemoteDataSourceImpl.scoreExceedsTotalPointsCode,
          ),
        ),
      );

      when(
        () => dio.get<List<int>>(
          ApiConstants.gradebookDownload('c1'),
          options: any(named: 'options'),
        ),
      ).thenThrow(
        dioError(
          statusCode: 403,
          data: utf8.encode(
            '{"message":"Only instructors can manage modules in this course."}',
          ),
        ),
      );

      await expectLater(
        dataSource.downloadGradebook('c1'),
        throwsA(
          isA<ServerException>().having(
            (e) => e.errorCode,
            'errorCode',
            CourseGradesRemoteDataSourceImpl.instructorOnlyCode,
          ),
        ),
      );
    },
  );
}
