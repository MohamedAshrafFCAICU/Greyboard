import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/storage_service.dart';
import 'theme.dart';
import 'theme_state.dart';

export 'theme_state.dart';

/// Manages Greyboard's theme suite (Light <-> OLED + Settings-only Obsidian Plum,
/// Warm Espresso, Midnight Nordic) with OS brightness tracking, persistence
/// in [StorageService], and Android native splash sync via [NativeThemeBridge].
class ThemeCubit extends Cubit<ThemeState> {
  final StorageService _storageService;
  final NativeThemeBridge nativeThemeBridge;
  bool _hasManualOverride = false;

  bool get hasManualOverride => _hasManualOverride;

  ThemeCubit({
    required StorageService storageService,
    this.nativeThemeBridge = const NativeThemeBridge(),
  }) : _storageService = storageService,
       super(ThemeState.initial(_loadInitialTheme(storageService))) {
    final saved = storageService.getTheme();
    _hasManualOverride = saved != null && saved.trim().isNotEmpty;
    unawaited(
      nativeThemeBridge.syncThemeMode(
        _hasManualOverride ? state.themeType.nativeBridgeKey : 'system',
      ),
    );
  }

  static AppThemeMode _loadInitialTheme(StorageService storageService) {
    final themeStr = storageService.getTheme();
    if (themeStr == null || themeStr.trim().isEmpty) {
      try {
        final brightness =
            WidgetsBinding.instance.platformDispatcher.platformBrightness;
        return brightness == Brightness.dark
            ? AppThemeMode.dark
            : AppThemeMode.light;
      } catch (_) {
        return AppThemeMode.light;
      }
    }
    return AppThemeMode.fromString(themeStr);
  }

  /// Updates the active theme when OS brightness changes if no manual user
  /// override has been persisted.
  void updatePlatformBrightness(Brightness brightness) {
    if (_hasManualOverride) return;
    final target = brightness == Brightness.dark
        ? AppThemeMode.dark
        : AppThemeMode.light;
    if (state.themeType != target) {
      emit(ThemeState.initial(target));
    }
  }

  /// Explicitly selects a theme, persists it, and syncs native Android splash.
  Future<void> setTheme(AppThemeMode type) async {
    _hasManualOverride = true;
    await _storageService.saveTheme(type.name);
    emit(
      state.copyWith(themeType: type, themeData: AppTheme.getThemeData(type)),
    );
    unawaited(nativeThemeBridge.syncAppTheme(type));
  }

  /// Resets to follow OS brightness (clears manual override).
  Future<void> followSystemTheme() async {
    _hasManualOverride = false;
    await _storageService.saveTheme('');
    final brightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    final target = brightness == Brightness.dark
        ? AppThemeMode.dark
        : AppThemeMode.light;
    emit(ThemeState.initial(target));
    unawaited(nativeThemeBridge.syncThemeMode('system'));
  }

  /// 2-way AppBar toggle: strictly Light <-> OLED Dark.
  Future<void> toggleLightOled() async {
    final next = state.themeType == AppThemeMode.light
        ? AppThemeMode.dark
        : AppThemeMode.light;
    await setTheme(next);
  }

  /// Cycles strictly through Light <-> OLED (and resets signature palettes to Light).
  Future<void> cycleCoreTheme() async {
    final next = switch (state.themeType) {
      AppThemeMode.light => AppThemeMode.dark,
      AppThemeMode.dark ||
      AppThemeMode.obsidianPlum ||
      AppThemeMode.warmEspresso ||
      AppThemeMode.midnightNordic => AppThemeMode.light,
    };
    await setTheme(next);
  }

  /// Alias for [cycleCoreTheme].
  Future<void> cycleTheme() => cycleCoreTheme();

  /// Alias for [toggleLightOled].
  Future<void> toggleTheme() => toggleLightOled();
}
