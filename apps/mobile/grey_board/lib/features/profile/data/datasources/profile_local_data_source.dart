import 'dart:convert';

import 'package:hive_ce/hive_ce.dart';

import '../../../../core/cache/sync_cache_provider.dart';
import '../../../../core/constants/storage_keys.dart';
import '../../../../core/services/storage_service.dart';
import '../../domain/entities/user_profile.dart';
import '../models/user_profile_model.dart';

abstract class IProfileLocalDataSource {
  SyncCacheSnapshot<UserProfile>? getCachedSync();

  UserProfileModel? getCachedProfile();

  Future<void> saveProfile(UserProfileModel model);
}

class ProfileLocalDataSourceImpl implements IProfileLocalDataSource {
  static const String hydrationDomain = 'profile';

  final StorageService storageService;

  const ProfileLocalDataSourceImpl({required this.storageService});

  Box<String>? get _box => storageService.getUserBox(StorageKeys.profileBox);

  @override
  SyncCacheSnapshot<UserProfile>? getCachedSync() {
    return readSyncCacheSnapshot<UserProfile>(
      isReady: () => isScopedBoxReadySync(storageService, () => _box),
      isHydrated: () => safeIsBoxHydrated(storageService, hydrationDomain),
      readItems: () {
        final cached = getCachedProfile();
        return cached == null
            ? const <UserProfile>[]
            : List<UserProfile>.unmodifiable([cached.toEntity()]);
      },
    );
  }

  @override
  UserProfileModel? getCachedProfile() {
    final box = _box;
    if (box == null || !box.isOpen) return null;
    final raw = box.get(StorageKeys.profileRecordKey);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return UserProfileModel.fromLocalJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveProfile(UserProfileModel model) async {
    final box = _box;
    if (box == null || !box.isOpen) return;
    await box.put(
      StorageKeys.profileRecordKey,
      jsonEncode(model.toLocalJson()),
    );
    await storageService.setBoxHydrated(hydrationDomain, true);
  }
}
