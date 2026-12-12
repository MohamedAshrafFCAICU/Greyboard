import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../services/storage_service.dart';

/// Manages user-scoped pinned navigation drawer routes persisted in
/// [StorageService] (`app_prefs_box`).
class DrawerFavoritesCubit extends Cubit<List<String>> {
  final StorageService storageService;
  String? _activeUserId;

  DrawerFavoritesCubit({required this.storageService}) : super(const []);

  String? get activeUserId => _activeUserId;

  void loadForUser(String? userId) {
    final normalized = userId?.trim();
    if (normalized == null || normalized.isEmpty) {
      if (_activeUserId != null || state.isNotEmpty) {
        _activeUserId = null;
        emit(const []);
      }
      return;
    }

    if (_activeUserId == normalized) return;
    _activeUserId = normalized;
    emit(
      List<String>.unmodifiable(storageService.getDrawerFavorites(normalized)),
    );
  }

  bool isFavorite(String routePath) => state.contains(routePath);

  void toggleFavorite(String routePath) {
    final userId = _activeUserId;
    if (userId == null || routePath.trim().isEmpty) return;

    final updated = List<String>.from(state);
    if (updated.contains(routePath)) {
      updated.remove(routePath);
    } else {
      updated.add(routePath);
    }
    emit(List<String>.unmodifiable(updated));
    unawaited(storageService.saveDrawerFavorites(userId, updated));
  }

  void clearActiveUser() {
    _activeUserId = null;
    if (state.isNotEmpty) {
      emit(const []);
    }
  }
}
