import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/material_module.dart';
import '../bloc/course_content_bloc.dart';
import '../bloc/course_content_event.dart';
import '../bloc/course_content_state.dart';
import '../utils/content_ui_helper.dart';

/// Modal bottom sheet for creating or editing a [MaterialModule] with a
/// `_hasChanges` no-op guard and inline validation.
class ModuleEditorSheet extends StatefulWidget {
  final MaterialModule? initialModule;

  const ModuleEditorSheet({super.key, this.initialModule});

  static Future<bool?> show(
    BuildContext context, {
    required CourseContentBloc bloc,
    MaterialModule? initialModule,
  }) {
    final l10n = context.l10n;
    final title = initialModule == null
        ? l10n.contentNewModuleTitle
        : l10n.contentEditModuleTitle;

    return AppEditorSheet.show<bool>(
      context: context,
      title: title,
      child: BlocProvider<CourseContentBloc>.value(
        value: bloc,
        child: ModuleEditorSheet(initialModule: initialModule),
      ),
    );
  }

  @override
  State<ModuleEditorSheet> createState() => _ModuleEditorSheetState();
}

class _ModuleEditorSheetState extends State<ModuleEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descController;

  bool get _isEditMode => widget.initialModule != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialModule;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _descController = TextEditingController(text: initial?.description ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  bool get _hasChanges {
    final initial = widget.initialModule;
    if (initial == null) {
      return _nameController.text.trim().isNotEmpty ||
          _descController.text.trim().isNotEmpty;
    }
    final nextName = _nameController.text.trim();
    final nextDesc = _descController.text.trim();
    final prevDesc = initial.description?.trim() ?? '';
    return nextName != initial.name.trim() || nextDesc != prevDesc;
  }

  void _submit(BuildContext context) {
    if (_isEditMode && !_hasChanges) {
      Navigator.of(context).pop(false);
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusManager.instance.primaryFocus?.unfocus();

    final bloc = context.read<CourseContentBloc>();
    final name = _nameController.text.trim();
    final rawDesc = _descController.text.trim();
    final desc = rawDesc.isEmpty ? null : rawDesc;

    if (_isEditMode) {
      bloc.add(
        CourseContentUpdateModuleRequested(
          moduleId: widget.initialModule!.moduleId,
          name: name,
          description: desc,
        ),
      );
    } else {
      bloc.add(
        CourseContentCreateModuleRequested(name: name, description: desc),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocConsumer<CourseContentBloc, CourseContentState>(
      listenWhen: (prev, curr) =>
          prev.submitSuccessTimestamp != curr.submitSuccessTimestamp ||
          prev.actionTimestamp != curr.actionTimestamp,
      listener: (context, state) {
        if (state.accessRevoked) {
          Navigator.of(context).pop(false);
          return;
        }
        if (state.lastMutation == CourseContentMutationType.moduleCreated ||
            state.lastMutation == CourseContentMutationType.moduleUpdated) {
          Navigator.of(context).pop(true);
          return;
        }
        if (state.actionError != null &&
            state.actionError!.isNotEmpty &&
            state.fieldErrors == null) {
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
        final nameServerErr = state.fieldErrors?['name']?.firstOrNull;
        final descServerErr = state.fieldErrors?['description']?.firstOrNull;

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
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppTextField(
                        key: const Key('module_name_field'),
                        controller: _nameController,
                        label: l10n.contentModuleNameLabel,
                        hintText: l10n.contentModuleNameHint,
                        maxLength: ContentUiHelper.moduleNameMaxLength,
                        textInputAction: TextInputAction.next,
                        enabled: !state.isSubmittingModule,
                        errorText: nameServerErr,
                        validator: (val) {
                          final trimmed = val?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return l10n.contentModuleNameRequiredError;
                          }
                          if (trimmed.length >
                              ContentUiHelper.moduleNameMaxLength) {
                            return l10n.contentModuleNameMaxLengthError(
                              ContentUiHelper.moduleNameMaxLength,
                            );
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        key: const Key('module_description_field'),
                        controller: _descController,
                        label: l10n.contentModuleDescriptionLabel,
                        hintText: l10n.contentModuleDescriptionHint,
                        maxLines: 4,
                        minLines: 2,
                        maxLength: ContentUiHelper.moduleDescriptionMaxLength,
                        textInputAction: TextInputAction.newline,
                        enabled: !state.isSubmittingModule,
                        errorText: descServerErr,
                        validator: (val) {
                          final trimmed = val?.trim() ?? '';
                          if (trimmed.length >
                              ContentUiHelper.moduleDescriptionMaxLength) {
                            return l10n.contentModuleDescriptionMaxLengthError(
                              ContentUiHelper.moduleDescriptionMaxLength,
                            );
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: AppActionButton(
                key: const Key('module_submit_button'),
                label: state.isSubmittingModule
                    ? (_isEditMode
                          ? l10n.contentUpdatingModuleButton
                          : l10n.contentCreatingModuleButton)
                    : (_isEditMode
                          ? l10n.contentUpdateModuleButton
                          : l10n.contentCreateModuleButton),
                isLoading: state.isSubmittingModule,
                onPressed: state.isSubmittingModule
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
