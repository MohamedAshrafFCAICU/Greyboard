import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/media_limits.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_file_validator.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/app_number_field.dart';
import '../../../../core/widgets/app_segmented_tabs.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/course_enums.dart';
import '../../domain/entities/cover_image_upload_input.dart';
import '../../domain/entities/create_course_input.dart';
import '../../domain/entities/create_course_result.dart';
import '../bloc/create_course_cubit.dart';
import '../bloc/create_course_state.dart';
import '../utils/course_ui_helper.dart';

typedef CoverImagePickerCallback = Future<CoverImageUploadInput?> Function();

enum _CoverInputMode { upload, url }

/// Two-step modal bottom sheet for creating a course (`POST /api/course`).
///
/// Scopes its own [CreateCourseCubit] inside the sheet so root-navigator
/// bottom-sheet routes never lose BLoC state. Pops with [CreateCourseResult] on
/// success.
class CreateCourseSheet extends StatefulWidget {
  final CoverImagePickerCallback? pickCoverImage;
  final CreateCourseCubit? cubit;

  const CreateCourseSheet({super.key, this.pickCoverImage, this.cubit});

  static Future<CreateCourseResult?> show(
    BuildContext context, {
    CoverImagePickerCallback? pickCoverImage,
    CreateCourseCubit? cubit,
  }) {
    return AppEditorSheet.show<CreateCourseResult>(
      context: context,
      title: context.l10n.createCourseAction,
      child: CreateCourseSheet(pickCoverImage: pickCoverImage, cubit: cubit),
    );
  }

  @override
  State<CreateCourseSheet> createState() => _CreateCourseSheetState();
}

class _CreateCourseSheetState extends State<CreateCourseSheet> {
  late final CreateCourseCubit _cubit;
  late final bool _ownsCubit;

  final _step1FormKey = GlobalKey<FormState>();
  final _step2FormKey = GlobalKey<FormState>();

  final _courseNameController = TextEditingController();
  final _courseCodeController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _coverUrlController = TextEditingController();
  final _maxStudentsController = TextEditingController(text: '50');
  final _domainController = TextEditingController();
  final _coursePolicyController = TextEditingController();
  final _gradingPolicyController = TextEditingController();

  int _step = 0;
  _CoverInputMode _coverMode = _CoverInputMode.upload;
  CoverImageUploadInput? _pickedCover;
  String? _coverFileError;

  CourseVisibility _visibility = CourseVisibility.private;
  bool _autoStudentId = false;
  bool _allowWaitlist = false;

  @override
  void initState() {
    super.initState();
    if (widget.cubit != null) {
      _cubit = widget.cubit!;
      _ownsCubit = false;
    } else {
      _cubit = sl<CreateCourseCubit>();
      _ownsCubit = true;
    }
  }

  @override
  void dispose() {
    _courseNameController.dispose();
    _courseCodeController.dispose();
    _descriptionController.dispose();
    _coverUrlController.dispose();
    _maxStudentsController.dispose();
    _domainController.dispose();
    _coursePolicyController.dispose();
    _gradingPolicyController.dispose();
    if (_ownsCubit) {
      _cubit.close();
    }
    super.dispose();
  }

  Future<CoverImageUploadInput?> _defaultPickCoverImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: MediaLimits.pickerMaxWidth,
      maxHeight: MediaLimits.pickerMaxHeight,
      imageQuality: MediaLimits.pickerImageQuality,
    );
    if (picked == null) return null;

    final validation = await MediaFileValidator.validateImage(
      picked,
      filePrefix: 'course_cover',
      maxBytes: MediaLimits.maxProfilePictureBytes,
    );
    if (!validation.isValid) {
      if (mounted) {
        setState(() {
          _pickedCover = null;
          _coverFileError = _localizedMediaValidationError(
            validation.errorCode ?? MediaValidationErrorCode.unreadable,
          );
        });
      }
      return null;
    }

    final Uint8List bytes = await picked.readAsBytes();
    final leafName = picked.name.isNotEmpty
        ? picked.name
        : picked.path.split(RegExp(r'[/\\]')).last;
    return CoverImageUploadInput(
      filePath: picked.path,
      fileName: leafName,
      bytes: bytes,
    );
  }

  Future<void> _handlePickCover() async {
    setState(() => _coverFileError = null);
    final picker = widget.pickCoverImage ?? _defaultPickCoverImage;
    final selected = await picker();
    if (!mounted || selected == null) return;
    setState(() {
      _pickedCover = selected;
      _coverFileError = null;
      _coverUrlController.clear();
    });
  }

  void _onCoverModeChanged(_CoverInputMode mode) {
    if (_coverMode == mode) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _coverMode = mode;
      _coverFileError = null;
      if (mode == _CoverInputMode.url) {
        _pickedCover = null;
      } else {
        _coverUrlController.clear();
      }
    });
  }

  void _goToStep(int targetStep) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _step = targetStep);
  }

  void _continueToStep2() {
    final isValid = _step1FormKey.currentState?.validate() ?? false;
    if (!isValid || _coverFileError != null) return;
    _goToStep(1);
  }

  void _submit() {
    final isValid = _step2FormKey.currentState?.validate() ?? false;
    if (!isValid) return;
    FocusManager.instance.primaryFocus?.unfocus();

    final parsedMax = CourseUiHelper.parseOptionalMaxStudents(
      _maxStudentsController.text,
    );

    final input = CreateCourseInput(
      courseName: _courseNameController.text.trim(),
      courseCode: _nullableTrimmed(_courseCodeController.text),
      description: _nullableTrimmed(_descriptionController.text),
      maxStudents: parsedMax,
      specifiedDomain: _nullableTrimmed(_domainController.text),
      coursePolicy: _nullableTrimmed(_coursePolicyController.text),
      gradingPolicy: _nullableTrimmed(_gradingPolicyController.text),
      idGenType: _autoStudentId
          ? StudentIdGenerationType.auto
          : StudentIdGenerationType.manual,
      allowWaitlist: _allowWaitlist,
      visibility: _visibility,
      coverImage: _coverMode == _CoverInputMode.upload ? _pickedCover : null,
      coverImageUrl: _coverMode == _CoverInputMode.url
          ? _nullableTrimmed(_coverUrlController.text)
          : null,
    );

    _cubit.submit(input);
  }

  String? _nullableTrimmed(String raw) {
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  String _localizedMediaValidationError(MediaValidationErrorCode code) {
    final l10n = context.l10n;
    return switch (code) {
      MediaValidationErrorCode.fileTooLarge => l10n.mediaErrorTooLarge,
      MediaValidationErrorCode.disallowedExtension ||
      MediaValidationErrorCode.suspiciousFileName ||
      MediaValidationErrorCode.invalidSignature => l10n.mediaErrorInvalidFormat,
      MediaValidationErrorCode.unreadable ||
      MediaValidationErrorCode.emptyFile => l10n.mediaErrorUnreadable,
    };
  }

  String _localizedMediaFailure(MediaInputErrorCode code) {
    final l10n = context.l10n;
    return switch (code) {
      MediaInputErrorCode.fileTooLarge => l10n.mediaErrorTooLarge,
      MediaInputErrorCode.disallowedExtension ||
      MediaInputErrorCode.suspiciousFileName ||
      MediaInputErrorCode.invalidSignature => l10n.mediaErrorInvalidFormat,
      MediaInputErrorCode.unreadable ||
      MediaInputErrorCode.emptyFile => l10n.mediaErrorUnreadable,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return BlocProvider<CreateCourseCubit>.value(
      value: _cubit,
      child: BlocConsumer<CreateCourseCubit, CreateCourseState>(
        listener: (context, state) {
          if (state.createdResult != null) {
            Navigator.of(context).pop(state.createdResult);
            return;
          }

          if (state.mediaErrorCode != null) {
            final msg = _localizedMediaFailure(state.mediaErrorCode!);
            setState(() {
              _step = 0;
              _coverMode = _CoverInputMode.upload;
              _coverFileError = msg;
            });
            SnackBarUtils.showError(context, msg);
            return;
          }

          if (state.fieldErrors.isNotEmpty) {
            if (CreateCourseCubit.hasStep1FieldError(state.fieldErrors) &&
                _step != 0) {
              _goToStep(0);
            }
            final coverErr =
                state.firstFieldError('coverImage') ??
                state.firstFieldError('coverImageUrl');
            if (coverErr != null && _coverMode == _CoverInputMode.upload) {
              setState(() => _coverFileError = coverErr);
            }
            return;
          }

          if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
            SnackBarUtils.showError(context, state.errorMessage!);
          }
        },
        builder: (context, state) {
          final stepTitle = _step == 0
              ? l10n.createCourseStep1Title
              : l10n.createCourseStep2Title;

          return SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      l10n.courseStepIndicator(_step + 1, 2),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        stepTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs + 2),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (_step + 1) / 2.0,
                    minHeight: 4,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (_step == 0)
                  _buildStep1(context, state)
                else
                  _buildStep2(context, state),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStep1(BuildContext context, CreateCourseState state) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Form(
      key: _step1FormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            key: const Key('create_course_name_field'),
            controller: _courseNameController,
            label: l10n.courseNameLabel,
            hintText: l10n.courseNameHint,
            textInputAction: TextInputAction.next,
            errorText: state.firstFieldError('courseName'),
            validator: (val) {
              final trimmed = (val ?? '').trim();
              if (trimmed.isEmpty) return l10n.validationCourseNameRequired;
              if (trimmed.length > CourseUiHelper.maxCourseNameLength) {
                return l10n.validationCourseNameMax;
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: const Key('create_course_code_field'),
            controller: _courseCodeController,
            label: l10n.courseCodeLabel,
            hintText: l10n.courseCodeHint,
            textInputAction: TextInputAction.next,
            errorText: state.firstFieldError('courseCode'),
            validator: (val) {
              final trimmed = (val ?? '').trim();
              if (trimmed.length > CourseUiHelper.maxCourseCodeLength) {
                return l10n.validationCourseCodeMax;
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: const Key('create_course_description_field'),
            controller: _descriptionController,
            label: l10n.courseDescriptionLabel,
            hintText: l10n.courseDescriptionHint,
            minLines: 3,
            maxLines: 5,
            errorText: state.firstFieldError('description'),
            validator: (val) {
              final trimmed = (val ?? '').trim();
              if (trimmed.length > CourseUiHelper.maxDescriptionLength) {
                return l10n.validationDescriptionMax;
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.courseCoverLabel,
            style: TextStyle(
              fontSize: 13.0,
              fontWeight: FontWeight.w500,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.courseCoverHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppSegmentedTabs<_CoverInputMode>(
            activeValue: _coverMode,
            onChanged: _onCoverModeChanged,
            items: [
              AppSegmentedTabItem(
                buttonKey: const Key('create_course_cover_mode_upload'),
                value: _CoverInputMode.upload,
                label: l10n.coverModeUpload,
                icon: AppIcons.upload,
              ),
              AppSegmentedTabItem(
                buttonKey: const Key('create_course_cover_mode_url'),
                value: _CoverInputMode.url,
                label: l10n.coverModeUrl,
                icon: AppIcons.link,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (_coverMode == _CoverInputMode.upload)
            _buildCoverUploadCard(context)
          else
            AppTextField(
              key: const Key('create_course_cover_url_field'),
              controller: _coverUrlController,
              label: l10n.coverUrlLabel,
              hintText: l10n.coverUrlHint,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              errorText: state.firstFieldError('coverImageUrl'),
              validator: (val) {
                if (!CourseUiHelper.isValidHttpUrl(val ?? '')) {
                  return l10n.validationCoverUrlInvalid;
                }
                return null;
              },
            ),
          const SizedBox(height: AppSpacing.lg),
          AppActionButton(
            key: const Key('create_course_continue_button'),
            label: l10n.continueAction,
            icon: AppIcons.arrowForward,
            onPressed: _continueToStep2,
          ),
        ],
      ),
    );
  }

  Widget _buildCoverUploadCard(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final hasFile = _pickedCover != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppContentCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          borderColor: _coverFileError != null ? theme.colorScheme.error : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasFile && _pickedCover!.bytes != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  child: AspectRatio(
                    aspectRatio: 2.4,
                    child: Image.memory(
                      _pickedCover!.bytes!,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '\u2066${_pickedCover!.fileName}\u2069',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              Row(
                children: [
                  Expanded(
                    child: AppActionButton(
                      key: const Key('create_course_pick_cover_button'),
                      label: hasFile
                          ? l10n.changeCoverImageAction
                          : l10n.chooseCoverImageAction,
                      icon: AppIcons.photoLibrary,
                      variant: AppButtonVariant.secondary,
                      height: 44,
                      onPressed: _handlePickCover,
                    ),
                  ),
                  if (hasFile) ...[
                    const SizedBox(width: AppSpacing.sm),
                    AppActionButton(
                      key: const Key('create_course_remove_cover_button'),
                      label: l10n.removeCoverImageAction,
                      icon: AppIcons.trash,
                      variant: AppButtonVariant.tonalDanger,
                      isFullWidth: false,
                      height: 44,
                      onPressed: () {
                        setState(() {
                          _pickedCover = null;
                          _coverFileError = null;
                        });
                      },
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        if (_coverFileError != null) ...[
          const SizedBox(height: 6),
          Text(
            _coverFileError!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStep2(BuildContext context, CreateCourseState state) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Form(
      key: _step2FormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppNumberField(
            key: const Key('create_course_max_students_field'),
            controller: _maxStudentsController,
            label: l10n.maxStudentsLabel,
            hint: l10n.maxStudentsHint,
            allowDecimal: false,
            allowNegative: false,
            isRequired: false,
            min: 1,
            max: 2147483647,
            padding: EdgeInsets.zero,
            minErrorMessage: l10n.validationMaxStudentsPositive,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: const Key('create_course_domain_field'),
            controller: _domainController,
            label: l10n.specifiedDomainLabel,
            hintText: l10n.specifiedDomainHint,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.next,
            errorText: state.firstFieldError('specifiedDomain'),
            validator: (val) {
              if (!CourseUiHelper.isValidDomain(val ?? '')) {
                return l10n.validationDomainInvalid;
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: const Key('create_course_policy_field'),
            controller: _coursePolicyController,
            label: l10n.coursePolicyLabel,
            hintText: l10n.coursePolicyHint,
            minLines: 2,
            maxLines: 4,
            errorText: state.firstFieldError('coursePolicy'),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: const Key('create_course_grading_policy_field'),
            controller: _gradingPolicyController,
            label: l10n.gradingPolicyLabel,
            hintText: l10n.gradingPolicyHint,
            minLines: 2,
            maxLines: 4,
            errorText: state.firstFieldError('gradingPolicy'),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.courseVisibilityLabel,
            style: TextStyle(
              fontSize: 13.0,
              fontWeight: FontWeight.w500,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppSegmentedTabs<CourseVisibility>(
            activeValue: _visibility,
            onChanged: (v) => setState(() => _visibility = v),
            items: [
              AppSegmentedTabItem(
                buttonKey: const Key('create_course_visibility_private'),
                value: CourseVisibility.private,
                label: l10n.visibilityPrivate,
                icon: AppIcons.visibilityPrivate,
              ),
              AppSegmentedTabItem(
                buttonKey: const Key('create_course_visibility_public'),
                value: CourseVisibility.public,
                label: l10n.visibilityPublic,
                icon: AppIcons.visibilityPublic,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppContentCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  key: const Key('create_course_auto_student_id_switch'),
                  value: _autoStudentId,
                  onChanged: state.isSubmitting
                      ? null
                      : (v) => setState(() => _autoStudentId = v),
                  title: Text(
                    l10n.autoStudentIdLabel,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    l10n.autoStudentIdSubtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile.adaptive(
                  key: const Key('create_course_allow_waitlist_switch'),
                  value: _allowWaitlist,
                  onChanged: state.isSubmitting
                      ? null
                      : (v) => setState(() => _allowWaitlist = v),
                  title: Text(
                    l10n.allowWaitlistLabel,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    l10n.allowWaitlistSubtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              AppActionButton(
                key: const Key('create_course_back_step_button'),
                label: l10n.backStepAction,
                variant: AppButtonVariant.outline,
                isFullWidth: false,
                onPressed: state.isSubmitting ? null : () => _goToStep(0),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppActionButton(
                  key: const Key('create_course_submit_button'),
                  label: l10n.createCourseAction,
                  loadingLabel: l10n.creatingCourse,
                  isLoading: state.isSubmitting,
                  onPressed: state.isSubmitting ? null : _submit,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
