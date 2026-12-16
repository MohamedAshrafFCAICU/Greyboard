import 'package:material_ui/material_ui.dart';

import '../../../../../core/layout_manager/app_layout.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_refresh_indicator.dart';

/// Mobile (`< 600px`) layout for [AssignmentSubmissionsScreen]:
/// single-column scrolling header, list/empty state, and pull-to-refresh.
class AssignmentSubmissionsMobileLayout extends StatelessWidget {
  final Widget header;
  final Widget content;
  final Future<void> Function() onRefresh;

  const AssignmentSubmissionsMobileLayout({
    super.key,
    required this.header,
    required this.content,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return AppRefreshIndicator(
      onRefresh: onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppLayout.subScreenBottomClearance(context),
            ),
            sliver: SliverMainAxisGroup(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: header,
                  ),
                ),
                SliverToBoxAdapter(child: content),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
