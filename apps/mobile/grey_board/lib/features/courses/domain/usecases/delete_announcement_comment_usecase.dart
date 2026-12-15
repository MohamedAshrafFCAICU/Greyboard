import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/i_announcement_repository.dart';

class DeleteAnnouncementCommentUseCase {
  final IAnnouncementRepository repository;

  const DeleteAnnouncementCommentUseCase(this.repository);

  Future<Either<Failure, int>> call(
    String courseId,
    String announcementId,
    String commentId, {
    int deletedCount = 1,
  }) => repository.deleteComment(
    courseId,
    announcementId,
    commentId,
    deletedCount: deletedCount,
  );
}
