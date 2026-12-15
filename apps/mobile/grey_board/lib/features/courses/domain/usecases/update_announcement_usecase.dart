import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/announcement_inputs.dart';
import '../entities/course_announcement.dart';
import '../repositories/i_announcement_repository.dart';

class UpdateAnnouncementUseCase {
  final IAnnouncementRepository repository;

  const UpdateAnnouncementUseCase(this.repository);

  Future<Either<Failure, CourseAnnouncement>> call(
    UpdateAnnouncementInput input,
  ) => repository.updateAnnouncement(input);
}
