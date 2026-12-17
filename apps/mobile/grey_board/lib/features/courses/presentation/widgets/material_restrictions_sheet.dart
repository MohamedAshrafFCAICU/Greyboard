import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../domain/entities/course_material.dart';
import '../bloc/course_content_bloc.dart';
import '../bloc/course_content_event.dart';
import '../bloc/course_content_state.dart';
import '../utils/content_ui_helper.dart';

/// Instructor/Creator sheet for editing per-file [CourseMaterial] restrictions
/// (`isDownloadable`, `isScreenProtected`) via `PATCH .../restrictions`.
class MaterialRestrictionsSheet extends StatefulWidget {
  final String moduleId;
  final CourseMaterial material;

  const MaterialRestrictionsSheet({
    super.key,
    required this.moduleId,
    required this.material,
  });

  /// Opens the sheet on the root navigator and triggers the post-pop success
  /// toast once the sheet closes cleanly.
  static Future<void> showAndUpdate(
    BuildContext context, {
    required CourseContentBloc bloc,
    required String moduleId,
    required CourseMaterial material,
  }) async {
    final l10n = context.l10n;
    final updated = await AppEditorSheet.show<bool>(
      context: context,
      title: l10n.contentEditRestrictionsTitle,
      child: BlocProvider<CourseContentBloc>.value(
        value: bloc,
        child: MaterialRestrictionsSheet(
          moduleId: moduleId,
          material: material,
        ),
      ),
    );
    if (updated == true && context.mounted) {
      SnackBarUtils.showSuccess(context, l10n.contentRestrictionsUpdatedToast);
      if (!bloc.isClosed) {
        bloc.add(const CourseContentFeedbackCleared());
      }
    }
  }

  @override
  State<MaterialRestrictionsSheet> createState() =>
      _MaterialRestrictionsSheetState();
}

class _MaterialRestrictionsSheetState extends State<MaterialRestrictionsSheet> {
  late bool _isDownloadable;
  late bool _isScreenProtected;

  @override
  void initState() {
    super.initState();
    _isDownloadable = widget.material.isDownloadable;
    _isScreenProtected = widget.material.isScreenProtected;
  }

  bool get _hasChanges =>
      _isDownloadable != widget.material.isDownloadable ||
      _isScreenProtected != widget.material.isScreenProtected;

  void _submit(BuildContext context) {
    if (!_hasChanges) return;
    context.read<CourseContentBloc>().add(
      CourseContentUpdateMaterialRestrictionsRequested(
        moduleId: widget.moduleId,
        materialId: widget.material.id,
        isDownloadable: _isDownloadable,
        isScreenProtected: _isScreenProtected,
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
          prev.actionTimestamp != curr.actionTimestamp ||
          prev.accessRevoked != curr.accessRevoked,
      listener: (context, state) {
        if (state.accessRevoked) {
          Navigator.of(context).pop(false);
          return;
        }
        if (state.lastMutation ==
            CourseContentMutationType.materialRestrictionsUpdated) {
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
        final isSaving = state.busyMaterialIds.contains(widget.material.id);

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
                    Text(
                      '\u2066${widget.material.fileName}\u2069',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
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
                            key: const Key(
                              'restrictions_is_downloadable_switch',
                            ),
                            value: _isDownloadable,
                            onChanged: isSaving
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
                            key: const Key(
                              'restrictions_is_screen_protected_switch',
                            ),
                            value: _isScreenProtected,
                            onChanged: isSaving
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
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: AppActionButton(
                key: const Key('restrictions_save_button'),
                label: isSaving ? l10n.savingChangesAction : l10n.save,
                isLoading: isSaving,
                onPressed: (isSaving || !_hasChanges)
                    ? null
                    : () => _submit(context),
              ),
            ),
          ],
        );
      },
    );
  }
}
