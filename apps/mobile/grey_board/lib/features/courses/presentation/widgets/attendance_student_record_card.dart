import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/course_attendance.dart';
import '../utils/attendance_ui_helper.dart';

/// Monochrome Student view card for a published attendance grade record.
class AttendanceStudentRecordCard extends StatelessWidget {
  final StudentAttendanceRecord record;

  const AttendanceStudentRecordCard({super.key, required this.record});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final attended = record.hasAttended;
    final totalStr = AttendanceUiHelper.formatPoints(record.totalPoints);
    final scoreStr = AttendanceUiHelper.formatPoints(record.score ?? 0);

    return AppContentCard(
      key: Key('attendance_student_card_${record.gradeItemId}'),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              border: Border.all(color: theme.dividerColor, width: 1.0),
            ),
            alignment: Alignment.center,
            child: Icon(
              attended ? AppIcons.checkmarkCircle : AppIcons.horizontalRule,
              size: 20,
              color: attended
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  record.topicName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.attendanceStudentScoreBadge(scoreStr, totalStr),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          AppStatusBadge(
            label: attended
                ? l10n.attendanceStatusAttended
                : l10n.attendanceStatusNotAttended,
            icon: attended ? AppIcons.check : AppIcons.close,
            variant: attended
                ? AppStatusBadgeVariant.success
                : AppStatusBadgeVariant.danger,
          ),
        ],
      ),
    );
  }
}
