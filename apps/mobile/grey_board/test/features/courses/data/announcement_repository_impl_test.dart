import 'dart:async';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/storage_keys.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/services/course_cache_security_purger.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:grey_board/features/courses/data/datasources/announcement_local_data_source.dart';
import 'package:grey_board/features/courses/data/datasources/announcement_remote_data_source.dart';
import 'package:grey_board/features/courses/data/models/announcement_attachment_model.dart';
import 'package:grey_board/features/courses/data/models/announcement_comment_model.dart';
import 'package:grey_board/features/courses/data/models/announcement_model.dart';
import 'package:grey_board/features/courses/data/repositories/announcement_repository_impl.dart';
import 'package:grey_board/features/courses/domain/entities/announcement_inputs.dart';
import 'package:grey_board/features/courses/domain/repositories/i_announcement_repository.dart';
import 'package:hive_ce/hive.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements IAnnouncementRemoteDataSource {}

class _FakeSecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> _store = {};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _store[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _store.remove(key);
    } else {
      _store[key] = value;
    }
  }
}

void main() {
  late Directory hiveDir;
  late Directory tempDir;
  late Directory supportDir;
  late StorageService storage;
  late CourseCacheSecurityPurger purger;
  late AnnouncementLocalDataSourceImpl localDataSource;
  late _MockRemote remoteDataSource;
  late AnnouncementRepositoryImpl repository;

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
    registerFallbackValue(
      const CreateCommentInput(
        courseId: 'c1',
        announcementId: 'a1',
        content: 'C',
      ),
    );
    registerFallbackValue(
      const UpdateCommentInput(
        courseId: 'c1',
        announcementId: 'a1',
        commentId: 'cm1',
        content: 'C',
      ),
    );
  });

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('gb_ann_repo_hive_');
    tempDir = await Directory.systemTemp.createTemp('gb_ann_repo_tmp_');
    supportDir = await Directory.systemTemp.createTemp('gb_ann_repo_sup_');
    Hive.init(hiveDir.path);

    storage = StorageService()..resetForTest();
    storage.registerUserBox(StorageKeys.coursesBox);
    storage.registerUserBox(StorageKeys.archivedCoursesBox);
    storage.registerUserBox(StorageKeys.courseDetailsBox);
    storage.registerUserBox(StorageKeys.announcementsBox);
    storage.registerUserBox(StorageKeys.announcementCommentsBox);
    await storage.initEncryption(
      _FakeSecureStorage(),
      bypassEncryptionForTest: true,
    );
    await storage.initGlobal(skipInitFlutter: true);
    await storage.openUserBoxes('user_1');

    purger = CourseCacheSecurityPurger(
      storageService: storage,
      tempDirectoryProvider: () async => tempDir,
      supportDirectoryProvider: () async => supportDir,
    );
    localDataSource = AnnouncementLocalDataSourceImpl(
      storageService: storage,
      securityPurger: purger,
    );
    remoteDataSource = _MockRemote();
    repository = AnnouncementRepositoryImpl(
      localDataSource: localDataSource,
      remoteDataSource: remoteDataSource,
      storageService: storage,
      securityPurger: purger,
    );
  });

  tearDown(() async {
    await repository.dispose();
    await Hive.close();
    storage.resetForTest();
    if (await hiveDir.exists()) await hiveDir.delete(recursive: true);
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
    if (await supportDir.exists()) await supportDir.delete(recursive: true);
  });

  AnnouncementModel makeModel({
    String id = 'a1',
    bool isPinned = false,
    int commentCount = 2,
    List<AnnouncementAttachmentModel>? attachments,
  }) {
    return AnnouncementModel(
      id: id,
      courseId: 'c1',
      createdByUserId: 'u1',
      createdByName: 'Dr. Sara',
      title: 'Title $id',
      content: 'Body $id',
      isPinned: isPinned,
      allowComments: true,
      isEdited: false,
      commentCount: commentCount,
      attachmentCount: attachments?.length ?? 0,
      createdOn: DateTime.utc(2026, 12, 10, 12),
      attachments: attachments,
    );
  }

  test('Rule 10 hydration deduplicates concurrent GETs and seeds 0ms sync snapshot', () async {
    final completer = Completer<List<AnnouncementModel>>();
    when(() => remoteDataSource.getAnnouncements('c1', isArabic: false))
        .thenAnswer((_) => completer.future);

    final f1 = repository.getAnnouncements('c1');
    final f2 = repository.getAnnouncements('c1');
    completer.complete([makeModel()]);

    final results = await Future.wait([f1, f2]);
    expect(results[0].isRight(), isTrue);
    expect(results[1].isRight(), isTrue);
    verify(() => remoteDataSource.getAnnouncements('c1', isArabic: false))
        .called(1);

    final sync = repository.getCachedAnnouncementsSync('c1');
    expect(sync, isNotNull);
    expect(sync!.items, hasLength(1));

    // Subsequent call without forceRefresh returns cached without HTTP.
    final cachedRes = await repository.getAnnouncements('c1');
    expect(cachedRes.isRight(), isTrue);
    verifyNoMoreInteractions(remoteDataSource);
  });

  test('create, update, deleteAnnouncement & deleteComment patch announcements_box with 0 extra GETs', () async {
    when(() => remoteDataSource.getAnnouncements('c1', isArabic: false))
        .thenAnswer((_) async => [makeModel(id: 'a1', commentCount: 5)]);
    await repository.getAnnouncements('c1');

    final created = makeModel(id: 'a2', isPinned: true, commentCount: 0);
    when(() => remoteDataSource.createAnnouncement(any(), isArabic: false))
        .thenAnswer((_) async => created);

    final createRes = await repository.createAnnouncement(
      const CreateAnnouncementInput(
        courseId: 'c1',
        title: 'Title a2',
        content: 'Body a2',
      ),
    );
    expect(createRes.isRight(), isTrue);
    expect(
      repository.getCachedAnnouncementsSync('c1')!.items.map((e) => e.id),
      equals(['a2', 'a1']),
    );

    when(() => remoteDataSource.deleteComment('c1', 'a1', 'cm1'))
        .thenAnswer((_) async {});
    await repository.deleteComment('c1', 'a1', 'cm1', deletedCount: 3);
    final afterDeleteComment = repository
        .getCachedAnnouncementsSync('c1')!
        .items
        .firstWhere((e) => e.id == 'a1');
    expect(afterDeleteComment.commentCount, 2);

    when(() => remoteDataSource.deleteAnnouncement('c1', 'a2'))
        .thenAnswer((_) async {});
    await repository.deleteAnnouncement('c1', 'a2');
    expect(
      repository.getCachedAnnouncementsSync('c1')!.items.map((e) => e.id),
      equals(['a1']),
    );

    // Still only the initial 1 GET call!
    verify(() => remoteDataSource.getAnnouncements('c1', isArabic: false))
        .called(1);
  });

  test(
    'selective purgeCourseAnnouncements clears cache and broadcasts empty list',
    () async {
      when(() => remoteDataSource.getAnnouncements('c1', isArabic: false))
          .thenAnswer((_) async => [makeModel(id: 'a1')]);
      await repository.getAnnouncements('c1');

      final updates = <AnnouncementsCacheUpdate>[];
      final sub = repository.announcementsUpdates.listen(updates.add);

      await purger.purgeCourseAnnouncements('c1');
      await Future<void>.delayed(Duration.zero);

      expect(updates.last.items, isEmpty);
      expect(
        storage.getUserBox(StorageKeys.announcementsBox)!.containsKey('c1'),
        isFalse,
      );
      await sub.cancel();
    },
  );

  test('CourseAccessRevokedException on getAnnouncements purges course and returns CourseAccessRevokedFailure', () async {
    when(() => remoteDataSource.getAnnouncements('c1', isArabic: false))
        .thenThrow(const CourseAccessRevokedException('Removed', 403));

    final removed = <String>[];
    final sub = repository.courseRemovedEvents.listen(removed.add);

    final res = await repository.getAnnouncements('c1');
    await Future<void>.delayed(Duration.zero);

    expect(res.fold((l) => l, (_) => null), isA<CourseAccessRevokedFailure>());
    expect(removed, equals(['c1']));
    await sub.cancel();
  });

  test('offline comments cache: 0ms sync seed, Rule 10 coalescing, in-place mutation patching & delete purge', () async {
    final serverComment = AnnouncementCommentModel(
      id: 'cm1',
      announcementId: 'a1',
      userId: 'u1',
      createdByName: 'Sara',
      content: 'Initial question',
      isPinned: false,
      isEdited: false,
      createdOn: DateTime.utc(2026, 12, 10, 12),
    );
    final completer = Completer<List<AnnouncementCommentModel>>();
    when(() => remoteDataSource.getComments('c1', 'a1'))
        .thenAnswer((_) => completer.future);

    final c1 = repository.getComments('c1', 'a1');
    final c2 = repository.getComments('c1', 'a1');
    completer.complete([serverComment]);
    await Future.wait([c1, c2]);
    verify(() => remoteDataSource.getComments('c1', 'a1')).called(1);

    final syncSnap = repository.getCachedCommentsSync('c1', 'a1');
    expect(syncSnap, isNotNull);
    expect(syncSnap!.items.single.content, 'Initial question');

    // Non-forceRefresh hits cache without HTTP
    await repository.getComments('c1', 'a1');
    verifyNoMoreInteractions(remoteDataSource);

    // Add reply patches cache in place
    final replyModel = AnnouncementCommentModel(
      id: 'cm2',
      announcementId: 'a1',
      userId: 'u2',
      createdByName: 'Omar',
      parentCommentId: 'cm1',
      content: 'Answer',
      isPinned: false,
      isEdited: false,
      createdOn: DateTime.utc(2026, 12, 10, 12, 5),
    );
    when(() => remoteDataSource.addComment(any()))
        .thenAnswer((_) async => replyModel);
    await repository.addComment(
      const CreateCommentInput(
        courseId: 'c1',
        announcementId: 'a1',
        content: 'Answer',
        parentCommentId: 'cm1',
      ),
    );
    expect(
      repository
          .getCachedCommentsSync('c1', 'a1')!
          .items
          .single
          .replies
          .single
          .id,
      'cm2',
    );

    // Edit patches cache in place
    when(() => remoteDataSource.updateComment(any())).thenAnswer(
      (_) async => AnnouncementCommentModel(
        id: 'cm2',
        announcementId: 'a1',
        userId: 'u2',
        createdByName: 'Omar',
        parentCommentId: 'cm1',
        content: 'Edited answer',
        isPinned: false,
        isEdited: true,
        createdOn: DateTime.utc(2026, 12, 10, 12, 5),
      ),
    );
    await repository.updateComment(
      const UpdateCommentInput(
        courseId: 'c1',
        announcementId: 'a1',
        commentId: 'cm2',
        content: 'Edited answer',
      ),
    );
    expect(
      repository
          .getCachedCommentsSync('c1', 'a1')!
          .items
          .single
          .replies
          .single
          .content,
      'Edited answer',
    );

    // Pin patches cache in place
    when(() => remoteDataSource.pinComment('c1', 'a1', 'cm1'))
        .thenAnswer((_) async {});
    await repository.pinComment('c1', 'a1', 'cm1');
    expect(
      repository.getCachedCommentsSync('c1', 'a1')!.items.single.isPinned,
      isTrue,
    );

    // Delete announcement purges comments key
    when(() => remoteDataSource.deleteAnnouncement('c1', 'a1'))
        .thenAnswer((_) async {});
    await repository.deleteAnnouncement('c1', 'a1');
    expect(repository.getCachedCommentsSync('c1', 'a1'), isNull);
  });
}
