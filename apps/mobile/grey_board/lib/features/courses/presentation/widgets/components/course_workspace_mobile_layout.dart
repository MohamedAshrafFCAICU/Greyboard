import 'package:material_ui/material_ui.dart';

import '../../../../../core/layout_manager/app_layout.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/media_url_resolver.dart';
import '../../../../../core/widgets/app_refresh_indicator.dart';
import '../../../domain/entities/course_detail.dart';
import '../../../domain/entities/course_workspace_tab.dart';
import '../course_workspace_banner.dart';
import '../course_workspace_tab_bar.dart';
import '../course_workspace_tab_stub.dart';

/// Mobile (`< 600px`) course workspace layout with collapsible hero banner and
/// pinned 7-tab bar inside a single [CustomScrollView].
class CourseWorkspaceMobileLayout extends StatelessWidget {
  final CourseDetail course;
  final CourseWorkspaceTab activeTab;
  final ValueChanged<CourseWorkspaceTab> onTabSelected;
  final Future<void> Function() onRefresh;
  final MediaUrlResolver? mediaUrlResolver;
  final Widget? tabBodyOverride;
  final Widget? tabSliverOverride;
  final Widget? offlineAction;
  final ScrollController? scrollController;
  final ScrollController? tabBarScrollController;
  final Map<CourseWorkspaceTab, int> tabCounts;
  final bool hasActiveLiveSession;

  const CourseWorkspaceMobileLayout({
    super.key,
    required this.course,
    required this.activeTab,
    required this.onTabSelected,
    required this.onRefresh,
    this.mediaUrlResolver,
    this.tabBodyOverride,
    this.tabSliverOverride,
    this.offlineAction,
    this.scrollController,
    this.tabBarScrollController,
    this.tabCounts = const <CourseWorkspaceTab, int>{},
    this.hasActiveLiveSession = false,
  });

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final tabBarHeight = textScale > 1.1 ? 62.0 : 56.0;

    return AppRefreshIndicator(
      notificationPredicate: (n) => n.depth == 0,
      onRefresh: onRefresh,
      child: CustomScrollView(
        key: const PageStorageKey<String>('course_workspace_scroll_mobile'),
        controller: scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.md,
            ),
            sliver: SliverToBoxAdapter(
              child: CourseWorkspaceBanner(
                course: course,
                mediaUrlResolver: mediaUrlResolver,
                compact: true,
                offlineAction: offlineAction,
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: CourseWorkspaceTabBarDelegate(
              activeTab: activeTab,
              userRole: course.userRole,
              onTabSelected: onTabSelected,
              scrollController: tabBarScrollController,
              height: tabBarHeight,
              tabCounts: tabCounts,
              hasActiveLiveSession: hasActiveLiveSession,
            ),
          ),
          SliverPadding(
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppLayout.subScreenBottomClearance(context),
            ),
            sliver:
                tabSliverOverride ??
                SliverToBoxAdapter(
                  child:
                      tabBodyOverride ??
                      CourseWorkspaceTabStub(course: course, tab: activeTab),
                ),
          ),
        ],
      ),
    );
  }
}
