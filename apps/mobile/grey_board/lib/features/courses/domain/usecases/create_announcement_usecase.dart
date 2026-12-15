import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/announcement_inputs.dart';
import '../entities/course_announcement.dart';
import '../repositories/i_announcement_repository.dart';

class CreateAnnouncementUseCase {
  final IAnnouncementRepository repository;

  const CreateAnnouncementUseCase(this.repository);

  Future<Either<Failure, CourseAnnouncement>> call(
    CreateAnnouncementInput input,
  ) => repository.createAnnouncement(input);
}
