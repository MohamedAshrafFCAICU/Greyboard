import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/network/api_client.dart';
import 'package:grey_board/core/network/course_forbidden_classifier.dart';
import 'package:grey_board/core/network/optional/multipart_upload_helper.dart';
import 'package:grey_board/core/utils/media_file_validator.dart';
import 'package:grey_board/features/courses/data/datasources/course_content_remote_data_source.dart';
import 'package:grey_board/features/courses/domain/entities/course_content_inputs.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockDio extends Mock implements Dio {}

void main() {
  late _MockApiClient apiClient;
  late _MockDio dio;
  late CourseContentRemoteDataSourceImpl dataSource;

  setUpAll(() {
    registerFallbackValue(Options());
  });

  setUp(() {
    apiClient = _MockApiClient();
    dio = _MockDio();
    when(() => apiClient.dio).thenReturn(dio);
    dataSource = CourseContentRemoteDataSourceImpl(apiClient: apiClient);
  });

  Map<String, dynamic> moduleJson({
    String id = 'm1',
    int orderIndex = 1,
    List<Map<String, dynamic>> materials = const [],
  }) => {
    'moduleId': id,
    'courseId': 'c1',
    'name': 'Week 1',
    'description': 'Intro slides',
    'orderIndex': orderIndex,
    'createdOn': '2026-12-10T10:00:00',
    if (materials.isNotEmpty) 'materials': materials,
  };

  Map<String, dynamic> materialJson({String id = 'mat1', int order = 1}) => {
    'id': id,
    'moduleId': 'm1',
    'fileName': 'lecture1.pdf',
    'filePath': '/uploads/courses/c1/modules/m1/materials/lecture1.pdf',
    'fileExtension': '.pdf',
    'fileSize': 2048,
    'orderIndex': order,
    'createdOn': '2026-12-10T10:00:00',
  };

  test('getModulesWithContent parses /with-content sorted materials', () async {
    when(() => dio.get<dynamic>('/api/course/c1/modules/with-content'))
        .thenAnswer(
          (_) async => Response<Map<String, dynamic>>(
            requestOptions: RequestOptions(
              path: '/api/course/c1/modules/with-content',
            ),
            statusCode: 200,
            data: {
              'success': true,
              'data': [
                moduleJson(
                  materials: [
                    materialJson(id: 'mat2', order: 2),
                    materialJson(id: 'mat1', order: 1),
                  ],
                ),
              ],
            },
          ),
        );

    final result = await dataSource.getModulesWithContent('c1');
    expect(result, hasLength(1));
    expect(result.first.materials.map((m) => m.id), equals(['mat1', 'mat2']));
    expect(result.first.createdOn.isUtc, isTrue);
  });

  test('uploadMaterial sends FormData with single file field name', () async {
    late FormData captured;
    when(
      () => dio.post<dynamic>(
        '/api/course/c1/modules/m1/content',
        data: any(named: 'data'),
        options: any(named: 'options'),
        onSendProgress: any(named: 'onSendProgress'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenAnswer((inv) async {
      captured = inv.namedArguments[#data] as FormData;
      return Response<Map<String, dynamic>>(
        requestOptions: RequestOptions(
          path: '/api/course/c1/modules/m1/content',
        ),
        statusCode: 201,
        data: {'success': true, 'data': materialJson()},
      );
    });

    final result = await dataSource.uploadMaterial(
      UploadMaterialInput(
        courseId: 'c1',
        moduleId: 'm1',
        file: AttachmentUploadInput(
          filePath: '',
          fileName: 'lecture1.pdf',
          sizeBytes: 6,
          mimeType: 'application/pdf',
          bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D, 0x31]),
        ),
      ),
    );

    expect(result.id, 'mat1');
    expect(captured.files.map((e) => e.key), equals(['file']));
  });

  test(
    'uploadMaterial maps HTTP 413 to MediaValidationFailure.fileTooLarge',
    () async {
      when(
        () => dio.post<dynamic>(
          '/api/course/c1/modules/m1/content',
          data: any(named: 'data'),
          options: any(named: 'options'),
          onSendProgress: any(named: 'onSendProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(
            path: '/api/course/c1/modules/m1/content',
          ),
          response: Response(
            requestOptions: RequestOptions(
              path: '/api/course/c1/modules/m1/content',
            ),
            statusCode: 413,
          ),
          type: DioExceptionType.badResponse,
        ),
      );

      await expectLater(
        () => dataSource.uploadMaterial(
          UploadMaterialInput(
            courseId: 'c1',
            moduleId: 'm1',
            file: AttachmentUploadInput(
              filePath: '',
              fileName: 'lecture1.pdf',
              sizeBytes: 6,
              mimeType: 'application/pdf',
              bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D, 0x31]),
            ),
          ),
        ),
        throwsA(
          isA<MediaValidationFailure>().having(
            (f) => f.code,
            'code',
            MediaValidationErrorCode.fileTooLarge,
          ),
        ),
      );
    },
  );

  test(
    'reorderModules & reorderMaterials send expected PUT payloads',
    () async {
      when(
        () => dio.put<dynamic>(
          '/api/course/c1/modules/reorder',
          data: {
            'moduleIds': ['m2', 'm1'],
          },
        ),
      ).thenAnswer(
        (_) async => Response<Map<String, dynamic>>(
          requestOptions: RequestOptions(
            path: '/api/course/c1/modules/reorder',
          ),
          statusCode: 200,
          data: {
            'success': true,
            'data': [
              moduleJson(id: 'm2', orderIndex: 1),
              moduleJson(id: 'm1', orderIndex: 2),
            ],
          },
        ),
      );

      final mods = await dataSource.reorderModules(
        const ReorderModulesInput(courseId: 'c1', moduleIds: ['m2', 'm1']),
      );
      expect(mods.map((m) => m.moduleId), equals(['m2', 'm1']));

      when(
        () => dio.put<dynamic>(
          '/api/course/c1/modules/m1/content/reorder',
          data: {
            'materialIds': ['mat2', 'mat1'],
          },
        ),
      ).thenAnswer(
        (_) async => Response<Map<String, dynamic>>(
          requestOptions: RequestOptions(
            path: '/api/course/c1/modules/m1/content/reorder',
          ),
          statusCode: 200,
          data: {
            'success': true,
            'data': [
              materialJson(id: 'mat2', order: 1),
              materialJson(id: 'mat1', order: 2),
            ],
          },
        ),
      );

      final mats = await dataSource.reorderMaterials(
        const ReorderMaterialsInput(
          courseId: 'c1',
          moduleId: 'm1',
          materialIds: ['mat2', 'mat1'],
        ),
      );
      expect(mats.map((m) => m.id), equals(['mat2', 'mat1']));
    },
  );

  test(
    '403/404 on course-level read throws CourseAccessRevokedException',
    () async {
      when(
        () => dio.get<dynamic>('/api/course/c1/modules/with-content'),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(
            path: '/api/course/c1/modules/with-content',
          ),
          response: Response(
            requestOptions: RequestOptions(
              path: '/api/course/c1/modules/with-content',
            ),
            statusCode: 403,
            data: {
              'message': 'You do not have permission to access this course.',
            },
          ),
          type: DioExceptionType.badResponse,
        ),
      );

      await expectLater(
        () => dataSource.getModulesWithContent('c1'),
        throwsA(isA<CourseAccessRevokedException>()),
      );
    },
  );

  test(
    'dual List & Map validation errors normalize to camelCase keys',
    () async {
      when(
        () => dio.post<dynamic>(
          '/api/course/c1/modules',
          data: any(named: 'data'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/api/course/c1/modules'),
          response: Response(
            requestOptions: RequestOptions(path: '/api/course/c1/modules'),
            statusCode: 400,
            data: {
              'message': 'Validation failed',
              'errors': {
                'Name': ['Module name is required.'],
                'Description': ['Too long'],
              },
            },
          ),
          type: DioExceptionType.badResponse,
        ),
      );

      await expectLater(
        () => dataSource.createModule(
          const CreateModuleInput(courseId: 'c1', name: ''),
        ),
        throwsA(
          isA<ServerException>().having(
            (e) => e.validationErrors,
            'validationErrors',
            equals({
              'name': ['Module name is required.'],
              'description': ['Too long'],
            }),
          ),
        ),
      );
    },
  );

  test('uploadMaterial sends isDownloadable/isScreenProtected and updateMaterialRestrictions sends PATCH', () async {
    late FormData captured;
    when(
      () => dio.post<dynamic>(
        '/api/course/c1/modules/m1/content',
        data: any(named: 'data'),
        options: any(named: 'options'),
        onSendProgress: any(named: 'onSendProgress'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenAnswer((inv) async {
      captured = inv.namedArguments[#data] as FormData;
      return Response<Map<String, dynamic>>(
        requestOptions: RequestOptions(
          path: '/api/course/c1/modules/m1/content',
        ),
        statusCode: 201,
        data: {
          'success': true,
          'data': {
            ...materialJson(),
            'isDownloadable': true,
            'isScreenProtected': true,
          },
        },
      );
    });

    final uploaded = await dataSource.uploadMaterial(
      UploadMaterialInput(
        courseId: 'c1',
        moduleId: 'm1',
        isDownloadable: true,
        isScreenProtected: true,
        file: AttachmentUploadInput(
          filePath: '',
          fileName: 'lecture1.pdf',
          sizeBytes: 6,
          mimeType: 'application/pdf',
          bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D, 0x31]),
        ),
      ),
    );
    expect(uploaded.isDownloadable, isTrue);
    expect(uploaded.isScreenProtected, isTrue);
    expect(
      Map.fromEntries(captured.fields),
      containsPair('isDownloadable', 'true'),
    );
    expect(
      Map.fromEntries(captured.fields),
      containsPair('isScreenProtected', 'true'),
    );

    when(
      () => dio.patch<dynamic>(
        '/api/course/c1/modules/m1/content/mat1/restrictions',
        data: {'isDownloadable': false, 'isScreenProtected': true},
      ),
    ).thenAnswer(
      (_) async => Response<Map<String, dynamic>>(
        requestOptions: RequestOptions(
          path: '/api/course/c1/modules/m1/content/mat1/restrictions',
        ),
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            ...materialJson(),
            'isDownloadable': false,
            'isScreenProtected': true,
          },
        },
      ),
    );

    final patched = await dataSource.updateMaterialRestrictions(
      const UpdateMaterialRestrictionsInput(
        courseId: 'c1',
        moduleId: 'm1',
        materialId: 'mat1',
        isDownloadable: false,
        isScreenProtected: true,
      ),
    );
    expect(patched.isDownloadable, isFalse);
    expect(patched.isScreenProtected, isTrue);
  });

  test('non-revocation 403 DEVICE_LOCKED on getModulesWithContent throws ServerException instead of CourseAccessRevokedException', () async {
    when(() => dio.get<dynamic>('/api/course/c1/modules/with-content'))
        .thenThrow(
          DioException(
            requestOptions: RequestOptions(
              path: '/api/course/c1/modules/with-content',
            ),
            response: Response(
              requestOptions: RequestOptions(
                path: '/api/course/c1/modules/with-content',
              ),
              statusCode: 403,
              data: {
                'message': 'This course is locked to the device registered when you joined.',
              },
            ),
            type: DioExceptionType.badResponse,
          ),
        );

    await expectLater(
      () => dataSource.getModulesWithContent('c1'),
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
