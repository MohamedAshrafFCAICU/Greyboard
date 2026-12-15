import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/announcement_comment.dart';
import '../repositories/i_announcement_repository.dart';

class GetAnnouncementCommentsUseCase {
  final IAnnouncementRepository repository;

  const GetAnnouncementCommentsUseCase(this.repository);

  Future<Either<Failure, List<AnnouncementComment>>> call(
    String courseId,
    String announcementId, {
    bool forceRefresh = false,
  }) => repository.getComments(
    courseId,
    announcementId,
    forceRefresh: forceRefresh,
  );
}
