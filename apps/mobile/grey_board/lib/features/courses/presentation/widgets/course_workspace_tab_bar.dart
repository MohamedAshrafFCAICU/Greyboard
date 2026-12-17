import 'package:flutter/foundation.dart' show mapEquals;
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../domain/entities/course_enums.dart';
import '../../domain/entities/course_workspace_tab.dart';
import '../utils/course_ui_helper.dart';
import 'live_session_pulse_dot.dart';

/// Pinned horizontal workspace tab bar delegate for [CustomScrollView].
class CourseWorkspaceTabBarDelegate extends SliverPersistentHeaderDelegate {
  final CourseWorkspaceTab activeTab;
  final CourseUserRole userRole;
  final ValueChanged<CourseWorkspaceTab> onTabSelected;
  final ScrollController? scrollController;
  final double height;
  final Map<CourseWorkspaceTab, int> tabCounts;
  final bool hasActiveLiveSession;

  const CourseWorkspaceTabBarDelegate({
    required this.activeTab,
    required this.userRole,
    required this.onTabSelected,
    this.scrollController,
    this.height = 56.0,
    this.tabCounts = const <CourseWorkspaceTab, int>{},
    this.hasActiveLiveSession = false,
  });

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return CourseWorkspaceTabBar(
      activeTab: activeTab,
      userRole: userRole,
      onTabSelected: onTabSelected,
      scrollController: scrollController,
      height: height,
      tabCounts: tabCounts,
      hasActiveLiveSession: hasActiveLiveSession,
    );
  }

  @override
  bool shouldRebuild(covariant CourseWorkspaceTabBarDelegate oldDelegate) {
    return oldDelegate.activeTab != activeTab ||
        oldDelegate.userRole != userRole ||
        oldDelegate.scrollController != scrollController ||
        oldDelegate.height != height ||
        oldDelegate.hasActiveLiveSession != hasActiveLiveSession ||
        !mapEquals(oldDelegate.tabCounts, tabCounts);
  }
}

/// Horizontal scrollable monochrome tab bar with [ClampingScrollPhysics] so
/// horizontal swipes never conflict with vertical pull-to-refresh gestures.
class CourseWorkspaceTabBar extends StatelessWidget {
  final CourseWorkspaceTab activeTab;
  final CourseUserRole userRole;
  final ValueChanged<CourseWorkspaceTab> onTabSelected;
  final ScrollController? scrollController;
  final double height;
  final Map<CourseWorkspaceTab, int> tabCounts;
  final bool hasActiveLiveSession;

  const CourseWorkspaceTabBar({
    super.key,
    required this.activeTab,
    required this.userRole,
    required this.onTabSelected,
    this.scrollController,
    this.height = 56.0,
    this.tabCounts = const <CourseWorkspaceTab, int>{},
    this.hasActiveLiveSession = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final tabs = CourseWorkspaceTab.visibleTabsFor(userRole);
    final isOled = theme.isOled;
    final barBg = isOled
        ? AppColors.oledBackground
        : theme.scaffoldBackgroundColor;

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: barBg,
        border: Border(
          bottom: BorderSide(color: theme.dividerColor, width: 1.0),
        ),
      ),
      child: ListView.separated(
        key: const PageStorageKey<String>('course_workspace_tab_bar_scroll'),
        controller: scrollController,
        scrollDirection: Axis.horizontal,
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs + 2,
        ),
        itemCount: tabs.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs + 2),
        itemBuilder: (context, index) {
          final tab = tabs[index];
          final isSelected = tab == activeTab;
          return _WorkspaceTabPill(
            key: Key('workspace_tab_${tab.name}'),
            countKey: Key('workspace_tab_count_${tab.name}'),
            icon: CourseUiHelper.tabIcon(tab),
            label: CourseUiHelper.localizedTabLabel(tab, l10n),
            count: tabCounts[tab],
            showLivePulse:
                tab == CourseWorkspaceTab.liveSessions && hasActiveLiveSession,
            isSelected: isSelected,
            onTap: () => onTabSelected(tab),
          );
        },
      ),
    );
  }
}

class _WorkspaceTabPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final int? count;
  final Key countKey;
  final bool showLivePulse;
  final bool isSelected;
  final VoidCallback onTap;

  const _WorkspaceTabPill({
    super.key,
    required this.icon,
    required this.label,
    required this.countKey,
    this.count,
    this.showLivePulse = false,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOled = theme.isOled;
    final selectedBg = theme.colorScheme.primary;
    final selectedFg = theme.colorScheme.onPrimary;
    final unselectedBg = isOled
        ? AppColors.oledCard
        : theme.colorScheme.surface;
    final unselectedFg = theme.colorScheme.onSurfaceVariant;
    final countBg = isSelected
        ? selectedFg.withValues(alpha: 0.18)
        : (isOled
              ? AppColors.oledSurfaceElevated
              : theme.colorScheme.surfaceContainerHighest);
    final countFg = isSelected ? selectedFg : unselectedFg;

    return Material(
      color: isSelected ? selectedBg : unselectedBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        side: BorderSide(
          color: isSelected ? selectedBg : theme.dividerColor,
          width: 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 8.0,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? selectedFg : unselectedFg,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                maxLines: 1,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? selectedFg : unselectedFg,
                ),
              ),
              if (showLivePulse) ...[
                const SizedBox(width: 6),
                LiveSessionPulseDot(
                  key: const Key('workspace_tab_live_pulse'),
                  color: theme.colorScheme.error,
                  size: 7.0,
                ),
              ],
              if (count != null) ...[
                const SizedBox(width: 6),
                Container(
                  key: countKey,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6.0,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: countBg,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                  child: Text(
                    '\u2066$count\u2069',
                    maxLines: 1,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 11.0,
                      fontWeight: FontWeight.w700,
                      color: countFg,
                      height: 1.1,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
