import 'dart:async';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../l10n/l10n_extension.dart';
import '../theme/app_icons.dart';

/// Defines an action button inside an [AppDialog].
class AppDialogAction<T> {
  final String label;
  final T? value;
  final FutureOr<void> Function()? onPressed;
  final bool isPrimary;
  final bool isDestructive;
  final Widget? icon;
  final bool isLoading;
  final bool autoPop;

  const AppDialogAction({
    required this.label,
    this.value,
    this.onPressed,
    this.isPrimary = false,
    this.isDestructive = false,
    this.icon,
    this.isLoading = false,
    this.autoPop = true,
  });

  /// Factory for a secondary or cancel action pill.
  factory AppDialogAction.cancel({
    required String label,
    T? value,
    VoidCallback? onPressed,
  }) => AppDialogAction<T>(
    label: label,
    value: value,
    onPressed: onPressed,
    isPrimary: false,
    isDestructive: false,
    autoPop: true,
  );

  /// Factory for a destructive action pill (e.g. Delete, Discard).
  factory AppDialogAction.destructive({
    required String label,
    T? value,
    FutureOr<void> Function()? onPressed,
    Widget? icon,
    bool isLoading = false,
    bool autoPop = true,
    bool isPrimary = true,
  }) => AppDialogAction<T>(
    label: label,
    value: value,
    onPressed: onPressed,
    isPrimary: isPrimary,
    isDestructive: true,
    icon: icon,
    isLoading: isLoading,
    autoPop: autoPop,
  );

  /// Factory for a primary action pill (e.g. Save, Create, Confirm).
  factory AppDialogAction.primary({
    required String label,
    T? value,
    FutureOr<void> Function()? onPressed,
    Widget? icon,
    bool isLoading = false,
    bool autoPop = true,
  }) => AppDialogAction<T>(
    label: label,
    value: value,
    onPressed: onPressed,
    isPrimary: true,
    isDestructive: false,
    icon: icon,
    isLoading: isLoading,
    autoPop: autoPop,
  );
}

/// A centralized, theme-adaptive Stitch iOS / Liquid Glass popup modal for CityApp.
///
/// Features:
/// - 24px squircle container with 1.0px hairline perimeter border and theme-adaptive surface.
/// - Liquid glass backdrop blur ([BackdropFilter] sigma 12.0).
/// - Smooth entrance animation (200ms cubic scale + fade via [AppDialog.show]).
/// - Optional top semantic icon badge (destructive red trash/warning or primary info).
/// - Keyboard-safe and small-height resilient scrolling (`SingleChildScrollView` + `ConstrainedBox(maxWidth: 400)`).
/// - Responsive button layout: side-by-side for 2 buttons (auto-stacking on narrow widths)
///   and clean vertical stacking for 3+ buttons (e.g. Save / Discard / Cancel).
class AppDialog<T> extends StatelessWidget {
  final String title;
  final String? message;
  final Widget? content;
  final List<AppDialogAction<T>> actions;
  final IconData? icon;
  final Color? iconColor;
  final Color? iconBackgroundColor;
  final bool solidIconBackground;
  final bool isDestructive;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  const AppDialog({
    super.key,
    required this.title,
    this.message,
    this.content,
    this.actions = const [],
    this.icon,
    this.iconColor,
    this.iconBackgroundColor,
    this.solidIconBackground = false,
    this.isDestructive = false,
    this.maxWidth = 400.0,
    this.padding,
  });

  /// Displays the [AppDialog] with a synchronized 200ms scale + fade entrance animation.
  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    String? message,
    Widget? content,
    List<AppDialogAction<T>> actions = const [],
    IconData? icon,
    Color? iconColor,
    Color? iconBackgroundColor,
    bool solidIconBackground = false,
    bool isDestructive = false,
    bool barrierDismissible = true,
    bool useRootNavigator = true,
    double maxWidth = 400.0,
    EdgeInsetsGeometry? padding,
  }) {
    FocusManager.instance.primaryFocus?.unfocus();

    return showGeneralDialog<T>(
      context: context,
      useRootNavigator: useRootNavigator,
      barrierDismissible: barrierDismissible,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black.withValues(alpha: 0.54),
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (dialogCtx, anim1, anim2) {
        return AppDialog<T>(
          title: title,
          message: message,
          content: content,
          actions: actions,
          icon: icon,
          iconColor: iconColor,
          iconBackgroundColor: iconBackgroundColor,
          solidIconBackground: solidIconBackground,
          isDestructive: isDestructive,
          maxWidth: maxWidth,
          padding: padding,
        );
      },
      transitionBuilder: (dialogCtx, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
    );
  }

  /// Ergonomic one-liner for 2-button confirmations (Delete, Logout, Disconnect).
  ///
  /// Returns `true` if confirmed, `false` if canceled or dismissed.
  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String? confirmLabel,
    String? cancelLabel,
    bool isDestructive = false,
    IconData? icon,
    bool barrierDismissible = true,
    bool useRootNavigator = true,
  }) async {
    final effectiveCancel = cancelLabel ?? context.l10n.cancel;
    final effectiveConfirm =
        confirmLabel ??
        (isDestructive ? context.l10n.delete : context.l10n.confirm);

    final result = await show<bool>(
      context,
      title: title,
      message: message,
      icon: icon ?? (isDestructive ? AppIcons.trash : AppIcons.statusInfo),
      isDestructive: isDestructive,
      barrierDismissible: barrierDismissible,
      useRootNavigator: useRootNavigator,
      actions: [
        AppDialogAction.cancel(label: effectiveCancel, value: false),
        if (isDestructive)
          AppDialogAction.destructive(
            label: effectiveConfirm,
            value: true,
            isPrimary: true,
          )
        else
          AppDialogAction.primary(label: effectiveConfirm, value: true),
      ],
    );

    return result ?? false;
  }

  /// Centralized destructive logout confirmation dialog.
  static Future<bool> confirmLogout(
    BuildContext context, {
    VoidCallback? onConfirmed,
  }) async {
    final l10n = context.l10n;
    final confirmed = await confirm(
      context,
      title: l10n.logoutConfirmTitle,
      message: l10n.logoutConfirmMessage,
      confirmLabel: l10n.logout,
      cancelLabel: l10n.cancel,
      isDestructive: true,
      icon: AppIcons.logout,
    );
    if (confirmed && onConfirmed != null) {
      onConfirmed();
    }
    return confirmed;
  }

  /// Ergonomic one-liner for 3-button decisions (e.g. Save / Discard / Cancel).
  static Future<T?> threeChoice<T>(
    BuildContext context, {
    required String title,
    String? message,
    Widget? content,
    AppDialogAction<T>? primaryAction,
    AppDialogAction<T>? secondaryAction,
    AppDialogAction<T>? cancelAction,
    String? primaryLabel,
    T? primaryValue,
    String? secondaryLabel,
    T? secondaryValue,
    bool isSecondaryDestructive = false,
    String? cancelLabel,
    T? cancelValue,
    IconData? icon,
    Color? iconColor,
    Color? iconBackgroundColor,
    bool barrierDismissible = true,
    bool useRootNavigator = true,
  }) {
    final effectivePrimary =
        primaryAction ??
        AppDialogAction<T>.primary(
          label: primaryLabel ?? context.l10n.save,
          value: primaryValue,
        );

    final effectiveSecondary =
        secondaryAction ??
        (isSecondaryDestructive
            ? AppDialogAction<T>.destructive(
                label: secondaryLabel ?? context.l10n.discard,
                value: secondaryValue,
                isPrimary: false,
              )
            : AppDialogAction<T>(
                label: secondaryLabel ?? 'Secondary',
                value: secondaryValue,
              ));

    final effectiveCancel =
        cancelAction ??
        AppDialogAction<T>.cancel(
          label: cancelLabel ?? context.l10n.cancel,
          value: cancelValue,
        );

    return show<T>(
      context,
      title: title,
      message: message,
      content: content,
      icon: icon,
      iconColor: iconColor,
      iconBackgroundColor: iconBackgroundColor,
      barrierDismissible: barrierDismissible,
      useRootNavigator: useRootNavigator,
      actions: [effectivePrimary, effectiveSecondary, effectiveCancel],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final resolvedIconColor =
        iconColor ??
        (isDestructive ? theme.colorScheme.error : theme.colorScheme.primary);
    final resolvedIconBgColor = solidIconBackground
        ? (iconBackgroundColor ?? resolvedIconColor)
        : (iconBackgroundColor ??
              (isDestructive
                  ? theme.colorScheme.error.withValues(alpha: 0.12)
                  : theme.colorScheme.primary.withValues(alpha: 0.12)));

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: theme.dividerColor, width: 1.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: padding ?? const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (icon != null) ...[
                      Center(
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: resolvedIconBgColor,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(icon, color: resolvedIconColor, size: 28),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (message != null && message!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        message!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.textTheme.bodyMedium?.color?.withValues(
                            alpha: 0.75,
                          ),
                        ),
                      ),
                    ],
                    if (content != null) ...[
                      const SizedBox(height: 16),
                      content!,
                    ],
                    if (actions.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      _buildActions(context),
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

  Widget _buildActions(BuildContext context) {
    if (actions.length == 1) {
      return _buildActionButton(context, actions.first, isFullWidth: true);
    }

    if (actions.length == 2) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final textScale = MediaQuery.textScalerOf(context).scale(1.0);
          final isNarrow = constraints.maxWidth < 260 || textScale > 1.25;

          if (isNarrow) {
            // Stack vertically on narrow views with primary/destructive first
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildActionButton(context, actions[1], isFullWidth: true),
                const SizedBox(height: 8),
                _buildActionButton(context, actions[0], isFullWidth: true),
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: _buildActionButton(context, actions[0])),
              const SizedBox(width: 12),
              Expanded(child: _buildActionButton(context, actions[1])),
            ],
          );
        },
      );
    }

    // 3 or more actions: Stack vertically (iOS Apple HIG style)
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < actions.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _buildActionButton(context, actions[i], isFullWidth: true),
        ],
      ],
    );
  }

  Widget _buildActionButton(
    BuildContext context,
    AppDialogAction<T> action, {
    bool isFullWidth = false,
  }) {
    final theme = Theme.of(context);

    Color backgroundColor;
    Color foregroundColor;
    BorderSide? side;

    if (action.isDestructive) {
      if (action.isPrimary) {
        backgroundColor = theme.colorScheme.error;
        foregroundColor = Colors.white;
        side = BorderSide.none;
      } else {
        backgroundColor = theme.colorScheme.error.withValues(alpha: 0.10);
        foregroundColor = theme.colorScheme.error;
        side = BorderSide(
          color: theme.colorScheme.error.withValues(alpha: 0.30),
          width: 1.0,
        );
      }
    } else if (action.isPrimary) {
      backgroundColor = theme.colorScheme.primary;
      foregroundColor = theme.colorScheme.onPrimary;
      side = BorderSide.none;
    } else {
      // Secondary / Cancel
      backgroundColor = Colors.transparent;
      foregroundColor = theme.colorScheme.onSurface;
      side = BorderSide(color: theme.dividerColor, width: 1.0);
    }

    VoidCallback? onTap;
    if (!action.isLoading) {
      onTap = () async {
        if (action.autoPop && context.mounted) {
          Navigator.of(context, rootNavigator: true).pop(action.value);
        }
        if (action.onPressed != null) {
          await action.onPressed!();
        }
      };
    }

    final buttonContent = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (action.isLoading) ...[
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2.0,
              valueColor: AlwaysStoppedAnimation<Color>(foregroundColor),
            ),
          ),
          const SizedBox(width: 8),
        ] else if (action.icon != null) ...[
          IconTheme(
            data: IconThemeData(color: foregroundColor, size: 18),
            child: action.icon!,
          ),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            action.label,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: theme.textTheme.labelLarge?.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );

    return SizedBox(
      height: 44,
      width: isFullWidth ? double.infinity : null,
      child: Material(
        color: backgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: side,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(child: buttonContent),
          ),
        ),
      ),
    );
  }
}
