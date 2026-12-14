import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/shell/feature_sub_screen_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_header_badge.dart';

/// Clean Feature 3A stub destination for `/courses/:courseId` until Feature 3B+
/// builds the full Course Workspace tabs.
class CourseWorkspacePlaceholderScreen extends StatelessWidget {
  final String courseId;

  const CourseWorkspacePlaceholderScreen({super.key, required this.courseId});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return FeatureSubScreenShell(
      title: l10n.courseWorkspaceTitle,
      titleIcon: AppIcons.coursesFill,
      centerContent: true,
      hideMobileTitle: true,
      body: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: AppContentCard(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppHeaderBadge(icon: AppIcons.coursesFill),
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.courseWorkspaceTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.courseWorkspaceStubSubtitle(courseId),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
