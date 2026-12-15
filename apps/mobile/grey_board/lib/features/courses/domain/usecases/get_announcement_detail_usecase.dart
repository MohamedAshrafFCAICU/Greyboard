import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_announcement.dart';
import '../repositories/i_announcement_repository.dart';

class GetAnnouncementDetailUseCase {
  final IAnnouncementRepository repository;

  const GetAnnouncementDetailUseCase(this.repository);

  Future<Either<Failure, CourseAnnouncement>> call(
    String courseId,
    String announcementId,
  ) => repository.getAnnouncementDetail(courseId, announcementId);
}
