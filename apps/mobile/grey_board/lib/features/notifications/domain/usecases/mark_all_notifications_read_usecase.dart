import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/i_notifications_repository.dart';

class MarkAllNotificationsReadUseCase {
  final INotificationsRepository repository;

  const MarkAllNotificationsReadUseCase(this.repository);

  Future<Either<Failure, void>> call() => repository.markAllAsRead();
}
