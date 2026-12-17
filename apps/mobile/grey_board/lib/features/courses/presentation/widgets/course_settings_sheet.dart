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
import '../../../../core/utils/media_url_resolver.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/app_step_progress_bar.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_enums.dart';
import '../../domain/entities/cover_image_upload_input.dart';
import '../../domain/entities/update_course_input.dart';
import '../bloc/course_settings_cubit.dart';
import '../bloc/course_settings_state.dart';
import '../utils/course_ui_helper.dart';
import 'course_form_step1_fields.dart';
import 'course_form_step2_fields.dart';
import 'create_course_sheet.dart';

class CourseSettingsSheetOutcome {
  final CourseDetail? updatedCourse;
  final bool accessRevoked;

  const CourseSettingsSheetOutcome({
    this.updatedCourse,
    this.accessRevoked = false,
  });
}

/// Two-step modal bottom sheet for editing course settings (`PUT /api/course/{id}`).
class CourseSettingsSheet extends StatefulWidget {
  final CourseDetail course;
  final CoverImagePickerCallback? pickCoverImage;
  final CourseSettingsCubit? cubit;
  final MediaUrlResolver? mediaUrlResolver;

  const CourseSettingsSheet({
    super.key,
    required this.course,
    this.pickCoverImage,
    this.cubit,
    this.mediaUrlResolver,
  });

  static Future<CourseSettingsSheetOutcome?> show(
    BuildContext context, {
    required CourseDetail course,
    CoverImagePickerCallback? pickCoverImage,
    CourseSettingsCubit? cubit,
    MediaUrlResolver? mediaUrlResolver,
  }) {
    return AppEditorSheet.show<CourseSettingsSheetOutcome>(
      context: context,
      title: context.l10n.courseSettingsTitle,
      child: CourseSettingsSheet(
        course: course,
        pickCoverImage: pickCoverImage,
        cubit: cubit,
        mediaUrlResolver: mediaUrlResolver,
      ),
    );
  }

  @override
  State<CourseSettingsSheet> createState() => _CourseSettingsSheetState();
}

class _CourseSettingsSheetState extends State<CourseSettingsSheet> {
  late final CourseSettingsCubit _cubit;
  late final bool _ownsCubit;

  final _step1FormKey = GlobalKey<FormState>();
  final _step2FormKey = GlobalKey<FormState>();

  late final TextEditingController _courseNameController;
  late final TextEditingController _courseCodeController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _coverUrlController;
  late final TextEditingController _maxStudentsController;
  late final TextEditingController _domainController;
  late final TextEditingController _coursePolicyController;
  late final TextEditingController _gradingPolicyController;

  int _step = 0;
  late CourseCoverInputMode _coverMode;
  CoverImageUploadInput? _pickedCover;
  bool _removeExistingCover = false;
  String? _coverFileError;

  late CourseVisibility _visibility;
  late bool _autoStudentId;
  late bool _allowWaitlist;
  late bool _allowDownloads;
  late bool _restrictToSingleDevice;
  bool _isDirty = false;

  @override
  void initState() {
    super.initState();
    if (widget.cubit != null) {
      _cubit = widget.cubit!;
      _ownsCubit = false;
    } else {
      _cubit = sl<CourseSettingsCubit>();
      _ownsCubit = true;
    }

    final c = widget.course;
    final rawCover = c.coverImageUrl?.trim() ?? '';
    final isExternalUrl =
        rawCover.startsWith('http://') || rawCover.startsWith('https://');

    _courseNameController = TextEditingController(text: c.courseName);
    _courseCodeController = TextEditingController(text: c.courseCode ?? '');
    _descriptionController = TextEditingController(text: c.description ?? '');
    _coverUrlController = TextEditingController(
      text: isExternalUrl ? rawCover : '',
    );
    _maxStudentsController = TextEditingController(
      text: c.maxStudents != null ? '${c.maxStudents}' : '',
    );
    _domainController = TextEditingController(text: c.specifiedDomain ?? '');
    _coursePolicyController = TextEditingController(text: c.coursePolicy ?? '');
    _gradingPolicyController = TextEditingController(
      text: c.gradingPolicy ?? '',
    );

    _coverMode = isExternalUrl
        ? CourseCoverInputMode.url
        : CourseCoverInputMode.upload;
    _visibility = c.visibility;
    _autoStudentId = c.idGenType == StudentIdGenerationType.auto;
    _allowWaitlist = c.allowWaitlist;
    _allowDownloads = c.allowDeviceDownload;
    _restrictToSingleDevice = c.restrictToSingleDevice;

    for (final controller in _trackedControllers) {
      controller.addListener(_syncDirtyState);
    }
  }

  List<TextEditingController> get _trackedControllers => [
    _courseNameController,
    _courseCodeController,
    _descriptionController,
    _coverUrlController,
    _maxStudentsController,
    _domainController,
    _coursePolicyController,
    _gradingPolicyController,
  ];

  void _syncDirtyState() {
    final next = _hasChanges;
    if (next != _isDirty && mounted) {
      setState(() => _isDirty = next);
    }
  }

  @override
  void dispose() {
    for (final controller in _trackedControllers) {
      controller.removeListener(_syncDirtyState);
      controller.dispose();
    }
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
      _removeExistingCover = false;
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
    if (!_hasChanges) {
      Navigator.of(context).pop();
      return;
    }
    final isValid = _step2FormKey.currentState?.validate() ?? false;
    if (!isValid) return;
    FocusManager.instance.primaryFocus?.unfocus();

    final parsedMax = CourseUiHelper.parseOptionalMaxStudents(
      _maxStudentsController.text,
    );
    final urlText = _nullableTrimmed(_coverUrlController.text);

    final input = UpdateCourseInput(
      courseId: widget.course.courseId,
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
      coverImageUrl: _coverMode == CourseCoverInputMode.url ? urlText : null,
      existingCoverImageUrl: _removeExistingCover
          ? null
          : widget.course.coverImageUrl,
      removeCoverImage:
          _removeExistingCover &&
          _pickedCover == null &&
          (_coverMode == CourseCoverInputMode.upload || urlText == null),
    );

    _cubit.submit(input);
  }

  bool get _hasCoverChanges {
    if (_pickedCover != null) return true;
    final initialCover = _nullableTrimmed(widget.course.coverImageUrl ?? '');
    final initialIsExternalUrl =
        initialCover != null &&
        (initialCover.startsWith('http://') ||
            initialCover.startsWith('https://'));
    final urlText = _nullableTrimmed(_coverUrlController.text);

    if (_coverMode == CourseCoverInputMode.url && urlText != null) {
      return urlText != (initialIsExternalUrl ? initialCover : null);
    }

    return _removeExistingCover && initialCover != null;
  }

  bool get _hasChanges {
    final c = widget.course;
    if (_hasCoverChanges) return true;
    if (_courseNameController.text.trim() != c.courseName.trim()) {
      return true;
    }
    if (_nullableTrimmed(_courseCodeController.text) !=
        _nullableTrimmed(c.courseCode ?? '')) {
      return true;
    }
    if (_nullableTrimmed(_descriptionController.text) !=
        _nullableTrimmed(c.description ?? '')) {
      return true;
    }
    if (CourseUiHelper.parseOptionalMaxStudents(_maxStudentsController.text) !=
        c.maxStudents) {
      return true;
    }
    if (_nullableTrimmed(_domainController.text) !=
        _nullableTrimmed(c.specifiedDomain ?? '')) {
      return true;
    }
    if (_nullableTrimmed(_coursePolicyController.text) !=
        _nullableTrimmed(c.coursePolicy ?? '')) {
      return true;
    }
    if (_nullableTrimmed(_gradingPolicyController.text) !=
        _nullableTrimmed(c.gradingPolicy ?? '')) {
      return true;
    }
    if (_visibility != c.visibility) return true;
    if (_autoStudentId != (c.idGenType == StudentIdGenerationType.auto)) {
      return true;
    }
    if (_allowWaitlist != c.allowWaitlist) return true;
    if (_allowDownloads != c.allowDeviceDownload) return true;
    if (_restrictToSingleDevice != c.restrictToSingleDevice) return true;
    return false;
  }

  String? _nullableTrimmed(String raw) {
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocProvider<CourseSettingsCubit>.value(
      value: _cubit,
      child: BlocConsumer<CourseSettingsCubit, CourseSettingsState>(
        listener: (context, state) {
          if (state.accessRevoked) {
            Navigator.of(context)
                .pop(const CourseSettingsSheetOutcome(accessRevoked: true));
            return;
          }

          if (state.updatedCourse != null) {
            Navigator.of(context).pop(
              CourseSettingsSheetOutcome(updatedCourse: state.updatedCourse),
            );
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
            if (CourseSettingsCubit.hasStep1FieldError(state.fieldErrors) &&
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
                  currentStep: _step,
                  totalSteps: 2,
                  stepText: l10n.courseStepIndicator(_step + 1, 2),
                  stepTitle: stepTitle,
                ),
                const SizedBox(height: AppSpacing.lg),
                if (_step == 0)
                  CourseFormStep1Fields(
                    formKey: _step1FormKey,
                    keyPrefix: 'course_settings',
                    courseNameController: _courseNameController,
                    courseCodeController: _courseCodeController,
                    descriptionController: _descriptionController,
                    coverUrlController: _coverUrlController,
                    coverMode: _coverMode,
                    pickedCover: _pickedCover,
                    existingCoverImageUrl: widget.course.coverImageUrl,
                    removeExistingCover: _removeExistingCover,
                    mediaUrlResolver: widget.mediaUrlResolver,
                    coverFileError: _coverFileError,
                    firstFieldError: state.firstFieldError,
                    onCoverModeChanged: _onCoverModeChanged,
                    onPickCover: _handlePickCover,
                    onRemoveCover: () => setState(() {
                      _pickedCover = null;
                      _removeExistingCover = true;
                      _coverUrlController.clear();
                      _coverFileError = null;
                    }),
                    onContinue: _continueToStep2,
                  )
                else
                  CourseFormStep2Fields(
                    formKey: _step2FormKey,
                    keyPrefix: 'course_settings',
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
                    isSubmitEnabled: _hasChanges,
                    submitLabel: l10n.saveChangesAction,
                    loadingLabel: l10n.savingChangesAction,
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
