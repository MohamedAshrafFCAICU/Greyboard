import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n_extension.dart';
import '../layout_manager/app_layout.dart';
import '../theme/theme.dart';
import '../widgets/app_brand_logo.dart';
import '../widgets/glass_navigation_bar.dart';
import '../widgets/swap_theme_icon.dart';

/// Primary adaptive application shell managing navigation across shell branches.
///
/// Implements dual topology:
/// - `< 1024px`: Floating [GlassNavigationBar] with soft keyboard auto-retreat
///   and double-swipe / bottom-overscroll auto-collapse.
/// - `>= 1024px`: Permanent desktop sidebar panel.
class MainAppShell extends StatefulWidget {
  const MainAppShell({
    required this.navigationShell,
    this.items,
    this.drawer,
    this.topBarActions = const [],
    this.sidebarFooter,
    super.key,
  });

  final StatefulNavigationShell navigationShell;
  final List<GlassNavigationItem>? items;
  final Widget? drawer;
  final List<Widget> topBarActions;
  final Widget? sidebarFooter;

  @override
  State<MainAppShell> createState() => _MainAppShellState();
}

class _MainAppShellState extends State<MainAppShell> {
  bool _isBottomNavCollapsed = false;
  bool _collapsedManually = false;
  bool _wasAtBottomOnScrollStart = false;
  int _bottomSwipeCount = 0;
  DateTime? _lastBottomSwipeTime;
  double _accumulatedDownwardAtBottomDelta = 0.0;
  double _accumulatedUpwardDelta = 0.0;
  bool _hasCountedCurrentGesture = false;

  void toggleBottomNavCollapse() {
    _bottomSwipeCount = 0;
    _lastBottomSwipeTime = null;
    _wasAtBottomOnScrollStart = false;
    _accumulatedDownwardAtBottomDelta = 0.0;
    _accumulatedUpwardDelta = 0.0;
    setState(() {
      final nextCollapsed = !_isBottomNavCollapsed;
      _isBottomNavCollapsed = nextCollapsed;
      _collapsedManually = nextCollapsed;
    });
  }

  bool _onScrollNotification(ScrollNotification notification) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 1024;
    if (isDesktop || notification.metrics.axis != Axis.vertical) {
      return false;
    }

    if (notification is ScrollStartNotification) {
      if (notification.dragDetails != null) {
        _hasCountedCurrentGesture = false;
        _wasAtBottomOnScrollStart =
            notification.metrics.pixels >=
            (notification.metrics.maxScrollExtent - 4.0);
        _accumulatedDownwardAtBottomDelta = 0.0;
        _accumulatedUpwardDelta = 0.0;
      }
    } else if (notification is ScrollUpdateNotification ||
        notification is OverscrollNotification) {
      final double scrollDelta = notification is ScrollUpdateNotification
          ? (notification.scrollDelta ?? 0.0)
          : 0.0;
      final double overscrollDelta = notification is OverscrollNotification
          ? notification.overscroll
          : 0.0;

      final bool isDownwardMotion = scrollDelta > 0.0 || overscrollDelta > 0.0;
      final bool isUpwardMotion = scrollDelta < -2.0 || overscrollDelta < -2.0;

      if (isDownwardMotion) {
        _accumulatedUpwardDelta = 0.0;
      }

      if (isUpwardMotion) {
        _wasAtBottomOnScrollStart = false;
        _accumulatedDownwardAtBottomDelta = 0.0;
        _bottomSwipeCount = 0;
        _lastBottomSwipeTime = null;
      }

      final bool isDragged =
          (notification is ScrollUpdateNotification &&
              notification.dragDetails != null) ||
          (notification is OverscrollNotification &&
              notification.dragDetails != null);

      if (!_isBottomNavCollapsed &&
          isDragged &&
          !_hasCountedCurrentGesture &&
          _wasAtBottomOnScrollStart) {
        final bool isAtBottom =
            notification.metrics.pixels >=
            (notification.metrics.maxScrollExtent - 4.0);
        if (overscrollDelta > 0.0) {
          _accumulatedDownwardAtBottomDelta += overscrollDelta;
        } else if (scrollDelta > 0.0 && isAtBottom) {
          _accumulatedDownwardAtBottomDelta += scrollDelta;
        }

        if (_accumulatedDownwardAtBottomDelta >= 16.0) {
          _hasCountedCurrentGesture = true;
          final now = DateTime.now();
          if (_lastBottomSwipeTime == null ||
              now.difference(_lastBottomSwipeTime!) >
                  const Duration(milliseconds: 2500)) {
            _bottomSwipeCount = 1;
          } else {
            _bottomSwipeCount++;
          }
          _lastBottomSwipeTime = now;

          if (_bottomSwipeCount >= 2) {
            _bottomSwipeCount = 0;
            _lastBottomSwipeTime = null;
            _collapsedManually = false;
            setState(() => _isBottomNavCollapsed = true);
          }
        }
      }

      if (_isBottomNavCollapsed && !_collapsedManually && isDragged) {
        var upwardDelta = 0.0;
        if (scrollDelta < 0.0) {
          upwardDelta = -scrollDelta;
        } else if (overscrollDelta < -2.0) {
          upwardDelta = -overscrollDelta;
        }

        if (upwardDelta > 0.0) {
          _accumulatedUpwardDelta += upwardDelta;
          if (_accumulatedUpwardDelta >= 40.0) {
            setState(() {
              _isBottomNavCollapsed = false;
              _collapsedManually = false;
              _bottomSwipeCount = 0;
              _lastBottomSwipeTime = null;
              _accumulatedUpwardDelta = 0.0;
            });
          }
        }
      }
    } else if (notification is ScrollEndNotification) {
      _wasAtBottomOnScrollStart = false;
      _hasCountedCurrentGesture = false;
      _accumulatedDownwardAtBottomDelta = 0.0;
      _accumulatedUpwardDelta = 0.0;
    }

    return false;
  }

  void _onDestinationSelected(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    _bottomSwipeCount = 0;
    _lastBottomSwipeTime = null;
    _wasAtBottomOnScrollStart = false;
    _accumulatedDownwardAtBottomDelta = 0.0;
    _accumulatedUpwardDelta = 0.0;

    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isDesktop = screenWidth >= 1024;
    final currentIndex = widget.navigationShell.currentIndex;
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    final dockItems =
        widget.items ??
        [
          GlassNavigationItem(
            icon: AppIcons.home,
            activeIcon: AppIcons.homeFill,
            label: context.l10n.navHome,
          ),
          GlassNavigationItem(
            icon: AppIcons.settings,
            activeIcon: AppIcons.settingsFill,
            label: context.l10n.navSettings,
          ),
        ];

    if (isDesktop) {
      return Scaffold(
        resizeToAvoidBottomInset: true,
        body: Row(
          children: [
            _DesktopSidebar(
              items: dockItems,
              currentIndex: currentIndex,
              onDestinationSelected: _onDestinationSelected,
              footer: widget.sidebarFooter,
            ),
            Expanded(
              child: Column(
                children: [
                  _buildTopHeader(
                    context,
                    theme,
                    dockItems,
                    currentIndex,
                    showDrawerButton: false,
                  ),
                  Expanded(child: widget.navigationShell),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      resizeToAvoidBottomInset: true,
      drawer: widget.drawer,
      drawerEdgeDragWidth: widget.drawer != null ? screenWidth * 0.3 : null,
      drawerEnableOpenDragGesture: widget.drawer != null,
      appBar: _buildTopHeader(
        context,
        theme,
        dockItems,
        currentIndex,
        showDrawerButton: widget.drawer != null,
      ),
      body: Stack(
        children: [
          // Active Branch Content with double-swipe auto-collapse listener
          NotificationListener<ScrollNotification>(
            onNotification: _onScrollNotification,
            child: widget.navigationShell,
          ),

          // Floating Liquid Glass Navigation Dock with Soft Keyboard Auto-Retreat
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AnimatedSlide(
              offset: isKeyboardOpen ? const Offset(0, 1.5) : Offset.zero,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: AnimatedOpacity(
                opacity: isKeyboardOpen ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 150),
                child: IgnorePointer(
                  ignoring: isKeyboardOpen,
                  child: GlassNavigationBar(
                    items: dockItems,
                    currentIndex: currentIndex,
                    onItemSelected: _onDestinationSelected,
                    isCollapsed: _isBottomNavCollapsed,
                    onToggleCollapse: toggleBottomNavCollapse,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildTopHeader(
    BuildContext context,
    ThemeData theme,
    List<GlassNavigationItem> items,
    int currentIndex, {
    required bool showDrawerButton,
  }) {
    final activeItem = (currentIndex >= 0 && currentIndex < items.length)
        ? items[currentIndex]
        : items.first;

    return AppBar(
      titleSpacing: showDrawerButton ? AppSpacing.sm : AppSpacing.lg,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      automaticallyImplyLeading: false,
      leadingWidth: showDrawerButton ? 56 : null,
      leading: showDrawerButton
          ? Builder(
              builder: (drawerContext) {
                return IconButton(
                  icon: Icon(
                    AppIcons.sidebarToggle,
                    size: 22,
                    color: theme.colorScheme.onSurface,
                  ),
                  tooltip: context.l10n.sidebarMenuTooltip,
                  onPressed: () => Scaffold.of(drawerContext).openDrawer(),
                );
              },
            )
          : null,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            activeItem.activeIcon ?? activeItem.icon,
            size: 20,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: AppSpacing.xs + 2),
          Flexible(
            child: Text(
              activeItem.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
          ),
        ],
      ),
      actions: [
        ...widget.topBarActions,
        const SwapThemeIcon(),
        const SizedBox(width: AppSpacing.xs),
      ],
    );
  }
}

class _DesktopSidebar extends StatelessWidget {
  final List<GlassNavigationItem> items;
  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget? footer;

  const _DesktopSidebar({
    required this.items,
    required this.currentIndex,
    required this.onDestinationSelected,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: AppLayout.navigationDrawerWidth - 44,
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: BorderDirectional(
          end: BorderSide(color: theme.dividerColor, width: 1.0),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Row(
                  children: [
                    const AppBrandLogo(size: 26),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        context.l10n.appName,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.primary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Divider(color: theme.dividerColor, height: 1),
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final isSelected = index == currentIndex;
                    return Material(
                      color: isSelected
                          ? theme.colorScheme.primary.withValues(alpha: 0.14)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
                        onTap: () => onDestinationSelected(index),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.md,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isSelected
                                    ? (item.activeIcon ?? item.icon)
                                    : item.icon,
                                size: 20,
                                color: isSelected
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? theme.colorScheme.primary
                                        : theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (footer != null) ...[
                Divider(color: theme.dividerColor, height: 1),
                footer!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
