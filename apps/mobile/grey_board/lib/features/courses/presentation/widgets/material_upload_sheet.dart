import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/media_limits.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_dropdown.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/app_selection_modal.dart';
import '../../../../core/widgets/course_attachment_picker.dart';
import '../../domain/entities/course_content_inputs.dart';
import '../../domain/entities/material_module.dart';
import '../bloc/course_content_bloc.dart';
import '../bloc/course_content_event.dart';
import '../bloc/course_content_state.dart';
import '../utils/content_ui_helper.dart';

typedef ContentFilePickerCallback = Future<List<PickedAttachmentData>> Function(
  BuildContext context,
);

/// Modal bottom sheet for uploading a single material file into a selected
/// [MaterialModule], reusing [CourseAttachmentPicker] and staging cleanup.
class MaterialUploadSheet extends StatefulWidget {
  final List<MaterialModule> modules;
  final String? presetModuleId;
  final bool initialIsDownloadable;
  final ContentFilePickerCallback? pickFile;

  const MaterialUploadSheet({
    super.key,
    required this.modules,
    this.presetModuleId,
    this.initialIsDownloadable = false,
    this.pickFile,
  });

  static Future<bool?> show(
    BuildContext context, {
    required CourseContentBloc bloc,
    required List<MaterialModule> modules,
    String? presetModuleId,
    bool initialIsDownloadable = false,
    ContentFilePickerCallback? pickFile,
  }) {
    return AppEditorSheet.show<bool>(
      context: context,
      title: context.l10n.contentUploadTitle,
      child: BlocProvider<CourseContentBloc>.value(
        value: bloc,
        child: MaterialUploadSheet(
          modules: modules,
          presetModuleId: presetModuleId,
          initialIsDownloadable: initialIsDownloadable,
          pickFile: pickFile,
        ),
      ),
    );
  }

  @override
  State<MaterialUploadSheet> createState() => _MaterialUploadSheetState();
}

class _MaterialUploadSheetState extends State<MaterialUploadSheet> {
  String? _selectedModuleId;
  String? _moduleError;
  String? _fileError;
  AttachmentUploadInput? _pickedFile;
  UploadCancelSignal? _activeCancelSignal;
  final Set<String> _stagedPaths = <String>{};
  late bool _isDownloadable;
  bool _isScreenProtected = false;

  @override
  void initState() {
    super.initState();
    _isDownloadable = widget.initialIsDownloadable;
    final preset = widget.presetModuleId?.trim();
    if (preset != null &&
        preset.isNotEmpty &&
        widget.modules.any((m) => m.moduleId == preset)) {
      _selectedModuleId = preset;
    } else if (widget.modules.length == 1) {
      _selectedModuleId = widget.modules.first.moduleId;
    }
  }

  @override
  void dispose() {
    _activeCancelSignal?.cancel();
    unawaited(CourseAttachmentPicker.cleanupStagedFiles(_stagedPaths));
    super.dispose();
  }

  Future<void> _handlePickFile() async {
    final picked = widget.pickFile != null
        ? await widget.pickFile!(context)
        : await CourseAttachmentPicker.show(
            context,
            allowMultiple: false,
            maxSingleFileBytes: MediaLimits.maxVideoBytes,
            maxBytesForExtension: MediaLimits.maxBytesForCourseContentExtension,
            allowedExtensions: MediaLimits.allowedCourseContentExtensions,
          );
    if (!mounted || picked.isEmpty) return;

    final file = picked.first;
    final oldPath = _pickedFile?.filePath;
    if (oldPath != null && oldPath.isNotEmpty && oldPath != file.filePath) {
      _stagedPaths.remove(oldPath);
      unawaited(CourseAttachmentPicker.cleanupStagedFiles([oldPath]));
    }
    if (file.filePath.isNotEmpty) {
      _stagedPaths.add(file.filePath);
    }

    setState(() {
      _fileError = null;
      _pickedFile = AttachmentUploadInput(
        filePath: file.filePath,
        fileName: file.fileName,
        sizeBytes: file.sizeBytes,
        mimeType: file.mimeType,
        bytes: file.bytes,
      );
    });
  }

  void _submit(BuildContext context) {
    final l10n = context.l10n;
    final moduleId = _selectedModuleId?.trim() ?? '';
    final file = _pickedFile;
    setState(() {
      _moduleError = moduleId.isEmpty
          ? l10n.contentSelectModuleRequiredError
          : null;
      _fileError = file == null ? l10n.contentFileRequiredError : null;
    });
    if (moduleId.isEmpty || file == null) return;

    _activeCancelSignal?.cancel();
    final signal = UploadCancelSignal();
    _activeCancelSignal = signal;

    context.read<CourseContentBloc>().add(
      CourseContentUploadMaterialRequested(
        moduleId: moduleId,
        file: file,
        isDownloadable: _isDownloadable,
        isScreenProtected: _isScreenProtected,
        cancelSignal: signal,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return BlocConsumer<CourseContentBloc, CourseContentState>(
      listenWhen: (prev, curr) =>
          prev.submitSuccessTimestamp != curr.submitSuccessTimestamp ||
          prev.actionTimestamp != curr.actionTimestamp,
      listener: (context, state) {
        if (state.accessRevoked) {
          Navigator.of(context).pop(false);
          return;
        }
        if (state.lastMutation == CourseContentMutationType.materialUploaded) {
          _activeCancelSignal = null;
          Navigator.of(context).pop(true);
          return;
        }
        if (state.actionError != null && state.actionError!.isNotEmpty) {
          SnackBarUtils.showError(
            context,
            ContentUiHelper.resolveActionError(state, l10n),
          );
          context.read<CourseContentBloc>().add(
            const CourseContentFeedbackCleared(),
          );
        }
      },
      builder: (context, state) {
        final dropdownItems = widget.modules
            .map(
              (m) => SelectionItem<String>(
                value: m.moduleId,
                label: m.name,
                icon: AppIcons.moduleFolder,
              ),
            )
            .toList(growable: false);

        final progress = state.uploadProgress;
        final percent = progress != null ? (progress * 100).round() : 0;

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppDropdown<String>(
                      triggerKey: const Key('upload_module_dropdown'),
                      label: l10n.contentSelectModuleLabel,
                      hintText: l10n.contentSelectModuleHint,
                      value: _selectedModuleId,
                      items: dropdownItems,
                      enabled: !state.isUploadingMaterial,
                      errorText: _moduleError,
                      onChanged: (val) => setState(() {
                        _selectedModuleId = val;
                        _moduleError = null;
                      }),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      l10n.contentMaterialFileLabel,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _buildFilePickerCard(context, theme, l10n, state),
                    if (_fileError != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        _fileError!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xs + 2),
                    Text(
                      l10n.contentFilePickerHint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppContentCard(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs,
                      ),
                      child: Column(
                        children: [
                          SwitchListTile.adaptive(
                            key: const Key('upload_is_downloadable_switch'),
                            value: _isDownloadable,
                            onChanged: state.isUploadingMaterial
                                ? null
                                : (v) => setState(() => _isDownloadable = v),
                            title: Text(
                              l10n.contentIsDownloadableLabel,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              l10n.contentIsDownloadableSubtitle,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const Divider(height: 1),
                          SwitchListTile.adaptive(
                            key: const Key('upload_is_screen_protected_switch'),
                            value: _isScreenProtected,
                            onChanged: state.isUploadingMaterial
                                ? null
                                : (v) => setState(() => _isScreenProtected = v),
                            title: Text(
                              l10n.contentIsScreenProtectedLabel,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              l10n.contentIsScreenProtectedSubtitle,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (state.isUploadingMaterial && progress != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusPill,
                        ),
                        child: LinearProgressIndicator(
                          value: progress > 0 ? progress : null,
                          minHeight: 6,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        l10n.contentUploadProgressLabel(percent),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: AppActionButton(
                key: const Key('upload_content_submit_button'),
                label: state.isUploadingMaterial
                    ? l10n.contentUploadingButton
                    : l10n.contentUploadButton,
                icon: AppIcons.upload,
                isLoading: state.isUploadingMaterial,
                onPressed: state.isUploadingMaterial
                    ? null
                    : () => _submit(context),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFilePickerCard(
    BuildContext context,
    ThemeData theme,
    AppLocalizations l10n,
    CourseContentState state,
  ) {
    final file = _pickedFile;
    final hasError = _fileError != null;
    final isOled = theme.isOled;
    final iconBg = isOled
        ? AppColors.oledSurface
        : theme.colorScheme.surfaceContainerHighest.withValues(
            alpha: theme.isDark ? 0.6 : 0.75,
          );
    final fileIcon = file == null
        ? AppIcons.upload
        : ContentUiHelper.iconForFile(
            fileName: file.fileName,
            mimeType: file.mimeType,
          );

    return AppContentCard(
      padding: EdgeInsets.zero,
      borderColor: hasError ? theme.colorScheme.error : null,
      child: InkWell(
        key: const Key('upload_pick_file_button'),
        onTap: state.isUploadingMaterial ? null : _handlePickFile,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                alignment: Alignment.center,
                child: Icon(
                  fileIcon,
                  key: const Key('upload_picked_file_icon'),
                  size: 20,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      file == null
                          ? l10n.contentNoFileChosenLabel
                          : '\u2066${file.fileName}\u2069',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (file != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        ContentUiHelper.formatFileSize(file.sizeBytes),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                file == null
                    ? l10n.contentChooseFileAction
                    : l10n.contentReplaceFileAction,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
