import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/services/app_lifecycle_notifier.dart';
import 'package:grey_board/core/services/notifications_refresh_bus.dart';

void main() {
  test(
    'NotificationsRefreshBus throttles rapid signals and resets cleanly',
    () async {
      var now = DateTime.utc(2026, 12, 16, 14);
      final bus = NotificationsRefreshBus(
        nowUtc: () => now,
        defaultMinInterval: const Duration(seconds: 5),
      );

      var events = 0;
      final sub = bus.stream.listen((_) => events++);

      bus.requestRefresh();
      bus.requestRefresh();
      await Future<void>.delayed(Duration.zero);
      expect(events, 1);

      now = now.add(const Duration(seconds: 4));
      bus.requestRefresh();
      await Future<void>.delayed(Duration.zero);
      expect(events, 1);

      now = now.add(const Duration(seconds: 2));
      bus.requestRefresh();
      await Future<void>.delayed(Duration.zero);
      expect(events, 2);

      // Supports explicit 30s foreground-resume throttle override.
      now = now.add(const Duration(seconds: 20));
      bus.requestRefresh(minInterval: const Duration(seconds: 30));
      await Future<void>.delayed(Duration.zero);
      expect(events, 2);

      bus.resetThrottle();
      bus.requestRefresh(minInterval: const Duration(seconds: 30));
      await Future<void>.delayed(Duration.zero);
      expect(events, 3);

      await sub.cancel();
      bus.dispose();
    },
  );

  test('AppLifecycleNotifier fires onResumed only on resumed transitions', () {
    var resumedCalls = 0;
    final notifier = AppLifecycleNotifier(onResumed: () => resumedCalls++);

    // Starts in resumed state, so duplicate resumed is ignored.
    notifier.handleLifecycleState(AppLifecycleState.resumed);
    expect(resumedCalls, 0);

    notifier.handleLifecycleState(AppLifecycleState.paused);
    expect(notifier.isBackgrounded, isTrue);
    expect(resumedCalls, 0);

    notifier.handleLifecycleState(AppLifecycleState.resumed);
    expect(notifier.isBackgrounded, isFalse);
    expect(resumedCalls, 1);

    notifier.dispose();
  });
}
