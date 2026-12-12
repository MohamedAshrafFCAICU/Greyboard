import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n_extension.dart';
import '../layout_manager/app_layout.dart';
import '../theme/theme.dart';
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
    super.key,
  });

  final StatefulNavigationShell navigationShell;
  final List<GlassNavigationItem>? items;
  final Widget? drawer;

  @override
  State<MainAppShell> createState() => _MainAppShellState();
}

class _MainAppShellState extends State<MainAppShell> {
  bool _isBottomNavCollapsed = false;
  bool _wasAtBottomOnScrollStart = false;
  int _bottomSwipeCount = 0;
  DateTime? _lastBottomSwipeTime;
  double _accumulatedUpwardDelta = 0.0;
  bool _hasCountedCurrentGesture = false;

  void toggleBottomNavCollapse() {
    _bottomSwipeCount = 0;
    _wasAtBottomOnScrollStart = false;
    _accumulatedUpwardDelta = 0.0;
    setState(() => _isBottomNavCollapsed = !_isBottomNavCollapsed);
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
        _accumulatedUpwardDelta = 0.0;
      }
    } else if (notification is ScrollUpdateNotification ||
        notification is OverscrollNotification) {
      final bool isOverscrollDown =
          notification is OverscrollNotification &&
          notification.dragDetails != null &&
          notification.overscroll > 4.0;
      final bool isScrollUpdateDownAtBottom =
          notification is ScrollUpdateNotification &&
          notification.dragDetails != null &&
          (notification.scrollDelta ?? 0) > 4.0 &&
          notification.metrics.pixels >=
              (notification.metrics.maxScrollExtent - 2.0);

      if (isOverscrollDown || isScrollUpdateDownAtBottom) {
        if (notification.metrics.maxScrollExtent > 0) {
          if (_wasAtBottomOnScrollStart) {
            if (!_isBottomNavCollapsed) {
              setState(() => _isBottomNavCollapsed = true);
            }
          }
        } else {
          if (!_hasCountedCurrentGesture) {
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
              if (!_isBottomNavCollapsed) {
                setState(() => _isBottomNavCollapsed = true);
              }
              _bottomSwipeCount = 0;
            }
          }
        }
      }

      if (notification is ScrollUpdateNotification &&
          (notification.scrollDelta ?? 0) < -2.0) {
        _wasAtBottomOnScrollStart = false;
      }

      if (_isBottomNavCollapsed &&
          notification is ScrollUpdateNotification &&
          notification.dragDetails != null) {
        final delta = notification.scrollDelta ?? 0.0;
        if (delta < 0 &&
            notification.metrics.pixels <
                notification.metrics.maxScrollExtent) {
          _accumulatedUpwardDelta += -delta;
          if (_accumulatedUpwardDelta >= 18.0) {
            setState(() {
              _isBottomNavCollapsed = false;
              _bottomSwipeCount = 0;
              _accumulatedUpwardDelta = 0.0;
            });
          }
        }
      }
    } else if (notification is ScrollEndNotification) {
      _wasAtBottomOnScrollStart = false;
      _hasCountedCurrentGesture = false;
      _accumulatedUpwardDelta = 0.0;
    }

    return false;
  }

  void _onDestinationSelected(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    _bottomSwipeCount = 0;
    _wasAtBottomOnScrollStart = false;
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
                return Center(
                  child: Tooltip(
                    message: context.l10n.sidebarMenuTooltip,
                    child: Material(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusSm + 2,
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusSm + 2,
                        ),
                        onTap: () {
                          Scaffold.of(drawerContext).openDrawer();
                        },
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusSm + 2,
                            ),
                            border: Border.all(
                              color: theme.dividerColor,
                              width: 1.0,
                            ),
                          ),
                          child: const Icon(AppIcons.sidebarToggle, size: 20),
                        ),
                      ),
                    ),
                  ),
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
      actions: const [
        SwapThemeIcon(),
        SizedBox(width: AppSpacing.xs),
      ],
    );
  }
}

class _DesktopSidebar extends StatelessWidget {
  final List<GlassNavigationItem> items;
  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  const _DesktopSidebar({
    required this.items,
    required this.currentIndex,
    required this.onDestinationSelected,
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
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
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
          ],
        ),
      ),
    );
  }
}
