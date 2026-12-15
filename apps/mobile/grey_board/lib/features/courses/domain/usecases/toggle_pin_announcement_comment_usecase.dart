import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/i_announcement_repository.dart';

class TogglePinAnnouncementCommentUseCase {
  final IAnnouncementRepository repository;

  const TogglePinAnnouncementCommentUseCase(this.repository);

  Future<Either<Failure, Unit>> call({
    required String courseId,
    required String announcementId,
    required String commentId,
    required bool pin,
  }) => pin
      ? repository.pinComment(courseId, announcementId, commentId)
      : repository.unpinComment(courseId, announcementId, commentId);
}
