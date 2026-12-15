import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_popup_menu.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../../core/widgets/app_user_avatar.dart';
import '../../domain/entities/course_attendance.dart';
import '../utils/attendance_ui_helper.dart';

enum _TopicAction { reissueQr, publishGrades, deleteTopic }

/// Collapsible Instructor/Creator attendance topic card with `220ms`
/// `AnimatedSize` + `ClipRect` + `AnimatedRotation` and student check-in rows.
class AttendanceTopicCard extends StatelessWidget {
  final AttendanceTopic topic;
  final bool isExpanded;
  final bool canManage;
  final bool isBusy;
  final Set<String> busyScanIds;
  final VoidCallback onToggleExpand;
  final VoidCallback onReissueQr;
  final VoidCallback onAddStudent;
  final VoidCallback onPublishGrades;
  final VoidCallback onDeleteTopic;
  final ValueChanged<AttendanceScan> onRemoveScan;

  const AttendanceTopicCard({
    super.key,
    required this.topic,
    required this.isExpanded,
    required this.canManage,
    this.isBusy = false,
    this.busyScanIds = const <String>{},
    required this.onToggleExpand,
    required this.onReissueQr,
    required this.onAddStudent,
    required this.onPublishGrades,
    required this.onDeleteTopic,
    required this.onRemoveScan,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final ptsLabel = AttendanceUiHelper.formatPoints(topic.totalPoints);

    return AnimatedOpacity(
      opacity: isBusy ? 0.55 : 1.0,
      duration: const Duration(milliseconds: 180),
      child: IgnorePointer(
        ignoring: isBusy,
        child: AppContentCard(
          key: Key('attendance_topic_card_${topic.id}'),
          padding: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                key: Key('attendance_topic_header_${topic.id}'),
                onTap: onToggleExpand,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.md,
                  ),
                  child: Row(
                    children: [
                      AnimatedRotation(
                        turns: isExpanded ? 0.25 : 0.0,
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        child: Icon(
                          AppIcons.chevronForward,
                          size: 20,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              topic.topicName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xs,
                              children: [
                                AppStatusBadge(
                                  label: l10n.attendanceAttendedCountBadge(
                                    topic.totalNumberOfAttendedStudents,
                                  ),
                                  icon: AppIcons.students,
                                  variant: AppStatusBadgeVariant.info,
                                ),
                                AppStatusBadge(
                                  label: l10n.attendancePointsBadge(ptsLabel),
                                  icon: AppIcons.grades,
                                  variant: AppStatusBadgeVariant.neutral,
                                ),
                                if (topic.isPublished)
                                  AppStatusBadge(
                                    key: Key(
                                      'attendance_published_badge_${topic.id}',
                                    ),
                                    label: l10n.attendancePublishedBadge,
                                    icon: AppIcons.checkmarkCircle,
                                    variant: AppStatusBadgeVariant.success,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (canManage)
                        AppPopupMenu<_TopicAction>(
                          key: Key('attendance_topic_menu_${topic.id}'),
                          showTriggerBackground: false,
                          items: [
                            AppPopupMenuItem<_TopicAction>(
                              itemKey: Key('attendance_reissue_qr_${topic.id}'),
                              value: _TopicAction.reissueQr,
                              label: l10n.attendanceReissueQrAction,
                              icon: AppIcons.qrCode,
                            ),
                            if (!topic.isPublished)
                              AppPopupMenuItem<_TopicAction>(
                                itemKey: Key(
                                  'attendance_publish_grades_${topic.id}',
                                ),
                                value: _TopicAction.publishGrades,
                                label: l10n.attendancePublishGradesAction,
                                icon: AppIcons.publish,
                              ),
                            AppPopupMenuItem<_TopicAction>(
                              itemKey: Key(
                                'attendance_delete_topic_${topic.id}',
                              ),
                              value: _TopicAction.deleteTopic,
                              label: l10n.attendanceDeleteTopicAction,
                              icon: AppIcons.trash,
                              isDestructive: true,
                            ),
                          ],
                          onSelected: (action) {
                            switch (action) {
                              case _TopicAction.reissueQr:
                                onReissueQr();
                              case _TopicAction.publishGrades:
                                onPublishGrades();
                              case _TopicAction.deleteTopic:
                                onDeleteTopic();
                            }
                          },
                        )
                      else
                        const SizedBox(width: AppSpacing.sm),
                    ],
                  ),
                ),
              ),
              ClipRect(
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: AlignmentDirectional.topCenter,
                  child: isExpanded
                      ? _buildExpandedBody(context)
                      : const SizedBox(width: double.infinity),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpandedBody(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (topic.scans.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Text(
                    l10n.attendanceNoScansYet,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                for (var i = 0; i < topic.scans.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.xs + 2),
                  _AttendanceScanRow(
                    scan: topic.scans[i],
                    canManage: canManage,
                    isBusy: busyScanIds.contains(topic.scans[i].scanId),
                    onRemove: () => onRemoveScan(topic.scans[i]),
                  ),
                ],
              if (canManage) ...[
                const SizedBox(height: AppSpacing.md),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppActionButton(
                    key: Key('attendance_add_student_btn_${topic.id}'),
                    label: l10n.attendanceAddStudentAction,
                    icon: AppIcons.personAdd,
                    variant: AppButtonVariant.outline,
                    isFullWidth: false,
                    onPressed: onAddStudent,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _AttendanceScanRow extends StatelessWidget {
  final AttendanceScan scan;
  final bool canManage;
  final bool isBusy;
  final VoidCallback onRemove;

  const _AttendanceScanRow({
    required this.scan,
    required this.canManage,
    required this.isBusy,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final studentId = scan.studentIdInCourse?.trim() ?? '';

    return AnimatedOpacity(
      opacity: isBusy ? 0.55 : 1.0,
      duration: const Duration(milliseconds: 180),
      child: IgnorePointer(
        ignoring: isBusy,
        child: Container(
          key: Key('attendance_scan_row_${scan.scanId}'),
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.sm,
            AppSpacing.xs + 2,
            AppSpacing.xs,
            AppSpacing.xs + 2,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            border: Border.all(
              color: theme.colorScheme.outlineVariant,
              width: 1.0,
            ),
          ),
          child: Row(
            children: [
              AppUserAvatar(
                initials: AttendanceUiHelper.initialsForName(
                  scan.studentFullName,
                ),
                diameter: 36,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      scan.studentFullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (studentId.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        '\u2066$studentId\u2069',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontFamily: AppConstants.jetBrainsMonoFontFamily,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (canManage)
                IconButton(
                  key: Key('attendance_remove_scan_${scan.scanId}'),
                  tooltip: l10n.attendanceRemoveScanAction,
                  onPressed: onRemove,
                  icon: Icon(
                    AppIcons.close,
                    size: 18,
                    color: theme.colorScheme.error,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
