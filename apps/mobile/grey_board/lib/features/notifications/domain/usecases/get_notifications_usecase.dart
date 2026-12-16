import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/app_notification.dart';
import '../repositories/i_notifications_repository.dart';

class GetNotificationsUseCase {
  final INotificationsRepository repository;

  const GetNotificationsUseCase(this.repository);

  Future<Either<Failure, List<AppNotification>>> call({
    required int top,
    bool forceRefresh = false,
  }) => repository.getTopNotifications(top: top, forceRefresh: forceRefresh);
}
