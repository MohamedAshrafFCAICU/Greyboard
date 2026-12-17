import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/media_url_resolver.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_popup_menu.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../../core/widgets/app_user_avatar.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_member.dart';
import '../utils/people_ui_helper.dart';

enum _MemberMenuAction { promote, resetDevice, remove }

/// Monochrome card for an accepted course member (`Instructor` or `Student`).
class PeopleMemberCard extends StatelessWidget {
  final CourseDetail course;
  final CourseMember member;
  final String? currentUserId;
  final MediaUrlResolver? mediaUrlResolver;
  final bool isBusy;
  final VoidCallback? onPromote;
  final VoidCallback? onResetDevice;
  final VoidCallback? onRemove;

  const PeopleMemberCard({
    super.key,
    required this.course,
    required this.member,
    this.currentUserId,
    this.mediaUrlResolver,
    this.isBusy = false,
    this.onPromote,
    this.onResetDevice,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final cleanCurrentId = currentUserId?.trim() ?? '';
    final isCurrentUser =
        cleanCurrentId.isNotEmpty && member.userId == cleanCurrentId;

    final canPromote =
        !isCurrentUser &&
        member.role == CourseMemberRole.student &&
        PeopleUiHelper.canPromoteToInstructor(course) &&
        onPromote != null;
    final canResetDevice =
        !isCurrentUser &&
        member.role == CourseMemberRole.student &&
        member.hasBoundDevice &&
        PeopleUiHelper.canManageStudents(course) &&
        onResetDevice != null;
    final canRemove =
        !isCurrentUser &&
        (member.role == CourseMemberRole.instructor
            ? PeopleUiHelper.canManageInstructors(course)
            : PeopleUiHelper.canManageStudents(course)) &&
        onRemove != null;

    final menuItems = <AppPopupMenuItem<_MemberMenuAction>>[
      if (canPromote)
        AppPopupMenuItem<_MemberMenuAction>(
          itemKey: Key('people_promote_${member.userId}'),
          value: _MemberMenuAction.promote,
          label: l10n.peoplePromoteToInstructorAction,
          icon: AppIcons.promoteInstructor,
        ),
      if (canResetDevice)
        AppPopupMenuItem<_MemberMenuAction>(
          itemKey: Key('people_reset_device_${member.userId}'),
          value: _MemberMenuAction.resetDevice,
          label: l10n.peopleResetDeviceAction,
          icon: AppIcons.lockReset,
        ),
      if (canRemove)
        AppPopupMenuItem<_MemberMenuAction>(
          itemKey: Key('people_remove_${member.userId}'),
          value: _MemberMenuAction.remove,
          label: l10n.peopleRemoveMemberAction,
          icon: AppIcons.personRemove,
          isDestructive: true,
        ),
    ];

    final showBoundDevice =
        member.role == CourseMemberRole.student &&
        member.hasBoundDevice &&
        PeopleUiHelper.canViewPeople(course);

    final studentId = member.studentIdInCourse?.trim() ?? '';
    final initials = PeopleUiHelper.initialsFor(
      member.firstName,
      member.lastName,
      member.email,
    );

    return AnimatedOpacity(
      opacity: isBusy ? 0.55 : 1.0,
      duration: const Duration(milliseconds: 160),
      child: IgnorePointer(
        ignoring: isBusy,
        child: AppContentCard(
          key: Key('people_member_card_${member.userId}'),
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.md,
            AppSpacing.sm + 4,
            AppSpacing.xs + 4,
            AppSpacing.sm + 4,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AppUserAvatar(
                initials: initials,
                pictureUrl: member.profilePicUrl,
                diameter: 44,
                mediaUrlResolver: mediaUrlResolver,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      spacing: AppSpacing.xs + 2,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          member.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (isCurrentUser)
                          Text(
                            l10n.peopleYouTag,
                            key: Key('people_you_tag_${member.userId}'),
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        AppStatusBadge(
                          label: member.role == CourseMemberRole.instructor
                              ? l10n.courseRoleInstructor
                              : l10n.courseRoleStudent,
                          variant: member.role == CourseMemberRole.instructor
                              ? AppStatusBadgeVariant.success
                              : AppStatusBadgeVariant.neutral,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '\u2066${member.email}\u2069',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (studentId.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        l10n.peopleStudentIdLabel(studentId),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontFamily: 'JetBrainsMono',
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (showBoundDevice) ...[
                      const SizedBox(height: 4),
                      Row(
                        key: Key('people_bound_device_${member.userId}'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            AppIcons.devices,
                            size: 13,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              l10n.peopleBoundDeviceLabel(
                                PeopleUiHelper.formatBoundDeviceLabel(
                                  member,
                                  l10n,
                                ),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (menuItems.isNotEmpty)
                AppPopupMenu<_MemberMenuAction>(
                  key: Key('people_member_menu_${member.userId}'),
                  showTriggerBackground: false,
                  items: menuItems,
                  onSelected: (action) {
                    switch (action) {
                      case _MemberMenuAction.promote:
                        onPromote?.call();
                      case _MemberMenuAction.resetDevice:
                        onResetDevice?.call();
                      case _MemberMenuAction.remove:
                        onRemove?.call();
                    }
                  },
                )
              else
                const SizedBox(width: AppSpacing.sm),
            ],
          ),
        ),
      ),
    );
  }
}

/// Monochrome waitlist request card supporting quick Accept/Reject and
/// elevated monochrome multi-select mode.
class PeopleWaitlistCard extends StatelessWidget {
  final WaitingListRequest request;
  final MediaUrlResolver? mediaUrlResolver;
  final bool isSelectionMode;
  final bool isSelected;
  final bool isBusy;
  final bool readOnly;
  final VoidCallback onToggleSelect;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  const PeopleWaitlistCard({
    super.key,
    required this.request,
    this.mediaUrlResolver,
    required this.isSelectionMode,
    required this.isSelected,
    this.isBusy = false,
    this.readOnly = false,
    required this.onToggleSelect,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final isDark = theme.brightness == Brightness.dark;

    final selectedBg = Color.alphaBlend(
      cs.primary.withValues(alpha: isDark ? 0.05 : 0.04),
      isDark ? cs.surfaceContainerHigh : cs.surfaceContainerLowest,
    );
    final cardBg = isSelectionMode
        ? (isSelected ? selectedBg : cs.surfaceContainerLow)
        : (theme.isOled ? AppColors.oledCard : cs.surfaceContainerLowest);
    final borderColor = isSelectionMode && isSelected
        ? cs.primary
        : (isSelectionMode ? cs.outlineVariant : theme.dividerColor);
    final borderWidth = isSelectionMode && isSelected ? 1.5 : 1.0;

    final studentId = request.studentIdInCourse?.trim() ?? '';
    final initials = PeopleUiHelper.initialsFor(
      request.firstName,
      request.lastName,
      request.email,
    );
    final formattedDate = DateFormatter.formatSmart(
      request.requestedAt,
      localeCode,
    );

    return AnimatedOpacity(
      opacity: isBusy ? 0.55 : 1.0,
      duration: const Duration(milliseconds: 160),
      child: IgnorePointer(
        ignoring: isBusy,
        child: Material(
          key: Key('people_waitlist_card_${request.userId}'),
          color: cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
            side: BorderSide(color: borderColor, width: borderWidth),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: isSelectionMode && !readOnly ? onToggleSelect : null,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (isSelectionMode && !readOnly) ...[
                    _SelectionCheckIndicator(isSelected: isSelected),
                    const SizedBox(width: AppSpacing.md),
                  ],
                  AppUserAvatar(
                    initials: initials,
                    pictureUrl: request.profilePicUrl,
                    diameter: 44,
                    mediaUrlResolver: mediaUrlResolver,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          request.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: cs.onSurface,
                            fontWeight: isSelectionMode && isSelected
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '\u2066${request.email}\u2069',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (studentId.isNotEmpty)
                              Text(
                                l10n.peopleStudentIdLabel(studentId),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontFamily: 'JetBrainsMono',
                                  color: cs.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            Text(
                              l10n.peopleRequestedOnLabel(formattedDate),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (!isSelectionMode && !readOnly) ...[
                    const SizedBox(width: AppSpacing.sm),
                    IconButton.outlined(
                      key: Key('people_reject_${request.userId}'),
                      tooltip: l10n.peopleRejectAction,
                      onPressed: onReject,
                      style: IconButton.styleFrom(
                        foregroundColor: cs.error,
                        side: BorderSide(
                          color: cs.error.withValues(alpha: 0.45),
                        ),
                        minimumSize: const Size(38, 38),
                      ),
                      icon: Icon(AppIcons.close, size: 18, color: cs.error),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    IconButton.filled(
                      key: Key('people_accept_${request.userId}'),
                      tooltip: l10n.peopleAcceptAction,
                      onPressed: onAccept,
                      style: IconButton.styleFrom(
                        backgroundColor: cs.primary,
                        foregroundColor: cs.onPrimary,
                        minimumSize: const Size(38, 38),
                      ),
                      icon: Icon(AppIcons.check, size: 18, color: cs.onPrimary),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectionCheckIndicator extends StatelessWidget {
  final bool isSelected;

  const _SelectionCheckIndicator({required this.isSelected});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (isSelected) {
      return Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(shape: BoxShape.circle, color: cs.primary),
        alignment: Alignment.center,
        child: Icon(AppIcons.check, size: 14, color: cs.onPrimary),
      );
    }
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: cs.outline, width: 1.5),
      ),
    );
  }
}
