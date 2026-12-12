import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:grey_board/core/auth/app_lock_cubit.dart';

import '../../helpers/mocks.dart';

void main() {
  late MockBiometricService mockBiometricService;
  late MockStorageService mockStorageService;
  late DateTime currentTime;

  DateTime clock() => currentTime;

  setUp(() {
    mockBiometricService = MockBiometricService();
    mockStorageService = MockStorageService();
    currentTime = DateTime(2026, 1, 1, 12, 0, 0);

    when(() => mockBiometricService.isBiometricAvailable())
        .thenAnswer((_) async => true);
    when(() => mockStorageService.isBiometricLockEnabled()).thenReturn(false);
    when(() => mockStorageService.setBiometricLockEnabled(any()))
        .thenAnswer((_) async {});
  });

  AppLockCubit createCubit() {
    return AppLockCubit(
      biometricService: mockBiometricService,
      storageService: mockStorageService,
      clock: clock,
    );
  }

  group('AppLockCubit Initialization', () {
    test(
      'initializes with isEnabled: false and isLocked: false when disabled',
      () async {
        when(() => mockStorageService.isBiometricLockEnabled())
            .thenReturn(false);
        final cubit = createCubit();
        await cubit.initialize();

        expect(cubit.state.isEnabled, isFalse);
        expect(cubit.state.isLocked, isFalse);
        expect(cubit.state.isHardwareAvailable, isTrue);
      },
    );

    test(
      'initializes with isLocked: true when biometric lock is enabled',
      () async {
        when(() => mockStorageService.isBiometricLockEnabled())
            .thenReturn(true);
        final cubit = createCubit();
        await cubit.initialize();

        expect(cubit.state.isEnabled, isTrue);
        expect(cubit.state.isLocked, isTrue);
        expect(cubit.state.isHardwareAvailable, isTrue);
      },
    );

    test(
      'initializes with isEnabled: false when hardware is unavailable',
      () async {
        when(() => mockBiometricService.isBiometricAvailable())
            .thenAnswer((_) async => false);
        when(() => mockStorageService.isBiometricLockEnabled())
            .thenReturn(true);
        final cubit = createCubit();
        await cubit.initialize();

        expect(cubit.state.isEnabled, isFalse);
        expect(cubit.state.isLocked, isFalse);
        expect(cubit.state.isHardwareAvailable, isFalse);
      },
    );
  });

  group('15-Second Background Auto-Lock & 500ms Grace Window', () {
    test(
      'does not lock when resumed after less than 15 seconds in background',
      () async {
        when(() => mockStorageService.isBiometricLockEnabled())
            .thenReturn(true);
        final cubit = createCubit();
        await cubit.initialize();

        // Unlock first
        cubit.manualUnlock();
        expect(cubit.state.isLocked, isFalse);

        // App paused at 12:00:00
        currentTime = DateTime(2026, 1, 1, 12, 0, 0);
        cubit.handleLifecycleState(AppLifecycleState.paused);

        // App resumed at 12:00:10 (10 seconds elapsed < 15 seconds)
        currentTime = DateTime(2026, 1, 1, 12, 0, 10);
        cubit.handleLifecycleState(AppLifecycleState.resumed);

        expect(cubit.state.isLocked, isFalse);
      },
    );

    test('locks when resumed after 15 or more seconds in background', () async {
      when(() => mockStorageService.isBiometricLockEnabled()).thenReturn(true);
      final cubit = createCubit();
      await cubit.initialize();

      // Unlock first
      cubit.manualUnlock();
      expect(cubit.state.isLocked, isFalse);

      // App paused at 12:00:00
      currentTime = DateTime(2026, 1, 1, 12, 0, 0);
      cubit.handleLifecycleState(AppLifecycleState.paused);

      // App resumed at 12:00:15 (15 seconds elapsed >= 15s)
      currentTime = DateTime(2026, 1, 1, 12, 0, 15);
      cubit.handleLifecycleState(AppLifecycleState.resumed);

      expect(cubit.state.isLocked, isTrue);
    });

    test('ignores backgrounding when isEnabled is false', () async {
      when(() => mockStorageService.isBiometricLockEnabled()).thenReturn(false);
      final cubit = createCubit();
      await cubit.initialize();

      currentTime = DateTime(2026, 1, 1, 12, 0, 0);
      cubit.handleLifecycleState(AppLifecycleState.paused);

      currentTime = DateTime(2026, 1, 1, 12, 1, 0); // 60 seconds
      cubit.handleLifecycleState(AppLifecycleState.resumed);

      expect(cubit.state.isLocked, isFalse);
    });

    test(
      'enforces 500ms grace window after biometric prompt dismissal',
      () async {
        when(() => mockStorageService.isBiometricLockEnabled())
            .thenReturn(true);
        when(
          () => mockBiometricService.authenticate(
            localizedReason: any(named: 'localizedReason'),
          ),
        ).thenAnswer((_) async => true);

        final cubit = createCubit();
        await cubit.initialize();

        // Prompt authentication at 12:00:00
        currentTime = DateTime(2026, 1, 1, 12, 0, 0);
        final unlockFuture = cubit.authenticateAndUnlock(
          localizedReason: 'Test Unlock',
        );

        // Finish auth at 12:00:01 (1 second later)
        currentTime = DateTime(2026, 1, 1, 12, 0, 1);
        final success = await unlockFuture;
        expect(success, isTrue);
        expect(cubit.state.isLocked, isFalse);

        // Simulate OS biometric dialog dismissal returning focus at 12:00:01.200 (200ms < 500ms)
        currentTime = DateTime(2026, 1, 1, 12, 0, 1, 200);
        cubit.handleLifecycleState(AppLifecycleState.resumed);

        expect(cubit.state.isLocked, isFalse);
      },
    );
  });

  group('Authentication & Lock Toggling', () {
    test('authenticateAndUnlock unlocks app when biometrics succeed', () async {
      when(() => mockStorageService.isBiometricLockEnabled()).thenReturn(true);
      when(
        () => mockBiometricService.authenticate(
          localizedReason: any(named: 'localizedReason'),
        ),
      ).thenAnswer((_) async => true);

      final cubit = createCubit();
      await cubit.initialize();
      expect(cubit.state.isLocked, isTrue);

      final result = await cubit.authenticateAndUnlock(
        localizedReason: 'Unlock App',
      );

      expect(result, isTrue);
      expect(cubit.state.isLocked, isFalse);
      expect(cubit.state.isAuthenticating, isFalse);
    });

    test(
      'authenticateAndUnlock leaves app locked when biometrics fail',
      () async {
        when(() => mockStorageService.isBiometricLockEnabled())
            .thenReturn(true);
        when(
          () => mockBiometricService.authenticate(
            localizedReason: any(named: 'localizedReason'),
          ),
        ).thenAnswer((_) async => false);

        final cubit = createCubit();
        await cubit.initialize();
        expect(cubit.state.isLocked, isTrue);

        final result = await cubit.authenticateAndUnlock(
          localizedReason: 'Unlock App',
        );

        expect(result, isFalse);
        expect(cubit.state.isLocked, isTrue);
        expect(cubit.state.isAuthenticating, isFalse);
      },
    );

    test('setBiometricEnabled updates preference when authenticated', () async {
      when(
        () => mockBiometricService.authenticate(
          localizedReason: any(named: 'localizedReason'),
        ),
      ).thenAnswer((_) async => true);

      final cubit = createCubit();
      await cubit.initialize();

      final result = await cubit.setBiometricEnabled(
        true,
        localizedReason: 'Verify to enable',
      );

      expect(result, isTrue);
      expect(cubit.state.isEnabled, isTrue);
      verify(() => mockStorageService.setBiometricLockEnabled(true)).called(1);
    });

    test(
      'setBiometricEnabled rejects change when authentication fails',
      () async {
        when(
          () => mockBiometricService.authenticate(
            localizedReason: any(named: 'localizedReason'),
          ),
        ).thenAnswer((_) async => false);

        final cubit = createCubit();
        await cubit.initialize();

        final result = await cubit.setBiometricEnabled(
          true,
          localizedReason: 'Verify to enable',
        );

        expect(result, isFalse);
        expect(cubit.state.isEnabled, isFalse);
        verifyNever(() => mockStorageService.setBiometricLockEnabled(any()));
      },
    );

    test('manualLock locks only if isEnabled is true', () async {
      when(() => mockStorageService.isBiometricLockEnabled()).thenReturn(true);
      final cubit = createCubit();
      await cubit.initialize();

      cubit.manualUnlock();
      expect(cubit.state.isLocked, isFalse);

      cubit.manualLock();
      expect(cubit.state.isLocked, isTrue);
    });
  });
}
