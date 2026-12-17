import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/auth/app_lock_cubit.dart';
import 'core/auth/app_lock_state.dart';
import 'core/di/injection_container.dart';
import 'core/l10n/l10n_extension.dart';
import 'core/l10n/locale_cubit.dart';
import 'core/routing/app_router.dart';
import 'core/services/app_lifecycle_notifier.dart';
import 'core/services/i_notification_service.dart';
import 'core/services/optional/fcm_push_coordinator.dart';
import 'core/services/optional/i_fcm_push_service.dart';
import 'core/theme/theme.dart';
import 'core/theme/theme_cubit.dart';
import 'core/widgets/biometric_lock_overlay.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/bloc/auth_event.dart';
import 'features/auth/presentation/bloc/auth_state.dart';
import 'features/notifications/presentation/bloc/notifications_bloc.dart';
import 'features/notifications/presentation/bloc/notifications_event.dart';

/// Root [GreyboardApp] widget with centralized lifecycle observation,
/// [MultiBlocProvider], global text-scale clamping (`0.8..1.2`), theme/locale
/// bindings, and optional biometric lock overlay.
class GreyboardApp extends StatefulWidget {
  final GoRouter? router;

  const GreyboardApp({super.key, this.router});

  @override
  State<GreyboardApp> createState() => _GreyboardAppState();
}

class _GreyboardAppState extends State<GreyboardApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _consumePendingLaunchNotifications();
    });
  }

  void _consumePendingLaunchNotifications() {
    if (sl.isRegistered<INotificationService>()) {
      final rawPayload = sl<INotificationService>()
          .consumePendingLaunchPayload();
      final parsed = LocalNotificationTapPayload.tryParse(rawPayload);
      if (parsed != null) {
        if (sl.isRegistered<FcmPushCoordinator>()) {
          unawaited(
            sl<FcmPushCoordinator>().handleLocalNotificationTap(parsed),
          );
        } else {
          AppRouter.navigateFromNotificationRoute(parsed.route);
        }
      }
    }

    if (sl.isRegistered<FcmPushCoordinator>()) {
      sl<FcmPushCoordinator>().markReadyAndFlushPending();
    } else if (sl.isRegistered<IFcmPushService>()) {
      final initialFcm = sl<IFcmPushService>().consumeInitialMessage();
      final route = initialFcm?.data['route']?.toString();
      if (route != null && route.trim().isNotEmpty) {
        AppRouter.navigateFromNotificationRoute(route);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (sl.isRegistered<AppLifecycleNotifier>()) {
      sl<AppLifecycleNotifier>().handleLifecycleState(state);
    }
    if (sl.isRegistered<AppLockCubit>()) {
      sl<AppLockCubit>().handleLifecycleState(state);
    }
  }

  @override
  void didChangePlatformBrightness() {
    super.didChangePlatformBrightness();
    if (sl.isRegistered<ThemeCubit>()) {
      final brightness =
          WidgetsBinding.instance.platformDispatcher.platformBrightness;
      sl<ThemeCubit>().updatePlatformBrightness(brightness);
    }
  }

  @override
  Widget build(BuildContext context) {
    final providers = <BlocProvider<dynamic>>[
      BlocProvider<ThemeCubit>.value(value: sl<ThemeCubit>()),
      BlocProvider<LocaleCubit>.value(value: sl<LocaleCubit>()),
      if (sl.isRegistered<AuthBloc>())
        BlocProvider<AuthBloc>.value(value: sl<AuthBloc>()),
      if (sl.isRegistered<AppLockCubit>())
        BlocProvider<AppLockCubit>.value(value: sl<AppLockCubit>()),
      if (sl.isRegistered<NotificationsBloc>())
        BlocProvider<NotificationsBloc>.value(value: sl<NotificationsBloc>()),
    ];

    final appTree = MultiBlocProvider(
      providers: providers,
      child: BlocBuilder<ThemeCubit, ThemeState>(
        builder: (context, themeState) {
          return BlocBuilder<LocaleCubit, Locale>(
            builder: (context, locale) {
              final themeData = AppTheme.getThemeData(
                themeState.themeType,
                languageCode: locale.languageCode,
              );
              final overlayStyle = AppTheme.getSystemOverlayStyle(
                themeState.themeType,
              );

              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: overlayStyle,
                child: MaterialApp.router(
                  debugShowCheckedModeBanner: false,
                  onGenerateTitle: (ctx) => ctx.l10n.appName,
                  theme: themeData,
                  locale: locale,
                  supportedLocales: AppLocalizations.supportedLocales,
                  localizationsDelegates: appLocalizationsDelegates,
                  routerConfig: widget.router ?? AppRouter.router,
                  builder: (context, child) {
                    final mediaQuery = MediaQuery.of(context);
                    final clampedScale = mediaQuery.textScaler
                        .scale(1.0)
                        .clamp(0.8, 1.2);
                    final scaledChild = MediaQuery(
                      data: mediaQuery.copyWith(
                        textScaler: TextScaler.linear(clampedScale),
                      ),
                      child: child ?? const SizedBox.shrink(),
                    );

                    if (!sl.isRegistered<AppLockCubit>()) {
                      return scaledChild;
                    }

                    return Stack(
                      children: [
                        scaledChild,
                        BlocBuilder<AppLockCubit, AppLockState>(
                          builder: (context, lockState) {
                            if (!lockState.isLocked) {
                              return const SizedBox.shrink();
                            }
                            final session = sl.isRegistered<AuthBloc>()
                                ? sl<AuthBloc>().state.session
                                : null;
                            return Positioned.fill(
                              child: BiometricLockOverlay(
                                displayName: session?.userFullName,
                                subtitle: session?.email,
                                onReSignIn: sl.isRegistered<AuthBloc>()
                                    ? () async {
                                        sl<AuthBloc>().add(
                                          const AuthLogoutRequested(),
                                        );
                                      }
                                    : null,
                              ),
                            );
                          },
                        ),
                      ],
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );

    if (sl.isRegistered<AuthBloc>() && sl.isRegistered<NotificationsBloc>()) {
      return BlocListener<AuthBloc, AuthState>(
        bloc: sl<AuthBloc>(),
        listenWhen: (prev, curr) =>
            prev.status != curr.status &&
            curr.status == AuthStatus.unauthenticated,
        listener: (_, _) {
          sl<NotificationsBloc>().add(const NotificationsResetRequested());
          if (sl.isRegistered<FcmPushCoordinator>()) {
            sl<FcmPushCoordinator>().clearSession();
          }
        },
        child: appTree,
      );
    }

    return appTree;
  }
}
