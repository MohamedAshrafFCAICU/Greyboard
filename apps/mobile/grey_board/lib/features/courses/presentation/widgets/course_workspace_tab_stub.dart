import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_header_badge.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_workspace_tab.dart';
import '../utils/course_ui_helper.dart';

/// Role- and archive-aware placeholder body for workspace tabs pending
/// Step 3B-2 (`Announcements`) and Wave 4+ tabs.
class CourseWorkspaceTabStub extends StatelessWidget {
  final CourseDetail course;
  final CourseWorkspaceTab tab;

  const CourseWorkspaceTabStub({
    super.key,
    required this.course,
    required this.tab,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final tabLabel = CourseUiHelper.localizedTabLabel(tab, l10n);
    final isAnnouncements = tab == CourseWorkspaceTab.announcements;

    final title = isAnnouncements
        ? l10n.courseTabAnnouncementsReadyTitle
        : tabLabel;
    final subtitle = isAnnouncements
        ? l10n.courseTabAnnouncementsReadyBody
        : (course.isInstructorOrCreator
              ? l10n.courseTabPendingBodyInstructor(tabLabel)
              : l10n.courseTabPendingBodyStudent(tabLabel));

    return AppContentCard(
      key: Key('workspace_tab_body_${tab.name}'),
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppHeaderBadge(icon: CourseUiHelper.tabIcon(tab)),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          if (course.isArchived) ...[
            const SizedBox(height: AppSpacing.md),
            Center(
              child: AppStatusBadge(
                label: l10n.courseTabArchivedReadOnlyHint,
                icon: AppIcons.archivedFill,
                variant: AppStatusBadgeVariant.neutral,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
