import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/announcement_comment.dart';
import '../entities/announcement_inputs.dart';
import '../repositories/i_announcement_repository.dart';

class AddAnnouncementCommentUseCase {
  final IAnnouncementRepository repository;

  const AddAnnouncementCommentUseCase(this.repository);

  Future<Either<Failure, AnnouncementComment>> call(CreateCommentInput input) =>
      repository.addComment(input);
}
