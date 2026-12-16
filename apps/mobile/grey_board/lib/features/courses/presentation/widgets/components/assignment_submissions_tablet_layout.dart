import 'package:material_ui/material_ui.dart';

import '../../../../../core/layout_manager/app_layout.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_refresh_indicator.dart';

/// Tablet (`600px–1023px`) layout for [AssignmentSubmissionsScreen]:
/// centered (`maxWidth: 1200`) generous padding for 2-column grid content.
class AssignmentSubmissionsTabletLayout extends StatelessWidget {
  final Widget header;
  final Widget content;
  final Future<void> Function() onRefresh;

  const AssignmentSubmissionsTabletLayout({
    super.key,
    required this.header,
    required this.content,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return AppRefreshIndicator(
      onRefresh: onRefresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsetsDirectional.fromSTEB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppLayout.subScreenBottomClearance(context),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                const SizedBox(height: AppSpacing.lg),
                content,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
