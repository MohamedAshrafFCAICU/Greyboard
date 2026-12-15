import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// Action descriptor for [AppFloatingActionButton.menu].
class AppFabAction {
  final Key? key;
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool enabled;
  final String? disabledHint;
  final Color? accentBackground;
  final Color? accentForeground;

  const AppFabAction({
    this.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.enabled = true,
    this.disabledHint,
    this.accentBackground,
    this.accentForeground,
  });
}

/// Global Forest Teal Floating Action Button supporting both direct single
/// actions ([AppFloatingActionButton.single]) and animated multi-action menus
/// ([AppFloatingActionButton.menu]).
///
/// Automatically hides when the soft keyboard is open and collapses cleanly on
/// scrim tap, back navigation, or widget disposal.
class AppFloatingActionButton extends StatefulWidget {
  final IconData icon;
  final String? label;
  final String? tooltip;
  final Object? heroTag;
  final VoidCallback? onPressed;
  final List<AppFabAction> actions;
  final bool _isMenu;

  const AppFloatingActionButton.single({
    super.key,
    required this.onPressed,
    this.icon = AppIcons.add,
    this.label,
    this.tooltip,
    this.heroTag,
  }) : actions = const [],
       _isMenu = false;

  const AppFloatingActionButton.menu({
    super.key,
    required this.actions,
    this.icon = AppIcons.add,
    this.label,
    this.tooltip,
    this.heroTag,
  }) : onPressed = null,
       _isMenu = true;

  @override
  State<AppFloatingActionButton> createState() =>
      _AppFloatingActionButtonState();
}

class _AppFloatingActionButtonState extends State<AppFloatingActionButton>
    with SingleTickerProviderStateMixin {
  static const Duration _animDuration = Duration(milliseconds: 200);

  final LayerLink _layerLink = LayerLink();
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  OverlayEntry? _overlayEntry;
  bool _isOpen = false;
  bool _wasKeyboardOpen = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _animDuration);
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _controller.addStatusListener(_handleAnimationStatus);
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && !_isOpen) {
      _removeOverlay();
    }
  }

  @override
  void didUpdateWidget(covariant AppFloatingActionButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isOpen) {
      if (!widget._isMenu || widget.actions.isEmpty) {
        _dismissImmediate();
      } else if (oldWidget.actions != widget.actions) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _overlayEntry?.markNeedsBuild();
        });
      }
    }
  }

  @override
  void deactivate() {
    if (_isOpen || _overlayEntry != null) {
      _isOpen = false;
      _controller.stop();
      final staleEntry = _overlayEntry;
      _overlayEntry = null;
      if (staleEntry != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (staleEntry.mounted) {
            staleEntry.remove();
          }
        });
      }
    }
    super.deactivate();
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleAnimationStatus);
    _removeOverlay();
    _controller.dispose();
    super.dispose();
  }

  void _removeOverlay() {
    final entry = _overlayEntry;
    _overlayEntry = null;
    if (entry != null && entry.mounted) {
      entry.remove();
    }
  }

  void _dismissImmediate() {
    _isOpen = false;
    _controller.reset();
    _removeOverlay();
  }

  void _toggleMenu() {
    if (!widget._isMenu) {
      widget.onPressed?.call();
      return;
    }
    if (_isOpen) {
      _closeMenu();
    } else {
      _openMenu();
    }
  }

  void _openMenu() {
    if (_isOpen || widget.actions.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final overlay = Overlay.maybeOf(context, rootOverlay: false);
    if (overlay == null) return;

    final capturedTheme = Theme.of(context);
    final capturedDirectionality = Directionality.of(context);
    final capturedMediaQuery = MediaQuery.of(context);

    setState(() => _isOpen = true);
    _removeOverlay();
    _overlayEntry = OverlayEntry(
      builder: (_) => _FabMenuOverlay(
        layerLink: _layerLink,
        controller: _controller,
        fadeAnimation: _fadeAnimation,
        actions: widget.actions,
        theme: capturedTheme,
        textDirection: capturedDirectionality,
        mediaQuery: capturedMediaQuery,
        onScrimTap: _closeMenu,
        onActionTap: (action) {
          if (!action.enabled || action.onTap == null) return;
          if (mounted) {
            setState(() => _isOpen = false);
          } else {
            _isOpen = false;
          }
          _controller.reset();
          _removeOverlay();
          action.onTap!.call();
        },
      ),
    );
    overlay.insert(_overlayEntry!);
    _controller.forward(from: 0.0);
  }

  void _closeMenu() {
    if (!_isOpen) return;
    setState(() => _isOpen = false);
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.isDark;
    final isOled = theme.isOled;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    if (isKeyboardOpen && !_wasKeyboardOpen && _isOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _isOpen) {
          setState(_dismissImmediate);
        }
      });
    }
    _wasKeyboardOpen = isKeyboardOpen;

    final bg = isDark ? theme.colorScheme.primary : AppColors.primary;
    final fg = isDark ? theme.colorScheme.onPrimary : Colors.white;
    final hasLabel = widget.label != null && widget.label!.trim().isNotEmpty;
    final maxLabelWidth = (screenWidth - 120.0).clamp(80.0, 200.0);

    final Widget iconWidget = widget._isMenu
        ? AnimatedRotation(
            turns: _isOpen ? 0.125 : 0.0,
            duration: _animDuration,
            curve: Curves.easeOutCubic,
            child: Icon(widget.icon, size: 24.0),
          )
        : Icon(widget.icon, size: 22.0);

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(
        hasLabel ? AppSpacing.radiusPill : AppSpacing.radiusLg,
      ),
      side: isOled
          ? const BorderSide(color: AppColors.oledBorder, width: 1.0)
          : BorderSide.none,
    );

    final fab = hasLabel
        ? FloatingActionButton.extended(
            heroTag: widget.heroTag,
            tooltip: widget.tooltip ?? widget.label,
            onPressed: _toggleMenu,
            backgroundColor: bg,
            foregroundColor: fg,
            elevation: isOled ? 0 : 4,
            highlightElevation: isOled ? 0 : 6,
            shape: shape,
            icon: iconWidget,
            label: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxLabelWidth),
              child: Text(
                widget.label!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: fg,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          )
        : FloatingActionButton(
            heroTag: widget.heroTag,
            tooltip: widget.tooltip,
            onPressed: _toggleMenu,
            backgroundColor: bg,
            foregroundColor: fg,
            elevation: isOled ? 0 : 4,
            highlightElevation: isOled ? 0 : 6,
            shape: shape,
            child: iconWidget,
          );

    return PopScope(
      canPop: !widget._isMenu || !_isOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isOpen) {
          _closeMenu();
        }
      },
      child: CompositedTransformTarget(
        link: _layerLink,
        child: IgnorePointer(
          ignoring: isKeyboardOpen,
          child: AnimatedOpacity(
            opacity: isKeyboardOpen ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            child: AnimatedScale(
              scale: isKeyboardOpen ? 0.8 : 1.0,
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              child: fab,
            ),
          ),
        ),
      ),
    );
  }
}

class _FabMenuOverlay extends StatelessWidget {
  final LayerLink layerLink;
  final AnimationController controller;
  final Animation<double> fadeAnimation;
  final List<AppFabAction> actions;
  final ThemeData theme;
  final TextDirection textDirection;
  final MediaQueryData mediaQuery;
  final VoidCallback onScrimTap;
  final ValueChanged<AppFabAction> onActionTap;

  const _FabMenuOverlay({
    required this.layerLink,
    required this.controller,
    required this.fadeAnimation,
    required this.actions,
    required this.theme,
    required this.textDirection,
    required this.mediaQuery,
    required this.onScrimTap,
    required this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = theme.isDark;
    final isRtl = textDirection == TextDirection.rtl;
    final maxMenuWidth = (mediaQuery.size.width - 32.0).clamp(180.0, 280.0);

    return Theme(
      data: theme,
      child: Directionality(
        textDirection: textDirection,
        child: MediaQuery(
          data: mediaQuery,
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  key: const Key('app_fab_menu_scrim'),
                  behavior: HitTestBehavior.opaque,
                  onTap: onScrimTap,
                  child: FadeTransition(
                    opacity: fadeAnimation,
                    child: Container(
                      color: Colors.black.withValues(
                        alpha: isDark ? 0.50 : 0.28,
                      ),
                    ),
                  ),
                ),
              ),
              CompositedTransformFollower(
                link: layerLink,
                showWhenUnlinked: false,
                targetAnchor: isRtl ? Alignment.topLeft : Alignment.topRight,
                followerAnchor: isRtl
                    ? Alignment.bottomLeft
                    : Alignment.bottomRight,
                offset: const Offset(0, -12),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxMenuWidth),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < actions.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.sm),
                        _buildAnimatedActionItem(
                          actions[i],
                          index: i,
                          total: actions.length,
                          isRtl: isRtl,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedActionItem(
    AppFabAction action, {
    required int index,
    required int total,
    required bool isRtl,
  }) {
    final reverseIndex = total - 1 - index;
    final start = (reverseIndex * 0.12).clamp(0.0, 0.35);
    final itemCurve = CurvedAnimation(
      parent: controller,
      curve: Interval(start, 1.0, curve: Curves.easeOutCubic),
    );

    return FadeTransition(
      opacity: itemCurve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.15),
          end: Offset.zero,
        ).animate(itemCurve),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.95, end: 1.0).animate(itemCurve),
          alignment: isRtl ? Alignment.centerLeft : Alignment.centerRight,
          child: _FabActionPill(
            action: action,
            onTap: () => onActionTap(action),
          ),
        ),
      ),
    );
  }
}

class _FabActionPill extends StatelessWidget {
  final AppFabAction action;
  final VoidCallback onTap;

  const _FabActionPill({required this.action, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.isDark;
    final isOled = theme.isOled;
    final isEnabled = action.enabled && action.onTap != null;

    final cardBg = theme.cardColor;
    final cardBorder = isOled
        ? AppColors.oledBorder
        : (isDark ? theme.colorScheme.outline : AppColors.lightBorder);
    final textPrimary = isOled
        ? AppColors.oledTextPrimary
        : (isDark ? theme.colorScheme.onSurface : AppColors.lightTextPrimary);
    final textSecondary = isOled
        ? AppColors.oledTextSecondary
        : (isDark
              ? theme.colorScheme.onSurfaceVariant
              : AppColors.lightTextSecondary);

    final Color badgeBg;
    final Color badgeFg;
    if (!isEnabled) {
      badgeFg = textSecondary;
      badgeBg = textSecondary.withValues(alpha: isDark ? 0.14 : 0.10);
    } else if (action.accentForeground != null ||
        action.accentBackground != null) {
      badgeFg = action.accentForeground ?? theme.colorScheme.primary;
      badgeBg =
          action.accentBackground ??
          badgeFg.withValues(alpha: isDark ? 0.18 : 0.12);
    } else {
      badgeFg = theme.colorScheme.primary;
      badgeBg = badgeFg.withValues(alpha: isDark ? 0.18 : 0.12);
    }

    final hint = !isEnabled ? action.disabledHint?.trim() : null;

    return Semantics(
      button: true,
      enabled: isEnabled,
      child: Material(
        key: action.key,
        color: cardBg,
        elevation: isOled ? 0 : (isEnabled ? 4 : 1),
        shadowColor: Colors.black26,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          side: BorderSide(color: cardBorder, width: isOled ? 1.0 : 0.8),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isEnabled ? onTap : null,
          child: Opacity(
            opacity: isEnabled ? 1.0 : 0.58,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.sm + 4,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36.0,
                    height: 36.0,
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusSm + 2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(action.icon, size: 18.0, color: badgeFg),
                  ),
                  const SizedBox(width: AppSpacing.sm + 2),
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          action.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: isEnabled ? textPrimary : textSecondary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (hint != null && hint.isNotEmpty) ...[
                          const SizedBox(height: 1),
                          Text(
                            hint,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: textSecondary,
                              fontSize: 11.0,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (!isEnabled) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Icon(AppIcons.lock, size: 14.0, color: textSecondary),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
