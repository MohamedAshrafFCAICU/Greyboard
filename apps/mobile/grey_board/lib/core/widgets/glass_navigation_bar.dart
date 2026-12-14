import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../l10n/l10n_extension.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/glass_theme.dart';

class GlassNavigationItem {
  const GlassNavigationItem({
    required this.icon,
    this.activeIcon,
    required this.label,
  });

  final IconData icon;
  final IconData? activeIcon;
  final String label;
}

/// Liquid Glass navigation bar utilizing [GlassTheme], [BackdropFilter],
/// a translucent tint, hairline perimeter border, top-edge specular highlight sheen,
/// and safe-area aware layout with expandable selected tab pill capsules.
class GlassNavigationBar extends StatefulWidget {
  const GlassNavigationBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onItemSelected,
    this.height = 68,
    this.margin,
    this.isCollapsed = false,
    this.onToggleCollapse,
  });

  final List<GlassNavigationItem> items;
  final int currentIndex;
  final ValueChanged<int> onItemSelected;
  final double height;
  final EdgeInsetsGeometry? margin;

  /// Whether the bar is currently collapsed into a compact floating pill.
  final bool isCollapsed;

  /// Callback invoked when the user taps or swipes vertically to toggle the
  /// collapse/expand state.
  final VoidCallback? onToggleCollapse;

  @override
  State<GlassNavigationBar> createState() => _GlassNavigationBarState();
}

class _GlassNavigationBarState extends State<GlassNavigationBar> {
  double _dragDelta = 0.0;
  bool _didTriggerDragToggle = false;

  void _resetDrag() {
    _dragDelta = 0.0;
    _didTriggerDragToggle = false;
  }

  void _handleCollapsedVerticalDragUpdate(DragUpdateDetails details) {
    if (!widget.isCollapsed ||
        _didTriggerDragToggle ||
        widget.onToggleCollapse == null) {
      return;
    }
    _dragDelta += details.delta.dy;
    if (_dragDelta <= -16.0) {
      _didTriggerDragToggle = true;
      widget.onToggleCollapse?.call();
    }
  }

  void _handleCollapsedVerticalDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0.0;
    if (widget.isCollapsed &&
        !_didTriggerDragToggle &&
        widget.onToggleCollapse != null &&
        velocity <= -150.0) {
      _didTriggerDragToggle = true;
      widget.onToggleCollapse?.call();
    }
    _resetDrag();
  }

  void _handleExpandedVerticalDragUpdate(DragUpdateDetails details) {
    if (widget.isCollapsed ||
        _didTriggerDragToggle ||
        widget.onToggleCollapse == null) {
      return;
    }
    _dragDelta += details.delta.dy;
    if (_dragDelta >= 40.0) {
      _didTriggerDragToggle = true;
      widget.onToggleCollapse?.call();
    }
  }

  void _handleExpandedVerticalDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0.0;
    if (!widget.isCollapsed &&
        !_didTriggerDragToggle &&
        widget.onToggleCollapse != null &&
        velocity >= 300.0) {
      _didTriggerDragToggle = true;
      widget.onToggleCollapse?.call();
    }
    _resetDrag();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final glass =
        theme.extension<GlassTheme>() ?? GlassTheme.fromScheme(scheme);
    final width = MediaQuery.sizeOf(context).width;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final bottomMargin = bottomInset > 0 ? bottomInset + 12.0 : 16.0;
    final effectiveMargin =
        widget.margin ?? EdgeInsets.only(bottom: bottomMargin);

    final isValidIndex =
        widget.currentIndex >= 0 && widget.currentIndex < widget.items.length;
    final activeItem = isValidIndex ? widget.items[widget.currentIndex] : null;
    final activeIcon = activeItem != null
        ? (activeItem.activeIcon ?? activeItem.icon)
        : AppIcons.home;

    final expandedWidth = (width - 32.0).clamp(200.0, 520.0);
    final targetWidth = widget.isCollapsed ? 96.0 : expandedWidth;
    final targetHeight = widget.isCollapsed ? 46.0 : widget.height;
    final pillRadius = BorderRadius.circular(28);

    return Padding(
      padding: effectiveMargin,
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1.0,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: pillRadius,
            boxShadow: glass.shadow,
          ),
          child: ClipRRect(
            borderRadius: pillRadius,
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: glass.blurSigma,
                sigmaY: glass.blurSigma,
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                width: targetWidth,
                height: targetHeight,
                decoration: BoxDecoration(
                  color: glass.tint,
                  borderRadius: pillRadius,
                  border: Border.all(color: glass.border, width: 0.8),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      glass.highlight,
                      glass.highlight.withValues(alpha: 0),
                    ],
                    stops: const [0.0, 0.45],
                  ),
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                      scale: Tween<double>(
                        begin: 0.92,
                        end: 1.0,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: widget.isCollapsed
                      ? _buildCollapsedCapsule(context, scheme, activeIcon)
                      : _buildExpandedDock(context, scheme, expandedWidth),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCollapsedCapsule(
    BuildContext context,
    ColorScheme scheme,
    IconData activeIcon,
  ) {
    final expandLabel = context.l10n.expandNavBar;
    return Semantics(
      button: true,
      label: expandLabel,
      child: Tooltip(
        message: expandLabel,
        child: GestureDetector(
          key: const ValueKey('collapsed_nav_bar'),
          behavior: HitTestBehavior.opaque,
          onTap: widget.onToggleCollapse,
          onVerticalDragStart: (_) => _resetDrag(),
          onVerticalDragCancel: _resetDrag,
          onVerticalDragUpdate: _handleCollapsedVerticalDragUpdate,
          onVerticalDragEnd: _handleCollapsedVerticalDragEnd,
          child: SizedBox(
            width: 96.0,
            height: 46.0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(activeIcon, size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                Icon(
                  AppIcons.chevronUp,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExpandedDock(
    BuildContext context,
    ColorScheme scheme,
    double expandedWidth,
  ) {
    final minimizeLabel = context.l10n.minimizeNavBar;
    return SizedBox(
      key: const ValueKey('expanded_nav_bar'),
      width: expandedWidth,
      height: widget.height,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onVerticalDragStart: (_) => _resetDrag(),
        onVerticalDragCancel: _resetDrag,
        onVerticalDragUpdate: _handleExpandedVerticalDragUpdate,
        onVerticalDragEnd: _handleExpandedVerticalDragEnd,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          child: SizedBox(
            width: expandedWidth,
            height: widget.height,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  ...List.generate(widget.items.length, (index) {
                    final item = widget.items[index];
                    final selected = index == widget.currentIndex;

                    return Expanded(
                      flex: selected ? 2 : 1,
                      child: _NavigationItem(
                        item: item,
                        selected: selected,
                        colorScheme: scheme,
                        onTap: () => widget.onItemSelected(index),
                      ),
                    );
                  }),
                  if (widget.onToggleCollapse != null) ...[
                    Semantics(
                      button: true,
                      label: minimizeLabel,
                      child: Tooltip(
                        message: minimizeLabel,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: widget.onToggleCollapse,
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Icon(
                                AppIcons.chevronDown,
                                size: 18,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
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

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.item,
    required this.selected,
    required this.colorScheme,
    required this.onTap,
  });

  final GlassNavigationItem item;
  final bool selected;
  final ColorScheme colorScheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? colorScheme.primary : colorScheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.symmetric(
              horizontal: selected ? 10 : 6,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? colorScheme.primary.withValues(alpha: 0.14)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(18),
            ),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selected ? (item.activeIcon ?? item.icon) : item.icon,
                    size: 22,
                    color: color,
                  ),
                  if (selected) ...[
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        softWrap: false,
                        textScaler: MediaQuery.textScalerOf(context)
                            .clamp(maxScaleFactor: 1.2),
                        style: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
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
