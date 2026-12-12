import 'package:grey_board/core/services/storage_service.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/theme/theme_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeThemeStorageService extends Fake implements StorageService {
  String? savedTheme;

  @override
  String? getTheme() => savedTheme;

  @override
  Future<void> saveTheme(String theme) async {
    savedTheme = theme;
  }
}

class _RecordingNativeThemeBridge extends NativeThemeBridge {
  final List<String> syncedModes = [];

  _RecordingNativeThemeBridge();

  @override
  Future<void> syncThemeMode(String mode) async {
    syncedModes.add(mode);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeThemeStorageService storage;
  late _RecordingNativeThemeBridge bridge;

  setUp(() {
    storage = _FakeThemeStorageService();
    bridge = _RecordingNativeThemeBridge();
  });

  group('ThemeCubit (Greyboard 5-theme suite + OS brightness tracking)', () {
    test('supports Light, OLED, and 3 signature themes (no Dark Gray) and syncs NativeThemeBridge', () async {
      final cubit = ThemeCubit(
        storageService: storage,
        nativeThemeBridge: bridge,
      );
      addTearDown(cubit.close);

      for (final mode in AppThemeMode.values) {
        await cubit.setTheme(mode);
        expect(cubit.state.themeType, equals(mode));
        expect(storage.savedTheme, equals(mode.name));
        expect(cubit.hasManualOverride, isTrue);
        expect(cubit.state.themeData.extension<GlassTheme>(), isNotNull);
        expect(
          cubit.state.themeData.brightness,
          equals(
            mode == AppThemeMode.light ? Brightness.light : Brightness.dark,
          ),
        );
      }

      // Initial 'system' sync + 5 manual theme syncs
      expect(bridge.syncedModes, [
        'system',
        'light',
        'oled',
        'obsidianPlum',
        'warmEspresso',
        'midnightNordic',
      ]);
    });

    test('tracks OS brightness when no manual override is set and ignores OS changes after manual selection', () async {
      final cubit = ThemeCubit(
        storageService: storage,
        nativeThemeBridge: bridge,
      );
      addTearDown(cubit.close);

      expect(cubit.hasManualOverride, isFalse);

      cubit.updatePlatformBrightness(Brightness.dark);
      expect(cubit.state.themeType, equals(AppThemeMode.dark));

      cubit.updatePlatformBrightness(Brightness.light);
      expect(cubit.state.themeType, equals(AppThemeMode.light));

      // Manual override disables OS brightness tracking
      await cubit.setTheme(AppThemeMode.obsidianPlum);
      cubit.updatePlatformBrightness(Brightness.light);
      expect(cubit.state.themeType, equals(AppThemeMode.obsidianPlum));

      // followSystemTheme clears override and resumes OS brightness tracking
      await cubit.followSystemTheme();
      expect(cubit.hasManualOverride, isFalse);
      expect(storage.savedTheme, equals(''));
      expect(bridge.syncedModes.last, equals('system'));

      cubit.updatePlatformBrightness(Brightness.dark);
      expect(cubit.state.themeType, equals(AppThemeMode.dark));
    });

    test(
      'toggles strictly Light <-> OLED and resets signature palettes to Light',
      () async {
        storage.savedTheme = AppThemeMode.light.name;
        final cubit = ThemeCubit(
          storageService: storage,
          nativeThemeBridge: bridge,
        );
        addTearDown(cubit.close);

        expect(cubit.state.themeType, equals(AppThemeMode.light));
        await cubit.toggleLightOled();
        expect(cubit.state.themeType, equals(AppThemeMode.dark));
        await cubit.toggleLightOled();
        expect(cubit.state.themeType, equals(AppThemeMode.light));

        await cubit.setTheme(AppThemeMode.midnightNordic);
        await cubit.cycleCoreTheme();
        expect(cubit.state.themeType, equals(AppThemeMode.light));
      },
    );
  });
}
