import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_member.dart';
import '../../domain/entities/course_people_inputs.dart';
import '../bloc/course_people_bloc.dart';
import '../bloc/course_people_event.dart';

/// Confirmation dialogs and collapsible roster section for [PeopleTabSliver].
class PeopleTabDialogs {
  const PeopleTabDialogs._();

  static Future<void> confirmPromote(
    BuildContext context,
    CoursePeopleBloc bloc,
    CourseMember member,
  ) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.peoplePromoteConfirmTitle,
      message: l10n.peoplePromoteConfirmMessage(member.fullName),
      confirmLabel: l10n.peoplePromoteToInstructorAction,
      cancelLabel: l10n.cancel,
      icon: AppIcons.promoteInstructor,
    );
    if (!confirmed || !context.mounted) return;
    bloc.add(
      CoursePeopleManageRequested(
        member: member,
        action: CoursePeopleAction.assignInstructor,
      ),
    );
  }

  static Future<void> confirmRemove(
    BuildContext context,
    CoursePeopleBloc bloc,
    CourseMember member,
  ) async {
    final l10n = context.l10n;
    final isInstructor = member.role == CourseMemberRole.instructor;
    final confirmed = await AppDialog.confirm(
      context,
      title: isInstructor
          ? l10n.peopleRemoveInstructorConfirmTitle
          : l10n.peopleRemoveStudentConfirmTitle,
      message: l10n.peopleRemoveMemberConfirmMessage(
        member.fullName,
        member.email,
      ),
      confirmLabel: l10n.peopleRemoveMemberAction,
      cancelLabel: l10n.cancel,
      isDestructive: true,
      icon: AppIcons.personRemove,
    );
    if (!confirmed || !context.mounted) return;
    bloc.add(
      CoursePeopleManageRequested(
        member: member,
        action: CoursePeopleAction.remove,
      ),
    );
  }

  static Future<void> confirmRejectSingle(
    BuildContext context,
    CoursePeopleBloc bloc,
    CourseDetail course,
    WaitingListRequest request,
  ) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.peopleRejectRequestConfirmTitle,
      message: l10n.peopleRejectRequestConfirmMessage(
        request.fullName,
        request.email,
      ),
      confirmLabel: l10n.peopleRejectAction,
      cancelLabel: l10n.cancel,
      isDestructive: true,
      icon: AppIcons.close,
    );
    if (!confirmed || !context.mounted) return;
    bloc.add(
      CoursePeopleRespondRequested(
        request: request,
        response: EnrollmentResponseChoice.reject,
        idGenType: course.idGenType,
      ),
    );
  }

  static Future<void> confirmBulkRespond(
    BuildContext context,
    CoursePeopleBloc bloc, {
    required EnrollmentResponseChoice choice,
    required int count,
  }) async {
    final l10n = context.l10n;
    final isReject = choice == EnrollmentResponseChoice.reject;
    final confirmed = await AppDialog.confirm(
      context,
      title: isReject
          ? l10n.peopleBulkRejectConfirmTitle
          : l10n.peopleBulkAcceptConfirmTitle,
      message: isReject
          ? l10n.peopleBulkRejectConfirmMessage(count)
          : l10n.peopleBulkAcceptConfirmMessage(count),
      confirmLabel: isReject
          ? l10n.peopleRejectSelectedAction
          : l10n.peopleAcceptSelectedAction,
      cancelLabel: l10n.cancel,
      isDestructive: isReject,
      icon: isReject ? AppIcons.close : AppIcons.check,
    );
    if (!confirmed || !context.mounted) return;
    bloc.add(CoursePeopleBulkRespondRequested(choice));
  }

  static Future<void> confirmResetDevice(
    BuildContext context,
    CoursePeopleBloc bloc,
    CourseMember member,
  ) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.peopleResetDeviceConfirmTitle,
      message: l10n.peopleResetDeviceConfirmMessage(member.fullName),
      confirmLabel: l10n.peopleResetDeviceAction,
      cancelLabel: l10n.cancel,
      icon: AppIcons.lockReset,
    );
    if (!confirmed || !context.mounted) return;
    bloc.add(CoursePeopleResetDeviceRequested(member));
  }
}

/// Smooth `220ms` collapsible roster section for Instructors & Students.
class PeopleCollapsibleSection extends StatelessWidget {
  final Key sectionKey;
  final Key headerKey;
  final String title;
  final int count;
  final bool isExpanded;
  final VoidCallback onToggle;
  final List<Widget> children;

  const PeopleCollapsibleSection({
    super.key,
    required this.sectionKey,
    required this.headerKey,
    required this.title,
    required this.count,
    required this.isExpanded,
    required this.onToggle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Column(
      key: sectionKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          key: headerKey,
          onTap: onToggle,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.xs + 2,
            ),
            child: Row(
              children: [
                AnimatedRotation(
                  turns: isExpanded ? (isRtl ? -0.25 : 0.25) : 0.0,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: Icon(
                    AppIcons.chevronForward,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs + 2),
                Text(
                  '\u2066($count)\u2069',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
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
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: children,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}
