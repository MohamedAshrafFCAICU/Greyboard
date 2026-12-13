import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../routing/app_router.dart';
import '../theme/app_icons.dart';

enum SnackBarType { success, error, warning, info }

/// Global utility for displaying alert banners that render on top of the root overlay.
///
/// Unlike standard [ScaffoldMessenger] SnackBars, which render inside the Scaffold
/// and get obscured behind modal bottom sheets and dialogs, [SnackBarUtils] mounts directly
/// onto the root [OverlayState] (via `rootOverlay: true` or [AppRouter.rootNavigatorKey]).
/// This guarantees that error, warning, and success alerts always float prominently on top
/// of any modal bottom sheet, dialog, or on-screen keyboard.
class SnackBarUtils {
  static const Duration _dedupWindow = Duration(milliseconds: 600);

  static OverlayEntry? _activeEntry;
  static _GlobalOverlayToastBannerState? _activeState;
  static String? _lastShownMessage;
  static SnackBarType? _lastShownType;
  static DateTime? _lastShownAt;

  @visibleForTesting
  static void resetDeduplicationForTest() {
    _lastShownMessage = null;
    _lastShownType = null;
    _lastShownAt = null;
  }

  /// Hides and dismisses any currently active toast banner.
  static void hide({bool immediate = false}) {
    _lastShownMessage = null;
    _lastShownType = null;
    _lastShownAt = null;
    if (immediate) {
      if (_activeEntry?.mounted ?? false) {
        _activeEntry?.remove();
        _activeEntry?.dispose();
      }
      _activeEntry = null;
      _activeState = null;
      return;
    }
    if (_activeState != null) {
      _activeState?.dismiss();
      _activeState = null;
    } else if (_activeEntry != null) {
      if (_activeEntry!.mounted) {
        _activeEntry!.remove();
        _activeEntry!.dispose();
      }
      _activeEntry = null;
    }
  }

  /// Displays an error alert banner on top of all modal routes and sheets.
  static void showError(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 4),
  }) {
    show(
      context: context,
      message: message,
      type: SnackBarType.error,
      duration: duration,
    );
  }

  /// Displays a success alert banner on top of all modal routes and sheets.
  static void showSuccess(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 4),
  }) {
    show(
      context: context,
      message: message,
      type: SnackBarType.success,
      duration: duration,
    );
  }

  /// Displays a warning alert banner on top of all modal routes and sheets.
  static void showWarning(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 4),
  }) {
    show(
      context: context,
      message: message,
      type: SnackBarType.warning,
      duration: duration,
    );
  }

  /// Displays an informational alert banner on top of all modal routes and sheets.
  static void showInfo(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 4),
  }) {
    show(
      context: context,
      message: message,
      type: SnackBarType.info,
      duration: duration,
    );
  }

  /// Internal method to mount and display the banner on the root overlay.
  static void show({
    required BuildContext context,
    required String message,
    required SnackBarType type,
    Duration duration = const Duration(seconds: 4),
  }) {
    final trimmedMessage = message.trim();
    final now = DateTime.now();
    if ((_activeEntry?.mounted ?? false) &&
        _lastShownMessage == trimmedMessage &&
        _lastShownType == type &&
        _lastShownAt != null &&
        now.difference(_lastShownAt!) < _dedupWindow) {
      return;
    }

    hide(immediate: true);
    _lastShownMessage = trimmedMessage;
    _lastShownType = type;
    _lastShownAt = now;

    OverlayState? overlayState;
    if (context.mounted) {
      overlayState = Overlay.maybeOf(context, rootOverlay: true);
    }
    overlayState ??= AppRouter.rootNavigatorKey.currentState?.overlay;

    // Graceful fallback to ScaffoldMessenger if no overlay is available
    if (overlayState == null) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      if (messenger != null) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              message,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15.0,
                color: Colors.white,
              ),
            ),
            backgroundColor: _getFallbackBackgroundColor(type),
            behavior: SnackBarBehavior.floating,
            duration: duration,
          ),
        );
      }
      return;
    }

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (overlayContext) => _GlobalOverlayToastBanner(
        message: message,
        type: type,
        duration: duration,
        onStateCreated: (state) {
          _activeState = state;
        },
        onDismissed: () {
          if (entry.mounted) {
            entry.remove();
            entry.dispose();
          }
          if (_activeEntry == entry) {
            _activeEntry = null;
            _activeState = null;
          }
        },
      ),
    );

    _activeEntry = entry;
    overlayState.insert(entry);
  }

  static Color _getFallbackBackgroundColor(SnackBarType type) {
    switch (type) {
      case SnackBarType.success:
        return const Color(0xFF198754);
      case SnackBarType.error:
        return const Color(0xFFDC3545);
      case SnackBarType.warning:
        return const Color(0xFFD97706);
      case SnackBarType.info:
        return const Color(0xFF18181B);
    }
  }
}

class _GlobalOverlayToastBanner extends StatefulWidget {
  final String message;
  final SnackBarType type;
  final Duration duration;
  final void Function(_GlobalOverlayToastBannerState state) onStateCreated;
  final VoidCallback onDismissed;

  const _GlobalOverlayToastBanner({
    required this.message,
    required this.type,
    required this.duration,
    required this.onStateCreated,
    required this.onDismissed,
  });

  @override
  State<_GlobalOverlayToastBanner> createState() =>
      _GlobalOverlayToastBannerState();
}

class _GlobalOverlayToastBannerState extends State<_GlobalOverlayToastBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _offsetAnimation;
  late final Animation<double> _fadeAnimation;
  Timer? _dismissTimer;
  bool _isDismissing = false;

  @override
  void initState() {
    super.initState();
    widget.onStateCreated(this);

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );

    _offsetAnimation =
        Tween<Offset>(begin: const Offset(0, -1.0), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _controller,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          ),
        );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );

    _controller.forward();
    _dismissTimer = Timer(widget.duration, dismiss);
  }

  void dismiss() {
    if (_isDismissing) return;
    _isDismissing = true;
    _dismissTimer?.cancel();
    _dismissTimer = null;

    if (mounted) {
      _controller.reverse().then((_) {
        if (mounted) {
          widget.onDismissed();
        }
      });
    } else {
      widget.onDismissed();
    }
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Color _getBackgroundColor() {
    switch (widget.type) {
      case SnackBarType.success:
        return const Color(0xFF198754);
      case SnackBarType.error:
        return const Color(0xFFDC3545);
      case SnackBarType.warning:
        return const Color(0xFFD97706);
      case SnackBarType.info:
        return const Color(0xFF18181B);
    }
  }

  Color _getBorderColor() {
    switch (widget.type) {
      case SnackBarType.success:
        return const Color(0xFF22C55E).withValues(alpha: 0.65);
      case SnackBarType.error:
        return const Color(0xFFEF4444).withValues(alpha: 0.65);
      case SnackBarType.warning:
        return const Color(0xFFF59E0B).withValues(alpha: 0.65);
      case SnackBarType.info:
        return const Color(0xFF3F3F46).withValues(alpha: 0.85);
    }
  }

  IconData _getIcon() {
    switch (widget.type) {
      case SnackBarType.success:
        return AppIcons.checkmarkCircle;
      case SnackBarType.error:
        return AppIcons.statusError;
      case SnackBarType.warning:
        return AppIcons.statusWarning;
      case SnackBarType.info:
        return AppIcons.statusInfo;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SlideTransition(
              position: _offsetAnimation,
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Material(
                  color: Colors.transparent,
                  child: GestureDetector(
                    onTap: dismiss,
                    onVerticalDragEnd: (details) {
                      if (details.primaryVelocity != null &&
                          details.primaryVelocity! < 0) {
                        dismiss();
                      }
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Container(
                        decoration: BoxDecoration(
                          color: _getBackgroundColor(),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _getBorderColor(),
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.22),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(_getIcon(), color: Colors.white, size: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                widget.message,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  height: 1.3,
                                ),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: dismiss,
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Icon(
                                  AppIcons.clear,
                                  color: Colors.white.withValues(alpha: 0.85),
                                  size: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
