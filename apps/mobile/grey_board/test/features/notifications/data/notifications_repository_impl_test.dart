import 'dart:async';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/storage_keys.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:grey_board/features/notifications/data/datasources/notifications_local_data_source.dart';
import 'package:grey_board/features/notifications/data/datasources/notifications_remote_data_source.dart';
import 'package:grey_board/features/notifications/data/models/app_notification_model.dart';
import 'package:grey_board/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:grey_board/features/notifications/domain/entities/app_notification.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemoteDataSource extends Mock
    implements INotificationsRemoteDataSource {}

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  late Directory hiveDir;
  late StorageService storage;
  late NotificationsLocalDataSourceImpl localDataSource;
  late _MockRemoteDataSource remoteDataSource;
  late NotificationsRepositoryImpl repository;

  AppNotificationModel makeNotif(String id, {bool isRead = false}) =>
      AppNotificationModel(
        id: id,
        userId: 'user_a',
        courseId: 'c1',
        courseName: 'CS101',
        type: AppNotificationType.newAssignment,
        title: 'Title $id',
        message: 'Body $id',
        isRead: isRead,
        createdOn: DateTime.utc(2026, 12, 16, 12),
      );

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('gb_notifications_repo_');
    Hive.init(hiveDir.path);
    storage = StorageService(secureStorage: _MockSecureStorage());
    await storage.initEncryption(
      _MockSecureStorage(),
      bypassEncryptionForTest: true,
    );
    await storage.initGlobal();
    storage.registerUserBox(StorageKeys.notificationsBox);
    await storage.openUserBoxes('user_a');

    localDataSource = NotificationsLocalDataSourceImpl(storageService: storage);
    remoteDataSource = _MockRemoteDataSource();
    repository = NotificationsRepositoryImpl(
      localDataSource: localDataSource,
      remoteDataSource: remoteDataSource,
      storageService: storage,
    );
  });

  tearDown(() async {
    await storage.closeUserBoxes();
    await Hive.close();
    if (await hiveDir.exists()) {
      await hiveDir.delete(recursive: true);
    }
  });

  test('deduplicates concurrent loads, seeds 0ms sync cache, and patches markAsRead & markAllAsRead', () async {
    final completer = Completer<List<AppNotificationModel>>();
    when(() => remoteDataSource.getTopNotifications(15))
        .thenAnswer((_) => completer.future);
    when(() => remoteDataSource.markAsRead('n1')).thenAnswer((_) async {});
    when(() => remoteDataSource.markAllAsRead()).thenAnswer((_) async {});

    final f1 = repository.getTopNotifications(top: 15);
    final f2 = repository.getTopNotifications(top: 15);
    verify(() => remoteDataSource.getTopNotifications(15)).called(1);

    completer.complete([makeNotif('n1'), makeNotif('n2')]);
    final r1 = await f1;
    final r2 = await f2;
    expect(r1.isRight(), isTrue);
    expect(r2.isRight(), isTrue);

    final cached = repository.getCachedSync();
    expect(cached, isNotNull);
    expect(cached!.notifications.length, 2);

    // Rule 10 returns cached without another remote call.
    final rule10 = await repository.getTopNotifications(top: 15);
    expect(rule10.getOrElse(() => const []).length, 2);
    verifyNoMoreInteractions(remoteDataSource);

    await repository.markAsRead('n1');
    expect(
      localDataSource
          .getCachedNotifications()
          .firstWhere((n) => n.id == 'n1')
          .isRead,
      isTrue,
    );
    expect(
      localDataSource
          .getCachedNotifications()
          .firstWhere((n) => n.id == 'n2')
          .isRead,
      isFalse,
    );

    await repository.markAllAsRead();
    expect(
      localDataSource.getCachedNotifications().every((n) => n.isRead),
      isTrue,
    );

    await storage.deleteUserBoxes('user_a');
    await storage.openUserBoxes('user_a');
    expect(localDataSource.getCachedNotifications(), isEmpty);
  });

  test('markAllAsRead falls back to individual markAsRead on cached unread IDs when /read-all returns 404', () async {
    await localDataSource.saveNotificationsSnapshot([
      makeNotif('u1', isRead: false),
      makeNotif('u2', isRead: true),
      makeNotif('u3', isRead: false),
    ], markHydrated: true);

    when(() => remoteDataSource.markAllAsRead())
        .thenThrow(const ServerException('Not Found', statusCode: 404));
    when(() => remoteDataSource.markAsRead(any())).thenAnswer((_) async {});

    final result = await repository.markAllAsRead();
    expect(result.isRight(), isTrue);

    verify(() => remoteDataSource.markAllAsRead()).called(1);
    verify(() => remoteDataSource.markAsRead('u1')).called(1);
    verify(() => remoteDataSource.markAsRead('u3')).called(1);
    verifyNever(() => remoteDataSource.markAsRead('u2'));
    expect(
      localDataSource.getCachedNotifications().every((n) => n.isRead),
      isTrue,
    );
  });
}
