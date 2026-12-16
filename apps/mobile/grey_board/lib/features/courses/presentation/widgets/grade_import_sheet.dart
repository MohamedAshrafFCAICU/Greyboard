import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/media_limits.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_error_l10n.dart';
import '../../../../core/utils/media_file_validator.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../domain/entities/course_grades_inputs.dart';
import '../bloc/course_grades_bloc.dart';
import '../bloc/course_grades_event.dart';
import '../bloc/course_grades_state.dart';
import '../utils/grades_ui_helper.dart';

typedef GradebookPickExcelCallback = Future<XFile?> Function();

/// Modal bottom sheet for importing external `.xlsx` grade columns.
class GradeImportSheet extends StatefulWidget {
  final CourseGradesBloc bloc;
  final String courseId;
  final GradebookPickExcelCallback? pickExcelFile;

  const GradeImportSheet({
    super.key,
    required this.bloc,
    required this.courseId,
    this.pickExcelFile,
  });

  static Future<void> showAndImport(
    BuildContext context, {
    required CourseGradesBloc bloc,
    required String courseId,
    GradebookPickExcelCallback? pickExcelFile,
  }) async {
    final imported = await AppEditorSheet.show<bool>(
      context: context,
      title: context.l10n.gradesImportSheetTitle,
      child: BlocProvider<CourseGradesBloc>.value(
        value: bloc,
        child: GradeImportSheet(
          bloc: bloc,
          courseId: courseId,
          pickExcelFile: pickExcelFile,
        ),
      ),
    );
    if (imported == true && context.mounted) {
      SnackBarUtils.showSuccess(context, context.l10n.gradesImportSuccessToast);
      if (!bloc.isClosed) {
        bloc.add(const CourseGradesFeedbackCleared());
      }
    }
  }

  @override
  State<GradeImportSheet> createState() => _GradeImportSheetState();
}

class _GradeImportSheetState extends State<GradeImportSheet> {
  String? _filePath;
  String? _fileName;
  Uint8List? _bytes;
  String? _inlineError;
  DateTime? _initialSuccessTs;

  @override
  void initState() {
    super.initState();
    _initialSuccessTs = widget.bloc.state.submitSuccessTimestamp;
  }

  Future<void> _pickFile() async {
    final l10n = context.l10n;
    try {
      final XFile? xFile;
      String displayName;
      Uint8List? bytes;
      var path = '';

      if (widget.pickExcelFile != null) {
        xFile = await widget.pickExcelFile!();
        if (xFile == null || !mounted) return;
        displayName = xFile.name.trim().isNotEmpty
            ? xFile.name.trim()
            : xFile.path.split(RegExp(r'[/\\]')).last.trim();
        path = xFile.path.trim();
        if (path.isEmpty) {
          bytes = await xFile.readAsBytes();
        }
      } else {
        final picked = await FilePicker.pickFile(type: FileType.any);
        if (picked == null || !mounted) return;
        displayName = picked.name.trim().isNotEmpty
            ? picked.name.trim()
            : 'grades.xlsx';
        final rawPath = picked.path?.trim() ?? '';
        if (rawPath.isNotEmpty &&
            !rawPath.startsWith('content://') &&
            File(rawPath).existsSync()) {
          path = rawPath;
          xFile = XFile(rawPath, name: displayName);
        } else {
          final builder = BytesBuilder(copy: false);
          await for (final chunk in picked.readAsByteStream()) {
            builder.add(chunk);
            if (builder.length > MediaLimits.maxDocumentBytes) {
              if (!mounted) return;
              setState(() {
                _inlineError = l10n.attachmentValidationErrorMessage(
                  MediaValidationErrorCode.fileTooLarge,
                );
              });
              return;
            }
          }
          bytes = builder.takeBytes();
          xFile = XFile.fromData(bytes, path: displayName, name: displayName);
        }
      }

      if (displayName.isEmpty) displayName = 'grades.xlsx';
      final validation = await MediaFileValidator.validateAttachment(
        xFile,
        fileNameOverride: displayName,
        maxBytes: MediaLimits.maxDocumentBytes,
        allowedExtensions: const {'xlsx'},
      );
      if (!mounted) return;
      if (!validation.isValid) {
        setState(() {
          _inlineError = l10n.attachmentValidationErrorMessage(
            validation.errorCode ??
                MediaValidationErrorCode.disallowedExtension,
          );
        });
        return;
      }

      setState(() {
        _filePath = path;
        _fileName = validation.safeFileName ?? displayName;
        _bytes = bytes;
        _inlineError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _inlineError = l10n.attachmentErrorUnreadable;
      });
    }
  }

  void _submit() {
    if (_fileName == null || widget.bloc.isClosed) return;
    setState(() => _inlineError = null);
    widget.bloc.add(
      CourseGradesImportExternalRequested(
        ImportExternalGradesInput(
          courseId: widget.courseId,
          filePath: _filePath ?? '',
          fileName: _fileName!,
          bytes: _bytes,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final bottomPad = AppLayout.bottomSheetClearance(context);

    return BlocConsumer<CourseGradesBloc, CourseGradesState>(
      bloc: widget.bloc,
      listenWhen: (prev, curr) =>
          prev.submitSuccessTimestamp != curr.submitSuccessTimestamp ||
          prev.actionTimestamp != curr.actionTimestamp,
      listener: (context, state) {
        if (state.submitSuccessTimestamp != null &&
            state.submitSuccessTimestamp != _initialSuccessTs &&
            state.actionError == null) {
          Navigator.of(context).pop(true);
          return;
        }
        if (state.actionError != null && state.actionError!.isNotEmpty) {
          setState(() {
            _inlineError = GradesUiHelper.resolveError(
              state.actionErrorCode,
              state.actionError,
              l10n,
            );
          });
          if (!widget.bloc.isClosed) {
            widget.bloc.add(const CourseGradesFeedbackCleared());
          }
        }
      },
      builder: (context, state) {
        final hasFile = _fileName != null;
        return SingleChildScrollView(
          padding: EdgeInsetsDirectional.fromSTEB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            bottomPad,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              AppContentCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.gradesImportGuideTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '• ${l10n.gradesImportGuideCol1}\n'
                      '• ${l10n.gradesImportGuideCol2}\n'
                      '• ${l10n.gradesImportGuideMax}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppContentCard(
                key: const Key('grade_import_picker_card'),
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Icon(
                      AppIcons.importExcel,
                      size: 22,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        _fileName ?? l10n.gradesImportPickFileAction,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: hasFile
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: hasFile
                              ? theme.colorScheme.onSurface
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppActionButton(
                      key: const Key('grade_import_pick_button'),
                      label: hasFile
                          ? l10n.gradesImportChangeFileAction
                          : l10n.gradesImportPickFileAction,
                      variant: AppButtonVariant.outline,
                      isFullWidth: false,
                      onPressed: state.isSubmitting ? null : _pickFile,
                    ),
                  ],
                ),
              ),
              if (_inlineError != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _inlineError!,
                  key: const Key('grade_import_inline_error'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              AppActionButton(
                key: const Key('grade_import_submit_button'),
                label: l10n.gradesImportSubmitAction,
                icon: AppIcons.upload,
                isFullWidth: true,
                isLoading: state.isSubmitting,
                onPressed: hasFile && !state.isSubmitting ? _submit : null,
              ),
            ],
          ),
        );
      },
    );
  }
}
