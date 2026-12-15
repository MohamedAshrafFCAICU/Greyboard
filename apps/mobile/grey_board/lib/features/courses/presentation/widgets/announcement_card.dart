import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_popup_menu.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/announcement_attachment.dart';
import '../../domain/entities/course_announcement.dart';
import '../../domain/entities/course_detail.dart';
import '../utils/announcement_ui_helper.dart';
import 'announcement_card_sections.dart';

enum _AnnouncementMenuAction { pin, edit, delete }

/// Expandable monochrome announcement card supporting pinned badges, lazy
/// attachment previews, comment trigger, and role-gated actions.
class AnnouncementCard extends StatelessWidget {
  final CourseDetail course;
  final CourseAnnouncement announcement;
  final bool isExpanded;
  final bool isLoadingDetail;
  final bool isBusy;
  final VoidCallback onToggleExpand;
  final VoidCallback onTogglePin;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onOpenComments;
  final ValueChanged<AnnouncementAttachment> onOpenAttachment;

  const AnnouncementCard({
    super.key,
    required this.course,
    required this.announcement,
    required this.isExpanded,
    required this.isLoadingDetail,
    required this.isBusy,
    required this.onToggleExpand,
    required this.onTogglePin,
    required this.onEdit,
    required this.onDelete,
    required this.onOpenComments,
    required this.onOpenAttachment,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final canManage = AnnouncementUiHelper.canManageAnnouncements(course);

    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final borderColor = announcement.isPinned
        ? theme.colorScheme.primary.withValues(alpha: 0.45)
        : null;

    return AnimatedOpacity(
      opacity: isBusy ? 0.55 : 1.0,
      duration: const Duration(milliseconds: 160),
      child: IgnorePointer(
        ignoring: isBusy,
        child: AppContentCard(
          key: Key('announcement_card_${announcement.id}'),
          padding: EdgeInsets.zero,
          borderColor: borderColor,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                key: Key('announcement_header_${announcement.id}'),
                onTap: onToggleExpand,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.md,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: AnimatedRotation(
                          turns: isExpanded ? (isRtl ? -0.25 : 0.25) : 0.0,
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          child: Icon(
                            AppIcons.chevronForward,
                            size: 20,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: AppSpacing.xs + 2,
                              runSpacing: AppSpacing.xs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (announcement.isPinned)
                                  AppStatusBadge(
                                    label: l10n.announcementPinnedBadge,
                                    icon: AppIcons.pin,
                                    variant: AppStatusBadgeVariant.info,
                                  ),
                                if (!announcement.allowComments)
                                  AppStatusBadge(
                                    label: l10n.announcementCommentsOffBadge,
                                    icon: AppIcons.commentsOff,
                                    variant: AppStatusBadgeVariant.neutral,
                                  ),
                              ],
                            ),
                            if (announcement.isPinned ||
                                !announcement.allowComments)
                              const SizedBox(height: AppSpacing.xs + 2),
                            Text(
                              announcement.title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: 2,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  announcement.createdByName,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                Text(
                                  DateFormatter.formatSmart(
                                    announcement.createdOn,
                                    localeCode,
                                  ),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                if (announcement.isEdited)
                                  Text(
                                    l10n.announcementEditedTag,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                if (announcement.attachmentCount > 0)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        AppIcons.attachment,
                                        size: 13,
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                      const SizedBox(width: 2),
                                      Text(
                                        '\u2066${announcement.attachmentCount}\u2069',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (canManage)
                        AppPopupMenu<_AnnouncementMenuAction>(
                          key: Key('announcement_menu_${announcement.id}'),
                          tooltip: l10n.announcementActionsTooltip,
                          showTriggerBackground: false,
                          items: [
                            AppPopupMenuItem<_AnnouncementMenuAction>(
                              itemKey: Key(
                                'announcement_pin_${announcement.id}',
                              ),
                              value: _AnnouncementMenuAction.pin,
                              label: announcement.isPinned
                                  ? l10n.announcementUnpinAction
                                  : l10n.announcementPinAction,
                              icon: announcement.isPinned
                                  ? AppIcons.pinOutlined
                                  : AppIcons.pin,
                            ),
                            AppPopupMenuItem<_AnnouncementMenuAction>(
                              itemKey: Key(
                                'announcement_edit_${announcement.id}',
                              ),
                              value: _AnnouncementMenuAction.edit,
                              label: l10n.announcementEditAction,
                              icon: AppIcons.edit,
                            ),
                            AppPopupMenuItem<_AnnouncementMenuAction>(
                              itemKey: Key(
                                'announcement_delete_${announcement.id}',
                              ),
                              value: _AnnouncementMenuAction.delete,
                              label: l10n.delete,
                              icon: AppIcons.trash,
                              isDestructive: true,
                            ),
                          ],
                          onSelected: (action) {
                            switch (action) {
                              case _AnnouncementMenuAction.pin:
                                onTogglePin();
                              case _AnnouncementMenuAction.edit:
                                onEdit();
                              case _AnnouncementMenuAction.delete:
                                onDelete();
                            }
                          },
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
                      ? Column(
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
                                  Text(
                                    announcement.content,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      height: 1.5,
                                    ),
                                  ),
                                  if (announcement.attachmentCount > 0) ...[
                                    const SizedBox(height: AppSpacing.md),
                                    AnnouncementAttachmentsSection(
                                      announcement: announcement,
                                      isLoadingDetail: isLoadingDetail,
                                      onOpenAttachment: onOpenAttachment,
                                    ),
                                  ],
                                  const SizedBox(height: AppSpacing.md),
                                  AnnouncementCommentsFooterBar(
                                    announcement: announcement,
                                    isArchived: course.isArchived,
                                    onOpenComments: onOpenComments,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
