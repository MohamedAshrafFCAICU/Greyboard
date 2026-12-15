import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_announcement.dart';
import '../repositories/i_announcement_repository.dart';

class GetAnnouncementsUseCase {
  final IAnnouncementRepository repository;

  const GetAnnouncementsUseCase(this.repository);

  Future<Either<Failure, List<CourseAnnouncement>>> call(
    String courseId, {
    bool forceRefresh = false,
  }) => repository.getAnnouncements(courseId, forceRefresh: forceRefresh);
}
