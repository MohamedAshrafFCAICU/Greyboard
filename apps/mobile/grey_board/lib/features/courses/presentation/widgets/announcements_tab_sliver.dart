import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/media_limits.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/secure_media_preview_service.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../../../core/widgets/media_player_screen.dart';
import '../../../../core/widgets/secure_attachment_viewer_screen.dart';
import '../../domain/entities/announcement_attachment.dart';
import '../../domain/entities/course_announcement.dart';
import '../../domain/entities/course_detail.dart';
import '../bloc/announcement_comments_cubit.dart';
import '../bloc/announcements_bloc.dart';
import '../bloc/announcements_event.dart';
import '../bloc/announcements_state.dart';
import '../utils/announcement_ui_helper.dart';
import 'announcement_card.dart';
import 'announcement_comments_sheet.dart';
import 'announcement_editor_sheet.dart';
import 'announcement_skeleton.dart';

/// Sliver-based Announcements tab embedded directly inside the Course Workspace
/// `CustomScrollView` so scrolling smoothly collapses [CourseWorkspaceBanner]
/// while keeping [CourseWorkspaceTabBar] pinned.
class AnnouncementsTabSliver extends StatelessWidget {
  final CourseDetail course;
  final AnnouncementsBloc bloc;
  final VoidCallback? onAccessRevoked;
  final AnnouncementAttachmentPickerCallback? pickAttachments;
  final AnnouncementCommentsCubit Function(CourseAnnouncement announcement)?
  commentsCubitBuilder;
  final ValueChanged<AttachmentViewerArgs>? onOpenAttachmentOverride;
  final ValueChanged<MediaPlayerArgs>? onOpenMediaOverride;

  const AnnouncementsTabSliver({
    super.key,
    required this.course,
    required this.bloc,
    this.onAccessRevoked,
    this.pickAttachments,
    this.commentsCubitBuilder,
    this.onOpenAttachmentOverride,
    this.onOpenMediaOverride,
  });

  Future<void> _openCreateSheet(BuildContext context) async {
    await AnnouncementEditorSheet.show(
      context,
      courseId: course.courseId,
      bloc: bloc,
      pickAttachments: pickAttachments,
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    CourseAnnouncement announcement,
  ) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.announcementDeleteConfirmTitle,
      message: l10n.announcementDeleteConfirmMessage(announcement.title),
      confirmLabel: l10n.delete,
      cancelLabel: l10n.cancel,
      isDestructive: true,
      icon: AppIcons.trash,
    );
    if (!confirmed || !context.mounted) return;
    bloc.add(AnnouncementDeleteRequested(announcement.id));
  }

  void _openComments(BuildContext context, CourseAnnouncement announcement) {
    AnnouncementCommentsSheet.show(
      context,
      course: course,
      announcement: announcement,
      cubit: commentsCubitBuilder?.call(announcement),
      onAccessRevoked: onAccessRevoked,
    );
  }

  void _openAttachment(
    BuildContext context,
    CourseAnnouncement announcement,
    AnnouncementAttachment attachment,
  ) {
    final extHint = attachment.fileExtension.isNotEmpty
        ? attachment.fileExtension
        : attachment.fileName;
    final endpointPath = ApiConstants.announcementAttachmentDownload(
      course.courseId,
      announcement.id,
      attachment.id,
    );

    if (MediaLimits.isAudioVideoExtension(extHint)) {
      final mediaArgs = MediaPlayerArgs(
        courseId: course.courseId,
        scope: MediaPreviewScope.announcements,
        itemId: attachment.id,
        endpointPath: endpointPath,
        fileName: attachment.fileName,
        fileSizeBytes: attachment.fileSize,
        isVideo: MediaLimits.isVideoExtension(extHint),
        preventRecording: course.preventRecording,
        allowDeviceDownload: course.allowDeviceDownload,
      );
      if (onOpenMediaOverride != null) {
        onOpenMediaOverride!(mediaArgs);
        return;
      }
      if (GoRouter.maybeOf(context) != null) {
        context.push(
          AppRouter.mediaPlayerLocation(course.courseId),
          extra: mediaArgs,
        );
      } else {
        Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(
            builder: (_) => MediaPlayerScreen(args: mediaArgs),
          ),
        );
      }
      return;
    }

    final args = AttachmentViewerArgs(
      courseId: course.courseId,
      attachmentId: attachment.id,
      endpointPath: endpointPath,
      fileName: attachment.fileName,
      fileSizeBytes: attachment.fileSize,
      allowDeviceDownload: course.allowDeviceDownload,
    );
    if (onOpenAttachmentOverride != null) {
      onOpenAttachmentOverride!(args);
      return;
    }
    if (GoRouter.maybeOf(context) != null) {
      context.push(
        AppRouter.attachmentPreviewLocation(course.courseId),
        extra: args,
      );
    } else {
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(
          builder: (_) => SecureAttachmentViewerScreen(args: args),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final canManage = AnnouncementUiHelper.canManageAnnouncements(course);

    return BlocConsumer<AnnouncementsBloc, AnnouncementsState>(
      bloc: bloc,
      listenWhen: (prev, curr) =>
          prev.actionTimestamp != curr.actionTimestamp ||
          prev.editTriggerTimestamp != curr.editTriggerTimestamp ||
          prev.accessRevoked != curr.accessRevoked,
      listener: (context, state) {
        if (ModalRoute.of(context)?.isCurrent != true) return;

        if (state.accessRevoked) {
          onAccessRevoked?.call();
          return;
        }

        if (state.readyToEditAnnouncement != null &&
            state.editTriggerTimestamp != null) {
          final toEdit = state.readyToEditAnnouncement!;
          bloc.add(const AnnouncementEditPromptConsumed());
          AnnouncementEditorSheet.show(
            context,
            courseId: course.courseId,
            bloc: bloc,
            initialAnnouncement: toEdit,
            pickAttachments: pickAttachments,
          );
          return;
        }

        if (state.actionError != null &&
            state.actionError!.isNotEmpty &&
            state.hasVisibleContent) {
          SnackBarUtils.showError(context, state.actionError!);
          bloc.add(const AnnouncementsFeedbackCleared());
        }
      },
      builder: (context, state) {
        return SliverMainAxisGroup(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              l10n.courseTabAnnouncements,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (state.announcements.isNotEmpty) ...[
                            const SizedBox(width: AppSpacing.xs + 2),
                            Text(
                              '\u2066(${state.announcements.length})\u2069',
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (canManage)
                      AppActionButton(
                        key: const Key('new_announcement_button'),
                        label: l10n.announcementNewAction,
                        icon: AppIcons.add,
                        isFullWidth: false,
                        onPressed: () => _openCreateSheet(context),
                      ),
                  ],
                ),
              ),
            ),
            if (!state.hasVisibleContent &&
                (state.status == AnnouncementsStatus.initial ||
                    state.status == AnnouncementsStatus.loading))
              const SliverToBoxAdapter(
                child: AnnouncementSkeletonList(itemCount: 3),
              )
            else if (!state.hasVisibleContent &&
                state.status == AnnouncementsStatus.error)
              SliverToBoxAdapter(
                child: EmptyStateIndicator(
                  icon: AppIcons.statusError,
                  title: l10n.announcementsLoadErrorTitle,
                  message: state.actionError ?? l10n.unexpectedError,
                  actionText: l10n.retry,
                  onAction: () => bloc.add(
                    const AnnouncementsLoadRequested(forceRefresh: true),
                  ),
                ),
              )
            else if (state.announcements.isEmpty)
              SliverToBoxAdapter(
                child: EmptyStateIndicator(
                  icon: AppIcons.announcements,
                  title: l10n.announcementsEmptyTitle,
                  message: canManage
                      ? l10n.announcementsEmptyInstructorSubtitle
                      : l10n.announcementsEmptyStudentSubtitle,
                ),
              )
            else
              SliverList.separated(
                itemCount: state.announcements.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (ctx, index) {
                  final item = state.announcements[index];
                  return AnnouncementCard(
                    course: course,
                    announcement: item,
                    isExpanded: state.expandedIds.contains(item.id),
                    isLoadingDetail: state.loadingDetailIds.contains(item.id),
                    isBusy: state.busyAnnouncementIds.contains(item.id),
                    onToggleExpand: () =>
                        bloc.add(AnnouncementExpansionToggled(item.id)),
                    onTogglePin: () => bloc.add(AnnouncementPinToggled(item)),
                    onEdit: () =>
                        bloc.add(AnnouncementPrepareEditRequested(item.id)),
                    onDelete: () => _confirmDelete(ctx, item),
                    onOpenComments: () => _openComments(ctx, item),
                    onOpenAttachment: (att) => _openAttachment(ctx, item, att),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}
