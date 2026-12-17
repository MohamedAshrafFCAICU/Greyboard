import 'dart:async';

import 'package:dartz/dartz.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/services/storage_service.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/i_notifications_repository.dart';
import '../datasources/notifications_local_data_source.dart';
import '../datasources/notifications_remote_data_source.dart';

/// Tier-2 SWR repository for user Notifications.
class NotificationsRepositoryImpl implements INotificationsRepository {
  final INotificationsLocalDataSource localDataSource;
  final INotificationsRemoteDataSource remoteDataSource;
  final StorageService storageService;

  final Set<String> _hydratedScopes = <String>{};
  int _lastFetchedTop = 0;
  final Map<String, Future<Either<Failure, List<AppNotification>>>>
  _inFlightNotifications =
      <String, Future<Either<Failure, List<AppNotification>>>>{};

  NotificationsRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.storageService,
  });

  String _scopeKey(String suffix) => '${storageService.activeUserId}::$suffix';

  @override
  NotificationsCacheSnapshot? getCachedSync() =>
      localDataSource.getCachedSync();

  @override
  void resetHydration() {
    _hydratedScopes.clear();
    _lastFetchedTop = 0;
    _inFlightNotifications.clear();
  }

  @override
  Future<Either<Failure, List<AppNotification>>> getTopNotifications({
    required int top,
    bool forceRefresh = false,
  }) {
    final boundedTop = top.clamp(1, 100);
    final userId = storageService.activeUserId;
    final scope = _scopeKey('notifications');

    if (!forceRefresh &&
        _hydratedScopes.contains(scope) &&
        boundedTop <= _lastFetchedTop) {
      return Future<Either<Failure, List<AppNotification>>>.value(
        Right(localDataSource.getCachedNotifications()),
      );
    }

    final flightKey = '$userId::$boundedTop::$forceRefresh';
    final existing = _inFlightNotifications[flightKey];
    if (existing != null) return existing;

    final future = _fetchNotifications(
      top: boundedTop,
      startUserId: userId,
      scope: scope,
    );
    _inFlightNotifications[flightKey] = future;
    future.whenComplete(() => _inFlightNotifications.remove(flightKey));
    return future;
  }

  Future<Either<Failure, List<AppNotification>>> _fetchNotifications({
    required int top,
    required String startUserId,
    required String scope,
  }) async {
    try {
      final remote = await remoteDataSource.getTopNotifications(top);
      if (storageService.activeUserId != startUserId) {
        return const Right(<AppNotification>[]);
      }
      final saved = await localDataSource.saveNotificationsSnapshot(
        remote,
        markHydrated: true,
      );
      _hydratedScopes.add(scope);
      if (top > _lastFetchedTop) {
        _lastFetchedTop = top;
      }
      return Right(saved);
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> markAsRead(String notificationId) async {
    final startUserId = storageService.activeUserId;
    try {
      await remoteDataSource.markAsRead(notificationId);
      if (storageService.activeUserId == startUserId) {
        await localDataSource.patchMarkRead(notificationId);
      }
      return const Right(null);
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> markAllAsRead() async {
    final startUserId = storageService.activeUserId;
    try {
      await remoteDataSource.markAllAsRead();
    } on ServerException catch (e) {
      if (e.statusCode != 404) {
        return Left(_mapServerException(e));
      }
      final unreadIds = localDataSource
          .getCachedNotifications()
          .where((n) => !n.isRead && n.id.trim().isNotEmpty)
          .map((n) => n.id)
          .toList(growable: false);
      try {
        await Future.wait(unreadIds.map(remoteDataSource.markAsRead));
      } on ServerException catch (fallbackError) {
        return Left(_mapServerException(fallbackError));
      } catch (fallbackError) {
        return Left(ServerFailure(fallbackError.toString()));
      }
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }

    if (storageService.activeUserId == startUserId) {
      await localDataSource.patchMarkAllRead();
    }
    return const Right(null);
  }

  Failure _mapServerException(ServerException e) {
    if (e.statusCode == 404) {
      return NotFoundFailure(e.message);
    }
    return ServerFailure(e.message, e.errorCode, e.statusCode);
  }
}
