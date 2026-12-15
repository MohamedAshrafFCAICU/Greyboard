import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/i_announcement_repository.dart';

class DeleteAnnouncementUseCase {
  final IAnnouncementRepository repository;

  const DeleteAnnouncementUseCase(this.repository);

  Future<Either<Failure, Unit>> call(String courseId, String announcementId) =>
      repository.deleteAnnouncement(courseId, announcementId);
}
