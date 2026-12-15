import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/network/api_client.dart';
import 'package:grey_board/features/courses/data/datasources/announcement_remote_data_source.dart';
import 'package:grey_board/features/courses/domain/entities/announcement_inputs.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockDio extends Mock implements Dio {}

void main() {
  late _MockApiClient apiClient;
  late _MockDio dio;
  late AnnouncementRemoteDataSourceImpl dataSource;

  setUpAll(() {
    registerFallbackValue(Options());
  });

  setUp(() {
    apiClient = _MockApiClient();
    dio = _MockDio();
    when(() => apiClient.dio).thenReturn(dio);
    dataSource = AnnouncementRemoteDataSourceImpl(apiClient: apiClient);
  });

  Map<String, dynamic> detailJson({bool isPinned = false}) => {
    'id': 'a1',
    'courseId': 'c1',
    'createdByUserId': 'u1',
    'createdByName': 'Dr. Omar',
    'title': 'Exam Update',
    'content': 'Room changed to Hall B.',
    'isPinned': isPinned,
    'allowComments': true,
    'isEdited': false,
    'commentCount': 0,
    'createdOn': '2026-12-10T10:00:00',
    'attachments': [
      {
        'id': 'att1',
        'fileName': 'schedule.pdf',
        'fileExtension': '.pdf',
        'fileSize': 1234,
        'createdOn': '2026-12-10T10:00:00',
      },
    ],
  };

  test(
    'createAnnouncement sends FormData with attachments field name',
    () async {
      late FormData captured;
      when(
        () => dio.post<dynamic>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
          onSendProgress: any(named: 'onSendProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer((inv) async {
        captured = inv.namedArguments[#data] as FormData;
        return Response<Map<String, dynamic>>(
          requestOptions: RequestOptions(path: '/api/course/c1/announcements'),
          statusCode: 201,
          data: {'success': true, 'data': detailJson()},
        );
      });

      final result = await dataSource.createAnnouncement(
        CreateAnnouncementInput(
          courseId: 'c1',
          title: 'Exam Update',
          content: 'Room changed to Hall B.',
          isPinned: true,
          allowComments: false,
          attachments: [
            AttachmentUploadInput(
              filePath: '',
              fileName: 'schedule.pdf',
              sizeBytes: 6,
              mimeType: 'application/pdf',
              bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D, 0x31]),
            ),
          ],
        ),
      );

      expect(result.id, 'a1');
      expect(result.attachments, hasLength(1));
      expect(captured.files.map((e) => e.key), equals(['attachments']));
      expect(
        captured.fields.any(
          (e) => e.key == 'Title' && e.value == 'Exam Update',
        ),
        isTrue,
      );
      expect(
        captured.fields.any((e) => e.key == 'IsPinned' && e.value == 'true'),
        isTrue,
      );
      expect(
        captured.fields.any(
          (e) => e.key == 'AllowComments' && e.value == 'false',
        ),
        isTrue,
      );
    },
  );

  test('updateAnnouncement sends repeated RemoveAttachmentIds and newAttachments fields', () async {
    late FormData captured;
    when(
      () => dio.put<dynamic>(
        any(),
        data: any(named: 'data'),
        options: any(named: 'options'),
        onSendProgress: any(named: 'onSendProgress'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenAnswer((inv) async {
      captured = inv.namedArguments[#data] as FormData;
      return Response<Map<String, dynamic>>(
        requestOptions: RequestOptions(path: '/api/course/c1/announcements/a1'),
        statusCode: 200,
        data: {'success': true, 'data': detailJson(isPinned: true)},
      );
    });

    await dataSource.updateAnnouncement(
      UpdateAnnouncementInput(
        courseId: 'c1',
        announcementId: 'a1',
        title: 'Exam Update',
        content: 'Updated content',
        isPinned: true,
        allowComments: true,
        removeAttachmentIds: const ['att-old-1', 'att-old-2'],
        newAttachments: [
          AttachmentUploadInput(
            filePath: '',
            fileName: 'rubric.pdf',
            sizeBytes: 6,
            mimeType: 'application/pdf',
            bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D, 0x31]),
          ),
        ],
      ),
    );

    final removeValues = captured.fields
        .where((e) => e.key == 'RemoveAttachmentIds')
        .map((e) => e.value)
        .toList();
    expect(removeValues, equals(['att-old-1', 'att-old-2']));
    expect(captured.files.map((e) => e.key), equals(['newAttachments']));
  });

  test('comment 403 own-comment edit does NOT throw CourseAccessRevokedException while course 403 read does', () async {
    final commentReq = RequestOptions(
      path: '/api/course/c1/announcements/a1/comments/cm1',
    );
    when(() => dio.put<dynamic>(any(), data: any(named: 'data'))).thenThrow(
      DioException(
        requestOptions: commentReq,
        type: DioExceptionType.badResponse,
        response: Response<Map<String, dynamic>>(
          requestOptions: commentReq,
          statusCode: 403,
          data: {'message': 'You can only edit your own comments.'},
        ),
      ),
    );

    await expectLater(
      () => dataSource.updateComment(
        const UpdateCommentInput(
          courseId: 'c1',
          announcementId: 'a1',
          commentId: 'cm1',
          content: 'edited',
        ),
      ),
      throwsA(
        isA<ServerException>().having(
          (e) => e is CourseAccessRevokedException,
          'isCourseRevoked',
          isFalse,
        ),
      ),
    );

    final listReq = RequestOptions(path: '/api/course/c1/announcements');
    when(() => dio.get<dynamic>(any())).thenThrow(
      DioException(
        requestOptions: listReq,
        type: DioExceptionType.badResponse,
        response: Response<Map<String, dynamic>>(
          requestOptions: listReq,
          statusCode: 403,
          data: {
            'message': 'You do not have permission to access this course.',
          },
        ),
      ),
    );

    await expectLater(
      () => dataSource.getAnnouncements('c1'),
      throwsA(isA<CourseAccessRevokedException>()),
    );
  });
}
