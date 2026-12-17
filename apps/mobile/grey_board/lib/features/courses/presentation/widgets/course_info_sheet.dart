import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_modal_bottom_sheet.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_enums.dart';
import '../utils/course_ui_helper.dart';

/// Modal bottom sheet displaying full course policies, enrollment settings,
/// and role-appropriate codes (`Course Info & Policies`).
class CourseInfoSheet extends StatefulWidget {
  final CourseDetail course;

  const CourseInfoSheet({super.key, required this.course});

  static Future<void> show(
    BuildContext context, {
    required CourseDetail course,
  }) {
    return showAppModalBottomSheet<void>(
      context: context,
      builder: (_) => CourseInfoSheet(course: course),
    );
  }

  @override
  State<CourseInfoSheet> createState() => _CourseInfoSheetState();
}

class _CourseInfoSheetState extends State<CourseInfoSheet> {
  bool _coursePolicyExpanded = true;
  bool _gradingPolicyExpanded = true;

  Future<void> _copyJoinCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    await HapticFeedback.lightImpact();
    if (mounted) {
      SnackBarUtils.showSuccess(context, context.l10n.copiedToast);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final course = widget.course;

    final capacityText = course.maxStudents != null
        ? l10n.courseCapacityLimited(
            course.numberOfStudentsEnrolled,
            course.maxStudents!,
          )
        : l10n.courseCapacityUnlimited;

    final hasDomain =
        course.specifiedDomain != null &&
        course.specifiedDomain!.trim().isNotEmpty;
    final showJoinCode =
        course.isInstructorOrCreator && course.generatedCode.trim().isNotEmpty;
    final showStudentId =
        course.userRole == CourseUserRole.student &&
        course.studentIdInCourse != null &&
        course.studentIdInCourse!.trim().isNotEmpty;

    return AppBottomSheetSurface(
      maxHeightFactor: 0.9,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(AppIcons.clear, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    l10n.courseInfoSheetTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                AppStatusBadge(
                  label: CourseUiHelper.localizedRoleLabel(
                    course.userRole,
                    l10n,
                  ),
                  variant: CourseUiHelper.roleBadgeVariant(course.userRole),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _PolicyCard(
                    key: const Key('info_course_policy_card'),
                    icon: AppIcons.policy,
                    title: l10n.coursePolicySectionTitle,
                    body:
                        (course.coursePolicy != null &&
                            course.coursePolicy!.trim().isNotEmpty)
                        ? course.coursePolicy!.trim()
                        : l10n.noCoursePolicyProvided,
                    isExpanded: _coursePolicyExpanded,
                    onToggle: () => setState(
                      () => _coursePolicyExpanded = !_coursePolicyExpanded,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _PolicyCard(
                    key: const Key('info_grading_policy_card'),
                    icon: AppIcons.grading,
                    title: l10n.gradingPolicySectionTitle,
                    body:
                        (course.gradingPolicy != null &&
                            course.gradingPolicy!.trim().isNotEmpty)
                        ? course.gradingPolicy!.trim()
                        : l10n.noGradingPolicyProvided,
                    isExpanded: _gradingPolicyExpanded,
                    onToggle: () => setState(
                      () => _gradingPolicyExpanded = !_gradingPolicyExpanded,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppContentCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.courseDetailsSectionTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _DetailRow(
                          icon: AppIcons.capacity,
                          label: l10n.courseCapacityLabel,
                          value: capacityText,
                        ),
                        const Divider(height: AppSpacing.md),
                        _DetailRow(
                          icon: AppIcons.waitlist,
                          label: l10n.courseWaitlistStatusLabel,
                          value: course.allowWaitlist
                              ? l10n.courseWaitlistEnabled
                              : l10n.courseWaitlistDisabled,
                        ),
                        const Divider(height: AppSpacing.md),
                        _DetailRow(
                          icon: AppIcons.downloadFile,
                          label: l10n.courseDownloadsStatusLabel,
                          value: course.allowDeviceDownload
                              ? l10n.courseDownloadsAllowed
                              : l10n.courseDownloadsRestricted,
                        ),
                        const Divider(height: AppSpacing.md),
                        _DetailRow(
                          icon: AppIcons.devices,
                          label: l10n.courseSingleDeviceLockLabel,
                          value: course.restrictToSingleDevice
                              ? l10n.courseSingleDeviceLockEnabled
                              : l10n.courseSingleDeviceLockDisabled,
                        ),
                        const Divider(height: AppSpacing.md),
                        _DetailRow(
                          icon: course.visibility == CourseVisibility.public
                              ? AppIcons.visibilityPublic
                              : AppIcons.visibilityPrivate,
                          label: l10n.courseVisibilityLabel,
                          value: course.visibility == CourseVisibility.public
                              ? l10n.visibilityPublic
                              : l10n.visibilityPrivate,
                        ),
                        if (hasDomain) ...[
                          const Divider(height: AppSpacing.md),
                          _DetailRow(
                            icon: AppIcons.domain,
                            label: l10n.specifiedDomainLabel,
                            value: l10n.courseDomainValue(
                              course.specifiedDomain!.trim(),
                            ),
                          ),
                        ],
                        if (showJoinCode) ...[
                          const Divider(height: AppSpacing.md),
                          Row(
                            children: [
                              Icon(
                                AppIcons.key,
                                size: 18,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  l10n.joinCodeLabel,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              Text(
                                '\u2066${course.generatedCode}\u2069',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontFamily: 'JetBrainsMono',
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(AppIcons.copy, size: 18),
                                tooltip: l10n.copyCodeAction,
                                onPressed: () =>
                                    _copyJoinCode(course.generatedCode),
                              ),
                            ],
                          ),
                        ],
                        if (showStudentId) ...[
                          const Divider(height: AppSpacing.md),
                          _DetailRow(
                            icon: AppIcons.badge,
                            label: l10n.studentIdLabel,
                            value:
                                '\u2066${course.studentIdInCourse!.trim()}\u2069',
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PolicyCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final bool isExpanded;
  final VoidCallback onToggle;

  const _PolicyCard({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.isExpanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppContentCard(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm + 4,
              ),
              child: Row(
                children: [
                  Icon(icon, size: 18, color: theme.colorScheme.primary),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: isExpanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: Icon(
                      AppIcons.chevronDown,
                      size: 20,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: AlignmentDirectional.topCenter,
            child: ClipRect(
              child: isExpanded
                  ? Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        AppSpacing.md,
                        0,
                        AppSpacing.md,
                        AppSpacing.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Divider(height: 1),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            body,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
