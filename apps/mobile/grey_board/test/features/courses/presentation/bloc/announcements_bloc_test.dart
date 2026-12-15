import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/features/courses/domain/entities/announcement_attachment.dart';
import 'package:grey_board/features/courses/domain/entities/announcement_inputs.dart';
import 'package:grey_board/features/courses/domain/entities/course_announcement.dart';
import 'package:grey_board/features/courses/domain/repositories/i_announcement_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/create_announcement_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_announcement_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_announcement_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_announcements_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_announcement_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/announcements_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/announcements_event.dart';
import 'package:grey_board/features/courses/presentation/bloc/announcements_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockAnnouncementRepository extends Mock
    implements IAnnouncementRepository {}

void main() {
  late _MockAnnouncementRepository repository;
  late StreamController<AnnouncementsCacheUpdate> updatesController;
  late StreamController<String> removedController;

  final baseAnnouncement = CourseAnnouncement(
    id: 'a1',
    courseId: 'c1',
    createdByUserId: 'u1',
    createdByName: 'Dr. Ali',
    title: 'Midterm Syllabus',
    content: 'Chapters 1-5.',
    isPinned: false,
    allowComments: true,
    isEdited: false,
    commentCount: 2,
    attachmentCount: 1,
    createdOn: DateTime.utc(2026, 12, 10, 12),
    attachments: null,
  );

  final detailedAnnouncement = CourseAnnouncement(
    id: 'a1',
    courseId: 'c1',
    createdByUserId: 'u1',
    createdByName: 'Dr. Ali',
    title: 'Midterm Syllabus',
    content: 'Chapters 1-5.',
    isPinned: false,
    allowComments: true,
    isEdited: false,
    commentCount: 2,
    attachmentCount: 1,
    createdOn: DateTime.utc(2026, 12, 10, 12),
    attachments: [
      AnnouncementAttachment(
        id: 'att1',
        fileName: 'syllabus.pdf',
        fileExtension: '.pdf',
        fileSize: 2048,
        createdOn: DateTime.utc(2026, 12, 10, 12),
      ),
    ],
  );

  setUpAll(() {
    registerFallbackValue(
      const CreateAnnouncementInput(courseId: 'c1', title: 'T', content: 'C'),
    );
    registerFallbackValue(
      const UpdateAnnouncementInput(
        courseId: 'c1',
        announcementId: 'a1',
        title: 'T',
        content: 'C',
        isPinned: false,
        allowComments: true,
      ),
    );
  });

  setUp(() {
    repository = _MockAnnouncementRepository();
    updatesController = StreamController<AnnouncementsCacheUpdate>.broadcast();
    removedController = StreamController<String>.broadcast();
    when(() => repository.announcementsUpdates)
        .thenAnswer((_) => updatesController.stream);
    when(() => repository.courseRemovedEvents)
        .thenAnswer((_) => removedController.stream);
    when(() => repository.getCachedAnnouncementsSync('c1')).thenReturn(null);
  });

  tearDown(() async {
    await updatesController.close();
    await removedController.close();
  });

  AnnouncementsBloc buildBloc() => AnnouncementsBloc(
    courseId: 'c1',
    repository: repository,
    getAnnouncementsUseCase: GetAnnouncementsUseCase(repository),
    getAnnouncementDetailUseCase: GetAnnouncementDetailUseCase(repository),
    createAnnouncementUseCase: CreateAnnouncementUseCase(repository),
    updateAnnouncementUseCase: UpdateAnnouncementUseCase(repository),
    deleteAnnouncementUseCase: DeleteAnnouncementUseCase(repository),
  );

  test('seeds synchronously from cached snapshot when available', () {
    when(() => repository.getCachedAnnouncementsSync('c1')).thenReturn(
      AnnouncementsCacheSnapshot(items: [baseAnnouncement], isHydrated: true),
    );

    final bloc = buildBloc();
    expect(bloc.state.status, AnnouncementsStatus.loaded);
    expect(bloc.state.announcements, [baseAnnouncement]);
    bloc.close();
  });

  blocTest<AnnouncementsBloc, AnnouncementsState>(
    'AnnouncementPrepareEditRequested lazily fetches detail when collapsed card has attachmentCount > 0 and attachments == null',
    build: () {
      when(() => repository.getCachedAnnouncementsSync('c1')).thenReturn(
        AnnouncementsCacheSnapshot(items: [baseAnnouncement], isHydrated: true),
      );
      when(() => repository.getAnnouncementDetail('c1', 'a1'))
          .thenAnswer((_) async => Right(detailedAnnouncement));
      return buildBloc();
    },
    act: (bloc) => bloc.add(const AnnouncementPrepareEditRequested('a1')),
    verify: (bloc) {
      verify(() => repository.getAnnouncementDetail('c1', 'a1')).called(1);
      expect(bloc.state.readyToEditAnnouncement, detailedAnnouncement);
    },
  );

  blocTest<AnnouncementsBloc, AnnouncementsState>(
    'AnnouncementPinToggled dispatches updateAnnouncement without RemoveAttachmentIds',
    build: () {
      when(() => repository.updateAnnouncement(any()))
          .thenAnswer((_) async => Right(detailedAnnouncement));
      return buildBloc();
    },
    act: (bloc) => bloc.add(AnnouncementPinToggled(baseAnnouncement)),
    verify: (_) {
      final captured =
          verify(() => repository.updateAnnouncement(captureAny()))
                  .captured
                  .single
              as UpdateAnnouncementInput;
      expect(captured.isPinned, isTrue);
      expect(captured.removeAttachmentIds, isEmpty);
      expect(captured.newAttachments, isEmpty);
      expect(captured.title, baseAnnouncement.title);
    },
  );

  blocTest<AnnouncementsBloc, AnnouncementsState>(
    'CourseAccessRevokedFailure emits accessRevoked = true',
    build: () {
      when(() => repository.getAnnouncements('c1', forceRefresh: false))
          .thenAnswer(
            (_) async => const Left(CourseAccessRevokedFailure('Revoked')),
          );
      return buildBloc();
    },
    act: (bloc) => bloc.add(const AnnouncementsLoadRequested()),
    verify: (bloc) {
      expect(bloc.state.accessRevoked, isTrue);
    },
  );
}
