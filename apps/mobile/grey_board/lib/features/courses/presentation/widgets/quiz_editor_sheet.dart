import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/media_limits.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/arabic_number_utils.dart';
import '../../../../core/utils/calendar_grid_helper.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/course_attachment_picker.dart';
import '../../domain/entities/attachment_upload_input.dart';
import '../../domain/entities/course_quiz.dart';
import '../../domain/entities/course_quiz_inputs.dart';
import '../bloc/course_quizzes_bloc.dart';
import '../bloc/course_quizzes_event.dart';
import '../bloc/course_quizzes_state.dart';
import '../utils/quiz_ui_helper.dart';
import 'quiz_editor_draft.dart';
import 'quiz_editor_metadata_section.dart';
import 'quiz_editor_parts.dart';
import 'quiz_question_builder_section.dart';

/// Modal editor sheet for creating or editing a course quiz & its questions.
class QuizEditorSheet extends StatefulWidget {
  final String courseId;
  final CourseQuizzesBloc bloc;
  final QuizDetail? initialQuiz;
  final QuizQuestionImagePickCallback? pickQuestionImage;

  const QuizEditorSheet({
    super.key,
    required this.courseId,
    required this.bloc,
    this.initialQuiz,
    this.pickQuestionImage,
  });

  static Future<void> showAndCreate(
    BuildContext context, {
    required String courseId,
    required CourseQuizzesBloc bloc,
    QuizQuestionImagePickCallback? pickQuestionImage,
  }) async {
    final l10n = context.l10n;
    final saved = await AppEditorSheet.show<bool>(
      context: context,
      title: l10n.classworkCreateQuizTitle,
      child: QuizEditorSheet(
        courseId: courseId,
        bloc: bloc,
        pickQuestionImage: pickQuestionImage,
      ),
    );
    if (saved == true && context.mounted) {
      SnackBarUtils.showSuccess(context, l10n.classworkQuizCreatedToast);
      bloc.add(const CourseQuizzesFeedbackCleared());
    }
  }

  static Future<void> showAndEdit(
    BuildContext context, {
    required String courseId,
    required CourseQuizzesBloc bloc,
    required QuizDetail initialQuiz,
    QuizQuestionImagePickCallback? pickQuestionImage,
  }) async {
    final l10n = context.l10n;
    final saved = await AppEditorSheet.show<bool>(
      context: context,
      title: l10n.classworkEditQuizTitle,
      child: QuizEditorSheet(
        courseId: courseId,
        bloc: bloc,
        initialQuiz: initialQuiz,
        pickQuestionImage: pickQuestionImage,
      ),
    );
    if (saved == true && context.mounted) {
      SnackBarUtils.showSuccess(context, l10n.classworkQuizUpdatedToast);
      bloc.add(const CourseQuizzesFeedbackCleared());
    }
  }

  @override
  State<QuizEditorSheet> createState() => _QuizEditorSheetState();
}

class _QuizEditorSheetState extends State<QuizEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _durationController;

  late DateTime _startLocal;
  late bool _randomizeQuestions;
  late bool _showCorrectAnswers;
  late bool _enableAutoGradingForWritten;
  late bool _enableCheatDetection;
  late List<QuizQuestionDraft> _questions;
  QuizDetail? _baselineQuiz;
  StreamSubscription<CourseQuizzesState>? _backgroundRefreshSub;
  DateTime? _lastAppliedRefreshTimestamp;
  final Set<String> _stagedPaths = <String>{};
  String? _startDateError;
  String? _questionsError;

  bool get _isEditMode => _baselineQuiz != null;

  DateTime get _proposedEndUtc {
    final duration =
        ArabicNumberUtils.tryParseInt(_durationController.text) ??
        _baselineQuiz?.summary.durationMinutes ??
        0;
    return _startLocal.toUtc().add(Duration(minutes: duration));
  }

  bool get _isProposedEndedEdit =>
      _isEditMode && !DateTime.now().toUtc().isBefore(_proposedEndUtc);

  bool get _canToggleCheatDetection =>
      !_isProposedEndedEdit || _baselineQuiz!.summary.enableCheatDetection;

  double get _totalPoints =>
      _questions.fold<double>(0.0, (sum, q) => sum + q.parsedPoints);

  @override
  void initState() {
    super.initState();
    final initial = _baselineQuiz = widget.initialQuiz;
    final summary = initial?.summary;
    final nowLocal = DateTime.now();
    _titleController = TextEditingController(text: summary?.title ?? '');
    _descriptionController = TextEditingController(
      text: summary?.description ?? '',
    );
    _durationController = TextEditingController(
      text: summary != null ? summary.durationMinutes.toString() : '30',
    );
    _startLocal = summary != null
        ? summary.startDateTime.toLocal()
        : DateTime(
            nowLocal.year,
            nowLocal.month,
            nowLocal.day,
            nowLocal.hour + 1,
          );
    _randomizeQuestions = initial?.randomizeQuestions ?? false;
    _showCorrectAnswers = initial?.showCorrectAnswers ?? false;
    _enableAutoGradingForWritten =
        summary?.enableAutoGradingForWrittenQuestions ?? false;
    _enableCheatDetection = summary?.enableCheatDetection ?? false;
    _questions = initial != null && initial.questions.isNotEmpty
        ? initial.questions.map(QuizQuestionDraft.fromQuestion).toList()
        : <QuizQuestionDraft>[QuizQuestionDraft.emptyMcq()];

    if (_isEditMode) {
      _titleController.addListener(_onDraftTextChanged);
      _descriptionController.addListener(_onDraftTextChanged);
      _durationController.addListener(_onDraftTextChanged);
      for (final q in _questions) {
        _attachQuestionListeners(q);
      }
      _backgroundRefreshSub = widget.bloc.stream.listen(
        _maybeApplyBackgroundRefresh,
      );
    }
  }

  void _maybeApplyBackgroundRefresh(CourseQuizzesState state) {
    final refreshed = state.refreshedQuizDetail;
    final ts = state.refreshedTriggerTimestamp;
    final baseline = _baselineQuiz;
    if (!mounted ||
        refreshed == null ||
        ts == null ||
        baseline == null ||
        ts == _lastAppliedRefreshTimestamp ||
        refreshed.id != baseline.id ||
        state.isSubmitting ||
        _hasChanges ||
        refreshed == baseline) {
      return;
    }
    _lastAppliedRefreshTimestamp = ts;
    final nextQuestions = refreshed.questions.isNotEmpty
        ? refreshed.questions.map(QuizQuestionDraft.fromQuestion).toList()
        : <QuizQuestionDraft>[QuizQuestionDraft.emptyMcq()];
    final oldQuestions = _questions;
    setState(() {
      _baselineQuiz = refreshed;
      _titleController.text = refreshed.summary.title;
      _descriptionController.text = refreshed.summary.description ?? '';
      _durationController.text = refreshed.summary.durationMinutes.toString();
      _startLocal = refreshed.summary.startDateTime.toLocal();
      _randomizeQuestions = refreshed.randomizeQuestions;
      _showCorrectAnswers = refreshed.showCorrectAnswers;
      _enableAutoGradingForWritten =
          refreshed.summary.enableAutoGradingForWrittenQuestions;
      _enableCheatDetection = refreshed.summary.enableCheatDetection;
      _questions = nextQuestions;
      for (final q in _questions) {
        _attachQuestionListeners(q);
      }
    });
    for (final q in oldQuestions) {
      q.dispose();
    }
  }

  void _onDraftTextChanged() {
    if (!mounted) return;
    setState(() {
      if (_isProposedEndedEdit &&
          !_baselineQuiz!.summary.enableCheatDetection) {
        _enableCheatDetection = false;
      }
    });
  }

  void _attachOptionListener(QuizOptionDraft opt) {
    if (_isEditMode) {
      opt.controller.addListener(_onDraftTextChanged);
    }
  }

  void _attachQuestionListeners(QuizQuestionDraft q) {
    if (!_isEditMode) return;
    q.textController.addListener(_onDraftTextChanged);
    q.pointsController.addListener(_onDraftTextChanged);
    q.expectedAnswerController.addListener(_onDraftTextChanged);
    for (final opt in q.options) {
      _attachOptionListener(opt);
    }
  }

  bool get _hasChanges {
    final initial = _baselineQuiz;
    if (initial == null) return true;
    return hasQuizEditorChanges(
      initial: initial,
      title: _titleController.text,
      description: _descriptionController.text,
      startLocal: _startLocal,
      durationMinutes: ArabicNumberUtils.tryParseInt(_durationController.text),
      randomizeQuestions: _randomizeQuestions,
      showCorrectAnswers: _showCorrectAnswers,
      enableAutoGradingForWritten: _enableAutoGradingForWritten,
      enableCheatDetection: _enableCheatDetection,
      questions: _questions,
    );
  }

  Future<void> _handleCheatDetectionChanged(bool nextValue) async {
    if (!nextValue) {
      setState(() => _enableCheatDetection = false);
      return;
    }
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.classworkQuizCheatConfirmTitle,
      message: l10n.classworkQuizCheatConfirmMessage,
      confirmLabel: l10n.classworkQuizCheatConfirmAction,
      cancelLabel: l10n.cancel,
      icon: AppIcons.videocam,
    );
    if (!mounted || !confirmed) return;
    setState(() => _enableCheatDetection = true);
  }

  @override
  void dispose() {
    unawaited(_backgroundRefreshSub?.cancel());
    unawaited(CourseAttachmentPicker.cleanupStagedFiles(_stagedPaths));
    _titleController.dispose();
    _descriptionController.dispose();
    _durationController.dispose();
    for (final q in _questions) {
      q.dispose();
    }
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final now = DateTime.now();
    final firstDate = DateTime(now.year, now.month, now.day);
    final lastDate = DateTime(CalendarGridHelper.maxCalendarYear, 12, 31);
    final picked = await showDatePicker(
      context: context,
      initialDate: CalendarGridHelper.clampDate(
        _startLocal,
        firstDate,
        lastDate,
      ),
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _startDateError = null;
      _startLocal = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _startLocal.hour,
        _startLocal.minute,
      );
      if (_isProposedEndedEdit &&
          !(_baselineQuiz?.summary.enableCheatDetection ?? false)) {
        _enableCheatDetection = false;
      }
    });
  }

  Future<void> _pickStartTime() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _startLocal.hour,
        minute: _startLocal.minute,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _startDateError = null;
      _startLocal = DateTime(
        _startLocal.year,
        _startLocal.month,
        _startLocal.day,
        picked.hour,
        picked.minute,
      );
      if (_isProposedEndedEdit &&
          !(_baselineQuiz?.summary.enableCheatDetection ?? false)) {
        _enableCheatDetection = false;
      }
    });
  }

  Future<void> _pickQuestionImage(int questionIndex) async {
    PickedAttachmentData? picked;
    if (widget.pickQuestionImage != null) {
      picked = await widget.pickQuestionImage!(context);
    } else {
      final results = await CourseAttachmentPicker.show(
        context,
        allowMultiple: false,
        allowedExtensions: MediaLimits.allowedImageExtensions,
        maxSingleFileBytes: MediaLimits.maxQuizQuestionImageBytes,
      );
      picked = results.isNotEmpty ? results.first : null;
    }
    if (!mounted || picked == null) return;
    if (picked.filePath.isNotEmpty) _stagedPaths.add(picked.filePath);
    setState(() {
      _questions[questionIndex].pickedImageFile = AttachmentUploadInput(
        filePath: picked!.filePath,
        fileName: picked.fileName,
        sizeBytes: picked.sizeBytes,
        mimeType: picked.mimeType,
        bytes: picked.bytes,
      );
    });
  }

  void _removeQuestionImage(int index) {
    final draft = _questions[index];
    final staged = draft.pickedImageFile?.filePath ?? '';
    setState(() {
      draft.pickedImageFile = null;
      draft.existingAttachmentPath = null;
    });
    if (staged.isNotEmpty) {
      _stagedPaths.remove(staged);
      unawaited(CourseAttachmentPicker.cleanupStagedFiles([staged]));
    }
  }

  void _submit() {
    FocusManager.instance.primaryFocus?.unfocus();
    final l10n = context.l10n;
    final formValid = _formKey.currentState?.validate() ?? false;
    final startValid =
        _isEditMode || !_startLocal.toUtc().isBefore(DateTime.now().toUtc());
    String? questionsError;
    if (_questions.isEmpty) {
      questionsError = l10n.classworkQuizAtLeastOneQuestionError;
    } else {
      for (final q in _questions) {
        if (q.questionType == QuizQuestionType.mcq) {
          if (q.options.length < 2) {
            questionsError = l10n.classworkQuizMcqMinOptionsError;
            break;
          }
          if (q.correctOptionIndex < 0 ||
              q.correctOptionIndex >= q.options.length) {
            questionsError = l10n.classworkQuizMcqCorrectOptionError;
            break;
          }
        }
      }
    }
    setState(() {
      _startDateError = startValid ? null : l10n.classworkQuizStartPastError;
      _questionsError = questionsError;
    });
    if (!formValid || !startValid || questionsError != null) return;

    final duration = ArabicNumberUtils.tryParseInt(_durationController.text)!;
    final questionInputs = [
      for (var i = 0; i < _questions.length; i++) _questions[i].toInput(i),
    ];
    final totalPoints = _totalPoints;
    final quizType = QuizUiHelper.deriveQuizType(
      _questions.map((q) => q.questionType),
    );
    final rawDesc = _descriptionController.text.trim();
    final normalizedDesc = rawDesc.isEmpty ? null : rawDesc;

    if (_isEditMode) {
      widget.bloc.add(
        CourseQuizUpdateRequested(
          UpdateQuizInput(
            courseId: widget.courseId,
            quizId: _baselineQuiz!.id,
            title: _titleController.text.trim(),
            description: normalizedDesc,
            startDateTimeUtc: _startLocal.toUtc(),
            durationMinutes: duration,
            totalPoints: totalPoints,
            quizType: quizType,
            randomizeQuestions: _randomizeQuestions,
            showCorrectAnswers: _showCorrectAnswers,
            enableAutoGradingForWrittenQuestions: _enableAutoGradingForWritten,
            enableCheatDetection: _enableCheatDetection,
            questions: List<QuizQuestionInput>.unmodifiable(questionInputs),
          ),
        ),
      );
      return;
    }

    widget.bloc.add(
      CourseQuizCreateRequested(
        CreateQuizInput(
          courseId: widget.courseId,
          title: _titleController.text.trim(),
          description: normalizedDesc,
          startDateTimeUtc: _startLocal.toUtc(),
          durationMinutes: duration,
          totalPoints: totalPoints,
          quizType: quizType,
          randomizeQuestions: _randomizeQuestions,
          showCorrectAnswers: _showCorrectAnswers,
          enableAutoGradingForWrittenQuestions: _enableAutoGradingForWritten,
          enableCheatDetection: _enableCheatDetection,
          questions: List<QuizQuestionInput>.unmodifiable(questionInputs),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return QuizEditorBlocShell(
      bloc: widget.bloc,
      builder: (context, state) => Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    QuizEditorMetadataSection(
                      titleController: _titleController,
                      descriptionController: _descriptionController,
                      durationController: _durationController,
                      startLocal: _startLocal,
                      startDateError: _startDateError,
                      randomizeQuestions: _randomizeQuestions,
                      showCorrectAnswers: _showCorrectAnswers,
                      enableAutoGradingForWritten: _enableAutoGradingForWritten,
                      enableCheatDetection: _enableCheatDetection,
                      canToggleCheatDetection: _canToggleCheatDetection,
                      showCheatDetectionEndedNote:
                          !_canToggleCheatDetection && !_enableCheatDetection,
                      state: state,
                      onPickStartDate: _pickStartDate,
                      onPickStartTime: _pickStartTime,
                      onRandomizeChanged: (v) =>
                          setState(() => _randomizeQuestions = v),
                      onShowAnswersChanged: (v) =>
                          setState(() => _showCorrectAnswers = v),
                      onAutoGradeWrittenChanged: (v) =>
                          setState(() => _enableAutoGradingForWritten = v),
                      onCheatDetectionChanged: _handleCheatDetectionChanged,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    QuizQuestionBuilderSection(
                      questions: _questions,
                      totalPoints: _totalPoints,
                      sectionError:
                          _questionsError ??
                          state.firstEditorFieldError('questions'),
                      enabled: !state.isSubmitting,
                      onAddQuestion: () {
                        final added = QuizQuestionDraft.emptyMcq();
                        _attachQuestionListeners(added);
                        setState(() {
                          _questionsError = null;
                          _questions.add(added);
                        });
                      },
                      onRemoveQuestion: (idx) {
                        if (_questions.length <= 1) return;
                        final removed = _questions.removeAt(idx);
                        removed.dispose();
                        setState(() => _questionsError = null);
                      },
                      onMoveQuestion: (oldIdx, newIdx) => setState(() {
                        final item = _questions.removeAt(oldIdx);
                        _questions.insert(newIdx, item);
                      }),
                      onQuestionTypeChanged: (idx, nextType) => setState(() {
                        _questionsError = null;
                        final q = _questions[idx];
                        final prevLen = q.options.length;
                        q.setQuestionType(nextType);
                        for (var k = prevLen; k < q.options.length; k++) {
                          _attachOptionListener(q.options[k]);
                        }
                      }),
                      onPointsChanged: () => setState(() {}),
                      onPickQuestionImage: _pickQuestionImage,
                      onRemoveQuestionImage: _removeQuestionImage,
                      onSelectCorrectOption: (qIdx, optIdx) => setState(() {
                        _questionsError = null;
                        _questions[qIdx].correctOptionIndex = optIdx;
                      }),
                      onAddOption: (qIdx) {
                        final opt = QuizOptionDraft();
                        _attachOptionListener(opt);
                        setState(() => _questions[qIdx].options.add(opt));
                      },
                      onRemoveOption: (qIdx, optIdx) => setState(() {
                        final q = _questions[qIdx];
                        if (q.options.length <= 2) return;
                        final removed = q.options.removeAt(optIdx);
                        removed.dispose();
                        if (q.correctOptionIndex >= q.options.length) {
                          q.correctOptionIndex = q.options.length - 1;
                        } else if (q.correctOptionIndex > optIdx) {
                          q.correctOptionIndex -= 1;
                        }
                      }),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            QuizEditorActionBar(
              isEditMode: _isEditMode,
              isSubmitting: state.isSubmitting,
              canSubmit: !_isEditMode || _hasChanges,
              onCancel: () => Navigator.of(context).pop(false),
              onSubmit: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
