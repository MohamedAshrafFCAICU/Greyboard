import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'app.dart';
import 'core/constants/api_constants.dart';
import 'core/di/injection_container.dart' as di;
import 'core/network/api_client.dart';
import 'core/routing/app_router.dart';
import 'core/services/deep_link_service.dart';
import 'core/services/i_notification_service.dart';
import 'core/services/optional/fcm_push_coordinator.dart';
import 'core/services/optional/i_fcm_push_service.dart';
import 'core/theme/app_icons.dart';
import 'core/utils/app_bloc_observer.dart';
import 'core/utils/logger.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/bloc/auth_event.dart';
import 'features/auth/presentation/bloc/auth_state.dart';

/// Installs release-safe global Flutter & PlatformDispatcher error handlers.
void installGlobalErrorHandlers() {
  FlutterError.onError = (FlutterErrorDetails details) {
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
    AppLogger.error(
      '[FlutterError] ${AppLogger.describeError(details.exception)}',
    );
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    AppLogger.error('[PlatformError] ${AppLogger.describeError(error)}');
    return true;
  };
}

/// Requests the highest available Android display refresh rate (bounded to 300ms
/// so it never stalls cold startup).
Future<void> _setOptimalDisplayMode() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await FlutterDisplayMode.setHighRefreshRate().timeout(
      const Duration(milliseconds: 300),
    );
  } catch (_) {}
}

Future<void> _initTimezone() async {
  try {
    tz_data.initializeTimeZones();
    final info = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(info.identifier));
  } catch (_) {
    try {
      tz.setLocalLocation(tz.UTC);
    } catch (_) {}
  }
}

/// Shared application bootstrapper used by both `lib/main.dart` and
/// `tool/main_preview.dart`.
///
/// Preserves the native OS splash screen during async initialization, calls
/// [runApp], and removes the native splash immediately after `runApp()` so
/// there is zero custom Flutter splash screen or startup flash.
Future<void> bootstrapApp({required Widget Function() rootBuilder}) async {
  await runZonedGuarded(
    () async {
      final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
      FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
      installGlobalErrorHandlers();

      if (kDebugMode) {
        Bloc.observer = const AppBlocObserver();
      }

      // Load `.env` strictly in non-release builds; release builds use --dart-define.
      if (!kReleaseMode) {
        try {
          await dotenv.load(fileName: '.env');
        } catch (e) {
          AppLogger.warning(
            'Failed to load .env (${AppLogger.describeError(e)}); using fallback API base URL.',
          );
        }
      }

      try {
        await Future.wait<void>([_setOptimalDisplayMode(), _initTimezone()]);

        await di.initDependencies();

        if (!kReleaseMode) {
          final activeUrl = di.sl.isRegistered<ApiClient>()
              ? di.sl<ApiClient>().dio.options.baseUrl
              : ApiConstants.baseUrl;
          AppLogger.info('Active API base URL: $activeUrl');
        }

        // 0ms local-only cold-boot restoration (zero network calls) before
        // building router or removing native splash screen.
        if (di.sl.isRegistered<AuthBloc>()) {
          final authBloc = di.sl<AuthBloc>();
          if (authBloc.state.status == AuthStatus.unknown) {
            authBloc.add(const AuthCheckRequested());
            await authBloc.stream.firstWhere(
              (s) => s.status != AuthStatus.unknown,
            );
          }
        }

        if (di.sl.isRegistered<DeepLinkService>()) {
          await di.sl<DeepLinkService>().init();
        }

        if (di.sl.isRegistered<INotificationService>()) {
          await di.sl<INotificationService>().init(
            onNotificationTap: (payload) {
              final parsed = LocalNotificationTapPayload.tryParse(payload);
              if (parsed == null) return;
              if (di.sl.isRegistered<FcmPushCoordinator>()) {
                unawaited(
                  di.sl<FcmPushCoordinator>().handleLocalNotificationTap(
                    parsed,
                  ),
                );
              } else {
                AppRouter.navigateFromNotificationRoute(parsed.route);
              }
            },
          );
        }

        if (di.sl.isRegistered<IFcmPushService>()) {
          try {
            await di.sl<IFcmPushService>().init().timeout(
              const Duration(milliseconds: 1500),
            );
          } catch (_) {}
        }

        if (di.sl.isRegistered<FcmPushCoordinator>()) {
          di.sl<FcmPushCoordinator>().init();
        }

        runApp(rootBuilder());

        if (di.sl.isRegistered<DeepLinkService>()) {
          di.sl<DeepLinkService>().markReadyAndFlushPending();
        }
      } catch (e, stack) {
        AppLogger.error('Fatal bootstrap error', e, stack);
        runApp(
          BootstrapErrorApp(
            errorSummary: kDebugMode ? e.toString() : null,
            onRetry: () => unawaited(bootstrapApp(rootBuilder: rootBuilder)),
          ),
        );
      } finally {
        FlutterNativeSplash.remove();
      }
    },
    (error, stack) {
      AppLogger.error(
        'Uncaught zoned error: ${AppLogger.describeError(error)}',
        error,
        stack,
      );
    },
  );
}

Future<void> main() async {
  await bootstrapApp(rootBuilder: () => const GreyboardApp());
}

/// Bilingual fallback UI rendered if critical bootstrap initialization fails.
class BootstrapErrorApp extends StatelessWidget {
  final String? errorSummary;
  final VoidCallback? onRetry;

  const BootstrapErrorApp({super.key, this.errorSummary, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final isArabic =
        PlatformDispatcher.instance.locale.languageCode.toLowerCase() == 'ar';

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Directionality(
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(AppIcons.statusError, size: 56),
                    const SizedBox(height: 16),
                    Text(
                      isArabic
                          ? 'تعذر تشغيل التطبيق'
                          : 'Unable to start Greyboard',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isArabic
                          ? 'حدث خطأ غير متوقع أثناء تهيئة التطبيق. يرجى المحاولة مرة أخرى.'
                          : 'An unexpected error occurred during startup. Please try again.',
                      textAlign: TextAlign.center,
                    ),
                    if (errorSummary != null && errorSummary!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        errorSummary!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                    if (onRetry != null) ...[
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: onRetry,
                        child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
