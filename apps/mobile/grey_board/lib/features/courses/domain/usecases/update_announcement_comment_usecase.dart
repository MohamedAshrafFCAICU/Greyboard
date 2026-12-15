import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/announcement_comment.dart';
import '../entities/announcement_inputs.dart';
import '../repositories/i_announcement_repository.dart';

class UpdateAnnouncementCommentUseCase {
  final IAnnouncementRepository repository;

  const UpdateAnnouncementCommentUseCase(this.repository);

  Future<Either<Failure, AnnouncementComment>> call(UpdateCommentInput input) =>
      repository.updateComment(input);
}
