import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/api_constants.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/network/api_client.dart';
import 'package:grey_board/core/network/course_forbidden_classifier.dart';
import 'package:grey_board/core/services/device_context_service.dart';
import 'package:grey_board/features/courses/data/datasources/course_remote_data_source.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/cover_image_upload_input.dart';
import 'package:grey_board/features/courses/domain/entities/create_course_input.dart';
import 'package:grey_board/features/courses/domain/entities/delete_course_options.dart';
import 'package:grey_board/features/courses/domain/entities/join_course_result.dart';
import 'package:grey_board/features/courses/domain/entities/update_course_input.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockDio extends Mock implements Dio {}

class _MockDeviceContextService extends Mock implements DeviceContextService {}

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

  group('CourseRemoteDataSourceImpl Step 3B-1 workspace methods', () {
    Map<String, dynamic> validCourseResponseJson({String? coverUrl}) => {
      'success': true,
      'data': {
        'courseId': 'c1',
        'courseName': 'Algorithms',
        'courseCode': 'CS 201',
        'description': 'Graph theory',
        'coverImageUrl': coverUrl,
        'maxStudents': 50,
        'specifiedDomain': 'cu.edu.eg',
        'generatedCode': 'ALG12345',
        'coursePolicy': 'No late work',
        'gradingPolicy': 'Final 60%',
        'numberOfStudentsEnrolled': 12,
        'allowWaitlist': true,
        'visibility': 0,
        'userRole': 'Creator',
      },
    };

    test('getCourseById parses GetCourseResponse and maps 403/404/CourseDeleted to CourseAccessRevokedException', () async {
      when(() => dio.get<dynamic>('/api/course/c1')).thenAnswer(
        (_) async => Response<dynamic>(
          requestOptions: RequestOptions(path: '/api/course/c1'),
          statusCode: 200,
          data: validCourseResponseJson(coverUrl: '/uploads/covers/c1.png'),
        ),
      );

      final detail = await dataSource.getCourseById('c1');
      expect(detail.courseId, equals('c1'));
      expect(detail.visibility, equals(CourseVisibility.public));
      expect(detail.userRole, equals(CourseUserRole.creator));
      expect(detail.generatedCode, equals('ALG12345'));

      for (final status in [403, 404]) {
        when(() => dio.get<dynamic>('/api/course/c_bad')).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/api/course/c_bad'),
            type: DioExceptionType.badResponse,
            response: Response<dynamic>(
              requestOptions: RequestOptions(path: '/api/course/c_bad'),
              statusCode: status,
              data: {'message': 'Denied'},
            ),
          ),
        );
        await expectLater(
          () => dataSource.getCourseById('c_bad'),
          throwsA(isA<CourseAccessRevokedException>()),
        );
      }

      when(() => dio.get<dynamic>('/api/course/c_del')).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/api/course/c_del'),
          type: DioExceptionType.badResponse,
          response: Response<dynamic>(
            requestOptions: RequestOptions(path: '/api/course/c_del'),
            statusCode: 400,
            data: {
              'code': 'CourseDeleted',
              'message': 'This course has been deleted.',
            },
          ),
        ),
      );
      await expectLater(
        () => dataSource.getCourseById('c_del'),
        throwsA(isA<CourseAccessRevokedException>()),
      );
    });

    test(
      'updateCourse handles all 4 cover modes and preserves IdGenType',
      () async {
        FormData? capturedForm;
        when(
          () => dio.put<dynamic>(
            '/api/course/c1',
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer((inv) async {
          capturedForm = inv.namedArguments[#data] as FormData;
          return Response<dynamic>(
            requestOptions: RequestOptions(path: '/api/course/c1'),
            statusCode: 200,
            data: validCourseResponseJson(coverUrl: '/uploads/covers/new.png'),
          );
        });

        // 1. New file upload
        final pngBytes = Uint8List.fromList([
          0x89,
          0x50,
          0x4E,
          0x47,
          0x0D,
          0x0A,
          0x1A,
          0x0A,
          0x00,
          0x00,
          0x00,
          0x0D,
        ]);
        final res1 = await dataSource.updateCourse(
          UpdateCourseInput(
            courseId: 'c1',
            courseName: 'Algorithms',
            idGenType: StudentIdGenerationType.auto,
            coverImage: CoverImageUploadInput(
              filePath: 'cover.png',
              fileName: 'cover.png',
              bytes: pngBytes,
            ),
            existingCoverImageUrl: '/uploads/old.png',
          ),
        );
        expect(res1.idGenType, equals(StudentIdGenerationType.auto));
        expect(capturedForm!.files.single.key, equals('coverImage'));
        expect(
          capturedForm!.fields.any((e) => e.key == 'CoverImageUrl'),
          isFalse,
        );
        expect(
          capturedForm!.fields.firstWhere((e) => e.key == 'IdGenType').value,
          equals('1'),
        );

        // 2. Keep existing cover
        await dataSource.updateCourse(
          const UpdateCourseInput(
            courseId: 'c1',
            courseName: 'Algorithms',
            existingCoverImageUrl:
                '/uploads/courses/Default Covers/Default Image1.png',
          ),
        );
        expect(capturedForm!.files, isEmpty);
        expect(
          capturedForm!.fields
              .firstWhere((e) => e.key == 'CoverImageUrl')
              .value,
          equals('/uploads/courses/Default Covers/Default Image1.png'),
        );

        // 3. New URL
        await dataSource.updateCourse(
          const UpdateCourseInput(
            courseId: 'c1',
            courseName: 'Algorithms',
            coverImageUrl: 'https://cdn.example.com/c.jpg',
            existingCoverImageUrl: '/uploads/old.png',
          ),
        );
        expect(
          capturedForm!.fields
              .firstWhere((e) => e.key == 'CoverImageUrl')
              .value,
          equals('https://cdn.example.com/c.jpg'),
        );

        // 4. Explicit remove cover
        await dataSource.updateCourse(
          const UpdateCourseInput(
            courseId: 'c1',
            courseName: 'Algorithms',
            removeCoverImage: true,
            existingCoverImageUrl: '/uploads/old.png',
          ),
        );
        expect(
          capturedForm!.fields
              .firstWhere((e) => e.key == 'CoverImageUrl')
              .value,
          equals(''),
        );
      },
    );

    test('leaveCourse and deleteCourse send expected requests and parse courseDeleted', () async {
      when(() => dio.post<dynamic>('/api/course/c1/leave')).thenAnswer(
        (_) async => Response<dynamic>(
          requestOptions: RequestOptions(path: '/api/course/c1/leave'),
          statusCode: 200,
          data: {'success': true, 'data': {}},
        ),
      );
      await dataSource.leaveCourse('c1');
      verify(() => dio.post<dynamic>('/api/course/c1/leave')).called(1);

      when(
        () => dio.delete<dynamic>(
          '/api/course/c1',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => Response<dynamic>(
          requestOptions: RequestOptions(path: '/api/course/c1'),
          statusCode: 200,
          data: {
            'success': true,
            'data': {'courseDeleted': false},
          },
        ),
      );

      final result = await dataSource.deleteCourse(
        'c1',
        const DeleteCourseOptions(
          deleteCourse: false,
          deleteAnnouncements: true,
        ),
      );
      expect(result.courseDeleted, isFalse);
    });

    test(
      'createCourse and updateCourse include AllowDownloads field in FormData',
      () async {
        FormData? capturedForm;
        when(
          () => dio.post<dynamic>(
            ApiConstants.courses,
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer((inv) async {
          capturedForm = inv.namedArguments[#data] as FormData;
          return Response<dynamic>(
            requestOptions: RequestOptions(path: ApiConstants.courses),
            statusCode: 201,
            data: {
              'success': true,
              'data': {
                'courseId': 'c10',
                'courseName': 'Compiler Design',
                'generatedCode': 'COMP2026',
              },
            },
          );
        });

        await dataSource.createCourse(
          const CreateCourseInput(
            courseName: 'Compiler Design',
            allowDownloads: true,
          ),
        );
        expect(
          capturedForm!.fields
              .firstWhere((e) => e.key == 'AllowDownloads')
              .value,
          equals('true'),
        );

        when(
          () => dio.put<dynamic>(
            '/api/course/c1',
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer((inv) async {
          capturedForm = inv.namedArguments[#data] as FormData;
          return Response<dynamic>(
            requestOptions: RequestOptions(path: '/api/course/c1'),
            statusCode: 200,
            data: validCourseResponseJson(),
          );
        });

        await dataSource.updateCourse(
          const UpdateCourseInput(
            courseId: 'c1',
            courseName: 'Algorithms',
            allowDownloads: true,
          ),
        );
        expect(
          capturedForm!.fields
              .firstWhere((e) => e.key == 'AllowDownloads')
              .value,
          equals('true'),
        );
      },
    );

    test('archiveCourse and unarchiveCourse map creator-only 403 and 422 business rules cleanly', () async {
      when(() => dio.post<dynamic>(ApiConstants.archiveCourse('c1')))
          .thenAnswer(
            (_) async => Response<dynamic>(
              requestOptions: RequestOptions(
                path: ApiConstants.archiveCourse('c1'),
              ),
              statusCode: 200,
              data: {'success': true, 'data': {}},
            ),
          );
      await dataSource.archiveCourse('c1');
      verify(() => dio.post<dynamic>(ApiConstants.archiveCourse('c1')))
          .called(1);

      when(() => dio.post<dynamic>(ApiConstants.unarchiveCourse('c1')))
          .thenThrow(
            DioException(
              requestOptions: RequestOptions(
                path: ApiConstants.unarchiveCourse('c1'),
              ),
              response: Response<dynamic>(
                requestOptions: RequestOptions(
                  path: ApiConstants.unarchiveCourse('c1'),
                ),
                statusCode: 403,
                data: {'message': 'Only the course creator can unarchive.'},
              ),
              type: DioExceptionType.badResponse,
            ),
          );
      await expectLater(
        dataSource.unarchiveCourse('c1'),
        throwsA(
          isA<ServerException>().having(
            (e) => e.errorCode,
            'errorCode',
            'CREATOR_ONLY',
          ),
        ),
      );

      when(() => dio.post<dynamic>(ApiConstants.archiveCourse('c1'))).thenThrow(
        DioException(
          requestOptions: RequestOptions(
            path: ApiConstants.archiveCourse('c1'),
          ),
          response: Response<dynamic>(
            requestOptions: RequestOptions(
              path: ApiConstants.archiveCourse('c1'),
            ),
            statusCode: 422,
            data: {
              'code': 'CourseAlreadyArchived',
              'message': 'Course is already archived.',
            },
          ),
          type: DioExceptionType.badResponse,
        ),
      );
      await expectLater(
        dataSource.archiveCourse('c1'),
        throwsA(
          isA<ServerException>().having(
            (e) => e.errorCode,
            'errorCode',
            'COURSE_ALREADY_ARCHIVED',
          ),
        ),
      );
    });
  });

  group('Wave 3A device context, single-device lock & 403 classification', () {
    test('joinCourse sends deviceId, deviceName, devicePlatform and maps 422 DeviceIdRequired', () async {
      final deviceContext = _MockDeviceContextService();
      when(() => deviceContext.deviceId).thenReturn('dev-join-1');
      when(() => deviceContext.deviceName).thenReturn('Google Pixel 9');
      when(() => deviceContext.clientPlatform).thenReturn('FlutterAndroid');
      final ds = CourseRemoteDataSourceImpl(
        apiClient: apiClient,
        deviceContextService: deviceContext,
      );

      Map<String, dynamic>? capturedBody;
      when(
        () => dio.post<dynamic>('/api/course/join', data: any(named: 'data')),
      ).thenAnswer((inv) async {
        capturedBody = inv.namedArguments[#data] as Map<String, dynamic>;
        return Response<dynamic>(
          requestOptions: RequestOptions(path: '/api/course/join'),
          statusCode: 200,
          data: {
            'success': true,
            'data': {
              'courseId': 'c1',
              'enrollmentStatus': 'Enrolled',
              'message': 'Joined',
            },
          },
        );
      });

      await ds.joinCourse(const JoinCourseInput(generatedCode: 'CODE1'));
      expect(capturedBody?['deviceId'], 'dev-join-1');
      expect(capturedBody?['deviceName'], 'Google Pixel 9');
      expect(capturedBody?['devicePlatform'], 'FlutterAndroid');

      final req = RequestOptions(path: '/api/course/join');
      when(
        () => dio.post<dynamic>('/api/course/join', data: any(named: 'data')),
      ).thenThrow(
        DioException(
          requestOptions: req,
          type: DioExceptionType.badResponse,
          response: Response<dynamic>(
            requestOptions: req,
            statusCode: 422,
            data: {
              'errorCode': 'DeviceIdRequired',
              'message': 'This course is restricted to a single device. Device ID is required.',
            },
          ),
        ),
      );

      await expectLater(
        () => ds.joinCourse(const JoinCourseInput(generatedCode: 'CODE1')),
        throwsA(
          isA<ServerException>().having(
            (e) => e.errorCode,
            'errorCode',
            CourseForbiddenClassifier.deviceIdRequiredCode,
          ),
        ),
      );
    });

    test('getCourseById treats DEVICE_LOCKED 403 as ServerException instead of CourseAccessRevokedException', () async {
      final req = RequestOptions(path: '/api/course/c_locked');
      when(() => dio.get<dynamic>('/api/course/c_locked')).thenThrow(
        DioException(
          requestOptions: req,
          type: DioExceptionType.badResponse,
          response: Response<dynamic>(
            requestOptions: req,
            statusCode: 403,
            data: {
              'message': 'This course is locked to the device registered when you joined.',
            },
          ),
        ),
      );

      await expectLater(
        () => dataSource.getCourseById('c_locked'),
        throwsA(
          isA<ServerException>().having(
            (e) => e.errorCode,
            'errorCode',
            CourseForbiddenClassifier.deviceLockedCode,
          ),
        ),
      );
    });

    test('createCourse and updateCourse serialize RestrictToSingleDevice in FormData', () async {
      FormData? createForm;
      when(
        () => dio.post<dynamic>(
          '/api/course',
          data: any(named: 'data'),
          options: any(named: 'options'),
          onSendProgress: any(named: 'onSendProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer((inv) async {
        createForm = inv.namedArguments[#data] as FormData;
        return Response<dynamic>(
          requestOptions: RequestOptions(path: '/api/course'),
          statusCode: 201,
          data: {
            'success': true,
            'data': {
              'courseId': 'c_new',
              'generatedCode': 'NEW01',
              'restrictToSingleDevice': true,
            },
          },
        );
      });

      await dataSource.createCourse(
        const CreateCourseInput(
          courseName: 'Security 101',
          restrictToSingleDevice: true,
        ),
      );
      expect(
        Map.fromEntries(createForm!.fields)['RestrictToSingleDevice'],
        'true',
      );

      FormData? updateForm;
      when(
        () => dio.put<dynamic>(
          '/api/course/c1',
          data: any(named: 'data'),
          options: any(named: 'options'),
          onSendProgress: any(named: 'onSendProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer((inv) async {
        updateForm = inv.namedArguments[#data] as FormData;
        return Response<dynamic>(
          requestOptions: RequestOptions(path: '/api/course/c1'),
          statusCode: 200,
          data: {
            'success': true,
            'data': {
              'courseId': 'c1',
              'courseName': 'Security 101',
              'generatedCode': 'NEW01',
              'numberOfStudentsEnrolled': 1,
              'allowWaitlist': false,
              'visibility': 'Private',
              'restrictToSingleDevice': true,
            },
          },
        );
      });

      final updated = await dataSource.updateCourse(
        const UpdateCourseInput(
          courseId: 'c1',
          courseName: 'Security 101',
          restrictToSingleDevice: true,
        ),
      );
      expect(updated.restrictToSingleDevice, isTrue);
      expect(
        Map.fromEntries(updateForm!.fields)['RestrictToSingleDevice'],
        'true',
      );
    });
  });
}
