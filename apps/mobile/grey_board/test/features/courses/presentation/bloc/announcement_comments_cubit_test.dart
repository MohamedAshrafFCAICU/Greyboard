import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/features/courses/domain/entities/announcement_comment.dart';
import 'package:grey_board/features/courses/domain/entities/announcement_inputs.dart';
import 'package:grey_board/features/courses/domain/repositories/i_announcement_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/add_announcement_comment_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_announcement_comment_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_announcement_comments_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/toggle_pin_announcement_comment_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_announcement_comment_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/announcement_comments_cubit.dart';
import 'package:grey_board/features/courses/presentation/bloc/announcement_comments_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockAnnouncementRepository extends Mock
    implements IAnnouncementRepository {}

void main() {
  late _MockAnnouncementRepository repository;

  final nestedReply = AnnouncementComment(
    id: 'cm3',
    announcementId: 'a1',
    userId: 'u2',
    createdByName: 'Student B',
    parentCommentId: 'cm2',
    content: 'Deep reply',
    isPinned: false,
    isEdited: false,
    createdOn: DateTime.utc(2026, 12, 10, 12, 10),
  );

  final childReply = AnnouncementComment(
    id: 'cm2',
    announcementId: 'a1',
    userId: 'u1',
    createdByName: 'Student A',
    parentCommentId: 'cm1',
    content: 'First reply',
    isPinned: false,
    isEdited: false,
    createdOn: DateTime.utc(2026, 12, 10, 12, 5),
    replies: [nestedReply],
  );

  final topComment = AnnouncementComment(
    id: 'cm1',
    announcementId: 'a1',
    userId: 'u1',
    createdByName: 'Student A',
    content: 'Top comment',
    isPinned: false,
    isEdited: false,
    createdOn: DateTime.utc(2026, 12, 10, 12),
    replies: [childReply],
  );

  setUpAll(() {
    registerFallbackValue(
      const CreateCommentInput(
        courseId: 'c1',
        announcementId: 'a1',
        content: 'hi',
      ),
    );
    registerFallbackValue(
      const UpdateCommentInput(
        courseId: 'c1',
        announcementId: 'a1',
        commentId: 'cm1',
        content: 'hi',
      ),
    );
  });

  setUp(() {
    repository = _MockAnnouncementRepository();
    when(() => repository.getCachedCommentsSync('c1', 'a1')).thenReturn(null);
  });

  AnnouncementCommentsCubit buildCubit({bool includeRepo = false}) =>
      AnnouncementCommentsCubit(
        courseId: 'c1',
        announcementId: 'a1',
        repository: includeRepo ? repository : null,
        getCommentsUseCase: GetAnnouncementCommentsUseCase(repository),
        addCommentUseCase: AddAnnouncementCommentUseCase(repository),
        updateCommentUseCase: UpdateAnnouncementCommentUseCase(repository),
        deleteCommentUseCase: DeleteAnnouncementCommentUseCase(repository),
        togglePinCommentUseCase: TogglePinAnnouncementCommentUseCase(
          repository,
        ),
        currentUserIdOverride: 'u1',
      );

  blocTest<AnnouncementCommentsCubit, AnnouncementCommentsState>(
    'deleteComment passes recursive totalNodeCount (3) to repository and removes subtree locally',
    build: () {
      when(() => repository.getComments('c1', 'a1'))
          .thenAnswer((_) async => Right([topComment]));
      when(
        () => repository.deleteComment(
          'c1',
          'a1',
          'cm1',
          deletedCount: any(named: 'deletedCount'),
        ),
      ).thenAnswer((_) async => const Right(3));
      return buildCubit();
    },
    act: (cubit) async {
      await cubit.loadComments();
      await cubit.deleteComment(topComment);
    },
    verify: (cubit) {
      verify(() => repository.deleteComment('c1', 'a1', 'cm1', deletedCount: 3))
          .called(1);
      expect(cubit.state.comments, isEmpty);
    },
  );

  blocTest<AnnouncementCommentsCubit, AnnouncementCommentsState>(
    'seeds 0ms from cached comments without skeleton flash and preserves cache on offline refresh failure',
    build: () {
      when(() => repository.getCachedCommentsSync('c1', 'a1')).thenReturn(
        CommentsCacheSnapshot(items: [topComment], isHydrated: true),
      );
      when(() => repository.getComments('c1', 'a1', forceRefresh: true))
          .thenAnswer((_) async => const Left(NetworkFailure('Offline')));
      return buildCubit(includeRepo: true);
    },
    act: (cubit) => cubit.loadComments(),
    verify: (cubit) {
      expect(cubit.state.status, AnnouncementCommentsStatus.loaded);
      expect(cubit.state.comments, equals([topComment]));
      expect(cubit.state.isRefreshing, isFalse);
      verify(() => repository.getComments('c1', 'a1', forceRefresh: true))
          .called(1);
    },
  );

  blocTest<AnnouncementCommentsCubit, AnnouncementCommentsState>(
    'replying to a nested comment auto-expands its root thread ID',
    build: () {
      when(() => repository.getComments('c1', 'a1'))
          .thenAnswer((_) async => Right([topComment]));
      when(() => repository.addComment(any())).thenAnswer(
        (_) async => Right(
          AnnouncementComment(
            id: 'cm4',
            announcementId: 'a1',
            userId: 'u1',
            createdByName: 'Student A',
            parentCommentId: 'cm2',
            content: 'New nested reply',
            isPinned: false,
            isEdited: false,
            createdOn: DateTime.utc(2026, 12, 10, 12, 15),
          ),
        ),
      );
      return buildCubit();
    },
    act: (cubit) async {
      await cubit.loadComments();
      expect(cubit.state.expandedThreadIds, isEmpty);
      cubit.startReply(childReply);
      await cubit.submitComment('New nested reply');
    },
    verify: (cubit) {
      expect(cubit.state.expandedThreadIds, contains('cm1'));
    },
  );

  blocTest<AnnouncementCommentsCubit, AnnouncementCommentsState>(
    'toggleThreadExpanded expands and collapses root thread IDs',
    build: () {
      when(() => repository.getComments('c1', 'a1'))
          .thenAnswer((_) async => Right([topComment]));
      return buildCubit();
    },
    act: (cubit) async {
      await cubit.loadComments();
      cubit.toggleThreadExpanded('cm1');
      expect(cubit.state.expandedThreadIds, contains('cm1'));
      cubit.toggleThreadExpanded('cm1');
    },
    verify: (cubit) {
      expect(cubit.state.expandedThreadIds, isNot(contains('cm1')));
    },
  );

  blocTest<AnnouncementCommentsCubit, AnnouncementCommentsState>(
    'togglePinComment updates pin state and sorts pinned comment to top without refetch',
    build: () {
      final second = topComment.copyWith(
        id: 'cm_other',
        replies: const [],
        createdOn: DateTime.utc(2026, 12, 10, 11),
      );
      when(() => repository.getComments('c1', 'a1'))
          .thenAnswer((_) async => Right([topComment, second]));
      when(() => repository.pinComment('c1', 'a1', 'cm_other'))
          .thenAnswer((_) async => const Right(unit));
      return buildCubit();
    },
    act: (cubit) async {
      await cubit.loadComments();
      await cubit.togglePinComment(cubit.state.comments.last);
    },
    verify: (cubit) {
      expect(cubit.state.comments.first.id, 'cm_other');
      expect(cubit.state.comments.first.isPinned, isTrue);
      verify(() => repository.getComments('c1', 'a1')).called(1);
    },
  );
}
