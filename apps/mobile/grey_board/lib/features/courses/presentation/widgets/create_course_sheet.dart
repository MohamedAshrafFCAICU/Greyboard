import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/media_limits.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_error_l10n.dart';
import '../../../../core/utils/media_file_validator.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/app_step_progress_bar.dart';
import '../../domain/entities/course_enums.dart';
import '../../domain/entities/cover_image_upload_input.dart';
import '../../domain/entities/create_course_input.dart';
import '../../domain/entities/create_course_result.dart';
import '../bloc/create_course_cubit.dart';
import '../bloc/create_course_state.dart';
import '../utils/course_ui_helper.dart';
import 'course_form_step1_fields.dart';
import 'course_form_step2_fields.dart';

typedef CoverImagePickerCallback = Future<CoverImageUploadInput?> Function();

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
  CourseCoverInputMode _coverMode = CourseCoverInputMode.upload;
  CoverImageUploadInput? _pickedCover;
  String? _coverFileError;

  CourseVisibility _visibility = CourseVisibility.private;
  bool _autoStudentId = false;
  bool _allowWaitlist = false;
  bool _allowDownloads = false;
  bool _restrictToSingleDevice = false;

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
          _coverFileError = context.l10n.mediaValidationErrorMessage(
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

  void _onCoverModeChanged(CourseCoverInputMode mode) {
    if (_coverMode == mode) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _coverMode = mode;
      _coverFileError = null;
      if (mode == CourseCoverInputMode.url) {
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
      allowDownloads: _allowDownloads,
      restrictToSingleDevice: _restrictToSingleDevice,
      visibility: _visibility,
      coverImage: _coverMode == CourseCoverInputMode.upload
          ? _pickedCover
          : null,
      coverImageUrl: _coverMode == CourseCoverInputMode.url
          ? _nullableTrimmed(_coverUrlController.text)
          : null,
    );

    _cubit.submit(input);
  }

  String? _nullableTrimmed(String raw) {
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocProvider<CreateCourseCubit>.value(
      value: _cubit,
      child: BlocConsumer<CreateCourseCubit, CreateCourseState>(
        listener: (context, state) {
          if (state.createdResult != null) {
            Navigator.of(context).pop(state.createdResult);
            return;
          }

          if (state.mediaErrorCode != null) {
            final msg = context.l10n.mediaInputErrorMessage(
              state.mediaErrorCode!,
            );
            setState(() {
              _step = 0;
              _coverMode = CourseCoverInputMode.upload;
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
            if (coverErr != null && _coverMode == CourseCoverInputMode.upload) {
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
                AppStepProgressBar(
                  currentStep: _step + 1,
                  totalSteps: 2,
                  stepText: l10n.courseStepIndicator(_step + 1, 2),
                  stepTitle: stepTitle,
                ),
                const SizedBox(height: AppSpacing.lg),
                if (_step == 0)
                  CourseFormStep1Fields(
                    formKey: _step1FormKey,
                    keyPrefix: 'create_course',
                    courseNameController: _courseNameController,
                    courseCodeController: _courseCodeController,
                    descriptionController: _descriptionController,
                    coverUrlController: _coverUrlController,
                    coverMode: _coverMode,
                    pickedCover: _pickedCover,
                    coverFileError: _coverFileError,
                    firstFieldError: state.firstFieldError,
                    onCoverModeChanged: _onCoverModeChanged,
                    onPickCover: _handlePickCover,
                    onRemoveCover: () => setState(() {
                      _pickedCover = null;
                      _coverFileError = null;
                    }),
                    onContinue: _continueToStep2,
                  )
                else
                  CourseFormStep2Fields(
                    formKey: _step2FormKey,
                    keyPrefix: 'create_course',
                    maxStudentsController: _maxStudentsController,
                    domainController: _domainController,
                    coursePolicyController: _coursePolicyController,
                    gradingPolicyController: _gradingPolicyController,
                    visibility: _visibility,
                    autoStudentId: _autoStudentId,
                    allowWaitlist: _allowWaitlist,
                    allowDownloads: _allowDownloads,
                    restrictToSingleDevice: _restrictToSingleDevice,
                    isSubmitting: state.isSubmitting,
                    submitLabel: l10n.createCourseAction,
                    loadingLabel: l10n.creatingCourse,
                    firstFieldError: state.firstFieldError,
                    onVisibilityChanged: (v) => setState(() => _visibility = v),
                    onAutoStudentIdChanged: (v) =>
                        setState(() => _autoStudentId = v),
                    onAllowWaitlistChanged: (v) =>
                        setState(() => _allowWaitlist = v),
                    onAllowDownloadsChanged: (v) =>
                        setState(() => _allowDownloads = v),
                    onRestrictToSingleDeviceChanged: (v) =>
                        setState(() => _restrictToSingleDevice = v),
                    onBack: () => _goToStep(0),
                    onSubmit: _submit,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
