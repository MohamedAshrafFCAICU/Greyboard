import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/i_notifications_repository.dart';

class MarkNotificationReadUseCase {
  final INotificationsRepository repository;

  const MarkNotificationReadUseCase(this.repository);

  Future<Either<Failure, void>> call(String notificationId) =>
      repository.markAsRead(notificationId);
}
