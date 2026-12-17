import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/media_limits.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/secure_attachment_service.dart';
import '../../../../core/services/secure_media_preview_service.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_error_l10n.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../../../core/widgets/media_player_screen.dart';
import '../../../../core/widgets/secure_attachment_viewer_screen.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_material.dart';
import '../../domain/entities/material_module.dart';
import '../bloc/course_content_bloc.dart';
import '../bloc/course_content_event.dart';
import '../bloc/course_content_state.dart';
import '../utils/content_ui_helper.dart';
import 'content_skeleton.dart';
import 'material_module_card.dart';
import 'material_restrictions_sheet.dart';
import 'material_upload_sheet.dart';
import 'module_editor_sheet.dart';

typedef MaterialSaveFileCallback = Future<String?> Function({
  String? dialogTitle,
  String? fileName,
  Uint8List? bytes,
});

/// Sliver-based Course Content tab embedded inside [CourseWorkspaceScreen]'s
/// `CustomScrollView` so scrolling collapses the banner while pinning the tab bar.
class ContentTabSliver extends StatelessWidget {
  final CourseDetail course;
  final CourseContentBloc bloc;
  final VoidCallback? onAccessRevoked;
  final ContentFilePickerCallback? pickMaterialFile;
  final ValueChanged<AttachmentViewerArgs>? onOpenAttachmentOverride;
  final ValueChanged<MediaPlayerArgs>? onOpenMediaOverride;
  final SecureAttachmentService? attachmentService;
  final MaterialSaveFileCallback? saveFileOverride;

  const ContentTabSliver({
    super.key,
    required this.course,
    required this.bloc,
    this.onAccessRevoked,
    this.pickMaterialFile,
    this.onOpenAttachmentOverride,
    this.onOpenMediaOverride,
    this.attachmentService,
    this.saveFileOverride,
  });

  Future<void> _openModuleEditor(
    BuildContext context, {
    MaterialModule? initialModule,
  }) =>
      ModuleEditorSheet.show(context, bloc: bloc, initialModule: initialModule);

  Future<void> _openMaterialUpload(
    BuildContext context, {
    required List<MaterialModule> modules,
    String? presetModuleId,
  }) => MaterialUploadSheet.show(
    context,
    bloc: bloc,
    modules: modules,
    presetModuleId: presetModuleId,
    initialIsDownloadable: course.allowDeviceDownload,
    pickFile: pickMaterialFile,
  );

  Future<void> _openEditRestrictions(
    BuildContext context,
    String moduleId,
    CourseMaterial material,
  ) => MaterialRestrictionsSheet.showAndUpdate(
    context,
    bloc: bloc,
    moduleId: moduleId,
    material: material,
  );

  bool _canDownloadToDevice(CourseMaterial material) =>
      course.isInstructorOrCreator || material.isDownloadable;

  Future<void> _saveMaterialToDevice(
    BuildContext context,
    CourseMaterial material,
  ) async {
    final l10n = context.l10n;
    final service =
        attachmentService ??
        (sl.isRegistered<SecureAttachmentService>()
            ? sl<SecureAttachmentService>()
            : null);
    if (service == null) {
      SnackBarUtils.showError(context, l10n.contentSaveToDeviceFailedError);
      return;
    }

    try {
      final bytes = await service.downloadBytesForDeviceExport(
        courseId: course.courseId,
        endpointPath: ApiConstants.moduleMaterialDownload(
          course.courseId,
          material.moduleId,
          material.id,
          inlineView: false,
        ),
      );
      if (!context.mounted) return;
      final saver = saveFileOverride ?? FilePicker.saveFile;
      final savedPath = await saver(
        dialogTitle: l10n.contentSaveToDeviceAction,
        fileName: material.fileName,
        bytes: bytes,
      );
      if (savedPath != null && context.mounted) {
        SnackBarUtils.showSuccess(context, l10n.contentSavedToDeviceToast);
      }
    } on CourseAccessRevokedException {
      if (context.mounted) onAccessRevoked?.call();
    } on ServerException catch (e) {
      if (!context.mounted) return;
      final msg = l10n.courseRestrictionErrorMessage(e.errorCode) ?? e.message;
      SnackBarUtils.showError(context, msg);
    } catch (_) {
      if (context.mounted) {
        SnackBarUtils.showError(context, l10n.contentSaveToDeviceFailedError);
      }
    }
  }

  Future<void> _confirmDeleteModule(
    BuildContext context,
    MaterialModule module,
  ) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.contentModuleDeleteConfirmTitle,
      message: l10n.contentModuleDeleteConfirmMessage(module.name),
      confirmLabel: l10n.delete,
      cancelLabel: l10n.cancel,
      isDestructive: true,
      icon: AppIcons.trash,
    );
    if (!confirmed || !context.mounted) return;
    bloc.add(CourseContentDeleteModuleRequested(module.moduleId));
  }

  Future<void> _confirmDeleteMaterial(
    BuildContext context,
    String moduleId,
    CourseMaterial material,
  ) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.contentMaterialDeleteConfirmTitle,
      message: l10n.contentMaterialDeleteConfirmMessage(material.fileName),
      confirmLabel: l10n.delete,
      cancelLabel: l10n.cancel,
      isDestructive: true,
      icon: AppIcons.trash,
    );
    if (!confirmed || !context.mounted) return;
    bloc.add(
      CourseContentDeleteMaterialRequested(
        moduleId: moduleId,
        materialId: material.id,
      ),
    );
  }

  Future<void> _openMaterial(
    BuildContext context,
    CourseMaterial material,
  ) async {
    final allowDeviceDownload = _canDownloadToDevice(material);
    final preventRecording =
        !course.isInstructorOrCreator &&
        (material.isScreenProtected || course.preventRecording);
    final viewEndpoint = ApiConstants.moduleMaterialDownload(
      course.courseId,
      material.moduleId,
      material.id,
      inlineView: true,
    );
    final downloadEndpoint = ApiConstants.moduleMaterialDownload(
      course.courseId,
      material.moduleId,
      material.id,
      inlineView: false,
    );

    if (material.isAudioVideo) {
      final mediaArgs = MediaPlayerArgs(
        courseId: course.courseId,
        scope: MediaPreviewScope.content,
        itemId: material.id,
        endpointPath: viewEndpoint,
        downloadEndpointPath: downloadEndpoint,
        fileName: material.fileName,
        fileSizeBytes: material.fileSize,
        isVideo: MediaLimits.isVideoExtension(material.normalizedExtension),
        preventRecording: preventRecording,
        allowDeviceDownload: allowDeviceDownload,
      );
      if (onOpenMediaOverride != null) {
        onOpenMediaOverride!(mediaArgs);
        return;
      }
      if (GoRouter.maybeOf(context) != null) {
        await context.push(
          AppRouter.mediaPlayerLocation(course.courseId),
          extra: mediaArgs,
        );
      } else {
        await Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(
            builder: (_) => MediaPlayerScreen(args: mediaArgs),
          ),
        );
      }
      return;
    }

    if (material.fileSize > MediaLimits.maxGeneralFileBytes) {
      await AppDialog.show<void>(
        context,
        title: context.l10n.contentFileTooLargePreviewTitle,
        message: context.l10n.contentFileTooLargePreviewBody(
          material.fileName,
          ContentUiHelper.formatFileSize(material.fileSize),
        ),
        icon: AppIcons.lock,
        actions: [
          AppDialogAction.primary(label: context.l10n.contentGotItAction),
        ],
      );
      return;
    }

    final args = AttachmentViewerArgs(
      courseId: course.courseId,
      attachmentId: material.id,
      endpointPath: viewEndpoint,
      downloadEndpointPath: downloadEndpoint,
      fileName: material.fileName,
      fileSizeBytes: material.fileSize,
      preventRecording: preventRecording,
      allowDeviceDownload: allowDeviceDownload,
    );
    if (onOpenAttachmentOverride != null) {
      onOpenAttachmentOverride!(args);
      return;
    }
    if (GoRouter.maybeOf(context) != null) {
      await context.push(
        AppRouter.attachmentPreviewLocation(course.courseId),
        extra: args,
      );
    } else {
      await Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(
          builder: (_) => SecureAttachmentViewerScreen(args: args),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canManage = ContentUiHelper.canManageContent(course);

    return BlocConsumer<CourseContentBloc, CourseContentState>(
      bloc: bloc,
      listenWhen: (prev, curr) =>
          prev.actionTimestamp != curr.actionTimestamp ||
          prev.accessRevoked != curr.accessRevoked,
      listener: (context, state) {
        if (ModalRoute.of(context)?.isCurrent != true) return;
        if (state.accessRevoked) {
          onAccessRevoked?.call();
          return;
        }
        final successMsg = ContentUiHelper.mutationSuccessToast(
          state.lastMutation,
          l10n,
        );
        if (successMsg != null) {
          SnackBarUtils.showSuccess(context, successMsg);
          bloc.add(const CourseContentFeedbackCleared());
          return;
        }
        if (state.actionError != null &&
            state.actionError!.isNotEmpty &&
            state.hasVisibleContent) {
          SnackBarUtils.showError(
            context,
            ContentUiHelper.resolveActionError(state, l10n),
          );
          bloc.add(const CourseContentFeedbackCleared());
        }
      },
      builder: (context, state) {
        return SliverMainAxisGroup(
          slivers: [
            if (!state.hasVisibleContent &&
                (state.status == CourseContentStatus.initial ||
                    state.status == CourseContentStatus.loading))
              const SliverToBoxAdapter(child: ContentSkeletonList(itemCount: 3))
            else if (!state.hasVisibleContent &&
                state.status == CourseContentStatus.error)
              SliverToBoxAdapter(
                child: EmptyStateIndicator(
                  icon: AppIcons.statusError,
                  title: l10n.contentLoadErrorTitle,
                  message: ContentUiHelper.resolveActionError(state, l10n),
                  actionText: l10n.retry,
                  onAction: () => bloc.add(
                    const CourseContentLoadRequested(forceRefresh: true),
                  ),
                ),
              )
            else if (state.modules.isEmpty)
              SliverToBoxAdapter(
                child: EmptyStateIndicator(
                  icon: AppIcons.content,
                  title: l10n.contentEmptyTitle,
                  message: canManage
                      ? l10n.contentEmptyInstructorSubtitle
                      : l10n.contentEmptyStudentSubtitle,
                  actionText: canManage ? l10n.contentAddModuleAction : null,
                  onAction: canManage ? () => _openModuleEditor(context) : null,
                ),
              )
            else ...[
              _buildModuleListSliver(context, state, canManage),
              if (canManage)
                const SliverToBoxAdapter(child: SizedBox(height: 72)),
            ],
          ],
        );
      },
    );
  }

  Widget _buildModuleListSliver(
    BuildContext context,
    CourseContentState state,
    bool canManage,
  ) {
    final modules = state.modules;
    final moduleIds = modules.map((m) => m.moduleId).toList(growable: false);

    Widget buildItem(int index) {
      final mod = modules[index];
      final bottomPad = index == modules.length - 1 ? 0.0 : AppSpacing.md;
      return KeyedSubtree(
        key: ValueKey<String>('module_item_${mod.moduleId}'),
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomPad),
          child: MaterialModuleCard(
            module: mod,
            index: index,
            totalModules: modules.length,
            isExpanded: state.expandedModuleIds.contains(mod.moduleId),
            canManage: canManage,
            isBusy: state.busyModuleIds.contains(mod.moduleId),
            isReorderingModules: state.isReorderingModules,
            isReorderingMaterials: state.reorderingModuleIds.contains(
              mod.moduleId,
            ),
            busyMaterialIds: state.busyMaterialIds,
            onToggleExpand: () =>
                bloc.add(CourseContentModuleExpansionToggled(mod.moduleId)),
            onAddContent: canManage
                ? () => _openMaterialUpload(
                    context,
                    modules: modules,
                    presetModuleId: mod.moduleId,
                  )
                : null,
            onEdit: canManage
                ? () => _openModuleEditor(context, initialModule: mod)
                : null,
            onMoveUp: canManage && index > 0
                ? () => _dispatchModuleSwap(moduleIds, index, -1)
                : null,
            onMoveDown: canManage && index < modules.length - 1
                ? () => _dispatchModuleSwap(moduleIds, index, 1)
                : null,
            onDelete: canManage
                ? () => _confirmDeleteModule(context, mod)
                : null,
            onViewMaterial: (mat) => _openMaterial(context, mat),
            canDownloadMaterial: _canDownloadToDevice,
            onSaveMaterial: (mat) => _saveMaterialToDevice(context, mat),
            onEditMaterialRestrictions: canManage
                ? (mat) => _openEditRestrictions(context, mod.moduleId, mat)
                : null,
            onDeleteMaterial: canManage
                ? (mat) => _confirmDeleteMaterial(context, mod.moduleId, mat)
                : null,
            onReorderMaterials: canManage
                ? (oldIdx, newIdx) => _dispatchReorder(
                    mod.materials.map((m) => m.id).toList(growable: false),
                    oldIdx,
                    newIdx,
                    (ids) => bloc.add(
                      CourseContentMaterialsReordered(
                        moduleId: mod.moduleId,
                        orderedMaterialIds: ids,
                      ),
                    ),
                  )
                : null,
            onSwapMaterials: canManage
                ? (ids) => bloc.add(
                    CourseContentMaterialsReordered(
                      moduleId: mod.moduleId,
                      orderedMaterialIds: ids,
                    ),
                  )
                : null,
          ),
        ),
      );
    }

    if (canManage && modules.length > 1) {
      return SliverReorderableList(
        itemCount: modules.length,
        onReorderItem: (oldIdx, newIdx) => _dispatchReorder(
          moduleIds,
          oldIdx,
          newIdx,
          (ids) => bloc.add(CourseContentModulesReordered(ids)),
        ),
        proxyDecorator: (child, index, animation) => Material(
          elevation: 4,
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
          child: child,
        ),
        itemBuilder: (_, index) => buildItem(index),
      );
    }

    return SliverList.builder(
      itemCount: modules.length,
      itemBuilder: (_, index) => buildItem(index),
    );
  }

  void _dispatchModuleSwap(List<String> moduleIds, int index, int delta) {
    final swapped = ContentUiHelper.swapIds(moduleIds, index, delta);
    if (swapped != null) {
      bloc.add(CourseContentModulesReordered(swapped));
    }
  }

  void _dispatchReorder(
    List<String> ids,
    int oldIdx,
    int newIdx,
    ValueChanged<List<String>> emitOrder,
  ) {
    if (newIdx == oldIdx) return;
    final next = List<String>.of(ids);
    final moved = next.removeAt(oldIdx);
    next.insert(newIdx, moved);
    emitOrder(List<String>.unmodifiable(next));
  }
}
