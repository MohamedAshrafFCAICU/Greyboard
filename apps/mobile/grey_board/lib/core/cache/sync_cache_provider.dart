import 'package:hive_ce/hive_ce.dart';

import '../services/storage_service.dart';

/// Snapshot of synchronously read Hive CE cache along with whether the box
/// has already been hydrated for the active scope.
class SyncCacheSnapshot<T> {
  final List<T> items;
  final bool isHydrated;

  const SyncCacheSnapshot(this.items, {required this.isHydrated});

  bool get hasSeedableCache => items.isNotEmpty || isHydrated;
}

/// Optional synchronous cache interface implemented by concrete `*RepositoryImpl`
/// classes so BLoCs can seed initial state in `super(...)` without flashing a
/// 1-frame skeleton when cached data (or a hydrated-empty box) is already open.
abstract interface class SyncCachedRepository<T> {
  SyncCacheSnapshot<T>? getCachedSync();
}

/// Safely reads from [candidate] when it implements [SyncCachedRepository<T>].
/// Accepts [Object?] so repository interfaces without a compile-time subtype
/// relationship promote cleanly in Dart 3 without casting.
SyncCacheSnapshot<T>? readSyncCachedRepo<T>(Object? candidate) {
  if (candidate is! SyncCachedRepository<T>) return null;
  return candidate.getCachedSync();
}

/// Safely verifies that a user-scoped [StorageService] box is ready for
/// synchronous reads. Returns `false` if user context or Hive is uninitialized,
/// while staying compatible with partial `FakeStorageService` test stubs.
bool isScopedBoxReadySync(
  StorageService storageService,
  Box<String>? Function() getBox,
) {
  try {
    try {
      if (storageService.activeUserId.isEmpty) return false;
    } on UnimplementedError {
      // Partial StorageService fakes in unit tests only stub specific box getters.
    }
    final box = getBox();
    return box != null && box.isOpen;
  } catch (_) {
    return false;
  }
}

/// Safely checks `storageService.isBoxHydrated(domain)` without crashing on
/// unstubbed test mocks or uninitialized Hive state.
bool safeIsBoxHydrated(StorageService storageService, String domain) {
  try {
    return storageService.isBoxHydrated(domain);
  } catch (_) {
    return false;
  }
}

/// Executes a synchronous Hive cache read only when the target box is open and
/// either non-empty or marked hydrated. Returns `null` for cold/unhydrated
/// boxes (preserving initial skeletons) or when Hive/mocks throw (Rule 8).
SyncCacheSnapshot<T>? readSyncCacheSnapshot<T>({
  required bool Function() isReady,
  required bool Function() isHydrated,
  required List<T> Function() readItems,
}) {
  try {
    if (!isReady()) return null;
    final items = readItems();
    final hydrated = items.isNotEmpty || isHydrated();
    if (!hydrated) return null;
    return SyncCacheSnapshot<T>(items, isHydrated: hydrated);
  } catch (_) {
    return null;
  }
}
