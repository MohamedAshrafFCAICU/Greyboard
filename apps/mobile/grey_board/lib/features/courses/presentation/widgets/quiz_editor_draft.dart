import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/arabic_number_utils.dart';
import '../../../../core/widgets/course_attachment_picker.dart';
import '../../domain/entities/attachment_upload_input.dart';
import '../../domain/entities/course_quiz.dart';
import '../../domain/entities/course_quiz_inputs.dart';
import '../utils/quiz_ui_helper.dart';

typedef QuizQuestionImagePickCallback = Future<PickedAttachmentData?> Function(
  BuildContext context,
);

/// Mutable option draft backing [QuizQuestionBuilderSection].
class QuizOptionDraft {
  final TextEditingController controller;

  QuizOptionDraft({String initialText = ''})
    : controller = TextEditingController(text: initialText);

  void dispose() => controller.dispose();
}

/// Mutable question draft backing [QuizEditorSheet] and [QuizQuestionBuilderSection].
class QuizQuestionDraft {
  QuizQuestionType questionType;
  final TextEditingController textController;
  final TextEditingController pointsController;
  final TextEditingController expectedAnswerController;
  String? existingAttachmentPath;
  AttachmentUploadInput? pickedImageFile;
  int correctOptionIndex;
  final List<QuizOptionDraft> options;

  QuizQuestionDraft({
    required this.questionType,
    String questionText = '',
    String pointsText = '1',
    String expectedAnswer = '',
    this.existingAttachmentPath,
    this.pickedImageFile,
    this.correctOptionIndex = 0,
    required this.options,
  }) : textController = TextEditingController(text: questionText),
       pointsController = TextEditingController(text: pointsText),
       expectedAnswerController = TextEditingController(text: expectedAnswer);

  factory QuizQuestionDraft.emptyMcq() => QuizQuestionDraft(
    questionType: QuizQuestionType.mcq,
    options: [QuizOptionDraft(), QuizOptionDraft()],
  );

  factory QuizQuestionDraft.fromQuestion(QuizQuestion q) {
    final resolvedOptions = q.options.isNotEmpty
        ? q.options
              .map((o) => QuizOptionDraft(initialText: o.optionText))
              .toList()
        : [QuizOptionDraft(), QuizOptionDraft()];
    var resolvedCorrect = q.correctOptionIndex ?? -1;
    if (resolvedCorrect < 0 || resolvedCorrect >= resolvedOptions.length) {
      resolvedCorrect = q.options.indexWhere((o) => o.isCorrect);
    }
    if (resolvedCorrect < 0) resolvedCorrect = 0;

    return QuizQuestionDraft(
      questionType: q.questionType,
      questionText: q.questionText,
      pointsText: QuizUiHelper.formatNumericValue(q.points),
      expectedAnswer: q.correctAnswer ?? '',
      existingAttachmentPath: q.attachmentPath,
      correctOptionIndex: resolvedCorrect,
      options: resolvedOptions,
    );
  }

  double get parsedPoints =>
      ArabicNumberUtils.tryParseDouble(pointsController.text) ?? 0.0;

  void setQuestionType(QuizQuestionType nextType) {
    questionType = nextType;
    if (nextType == QuizQuestionType.mcq) {
      while (options.length < 2) {
        options.add(QuizOptionDraft());
      }
      if (correctOptionIndex < 0 || correctOptionIndex >= options.length) {
        correctOptionIndex = 0;
      }
    }
  }

  QuizQuestionInput toInput(int orderIndex) {
    if (questionType == QuizQuestionType.mcq) {
      return QuizQuestionInput(
        orderIndex: orderIndex,
        questionType: QuizQuestionType.mcq,
        points: parsedPoints,
        questionText: textController.text.trim(),
        attachmentPath: pickedImageFile == null ? existingAttachmentPath : null,
        imageFile: pickedImageFile,
        correctOptionIndex: correctOptionIndex,
        options: [
          for (var j = 0; j < options.length; j++)
            QuizOptionInput(
              orderIndex: j,
              optionText: options[j].controller.text.trim(),
              isCorrect: j == correctOptionIndex,
            ),
        ],
      );
    }
    final answer = expectedAnswerController.text.trim();
    return QuizQuestionInput(
      orderIndex: orderIndex,
      questionType: QuizQuestionType.written,
      points: parsedPoints,
      questionText: textController.text.trim(),
      attachmentPath: pickedImageFile == null ? existingAttachmentPath : null,
      imageFile: pickedImageFile,
      correctAnswer: answer.isEmpty ? null : answer,
    );
  }

  void dispose() {
    textController.dispose();
    pointsController.dispose();
    expectedAnswerController.dispose();
    for (final opt in options) {
      opt.dispose();
    }
  }
}

/// Returns true when any field or question differs from [initial].
bool hasQuizEditorChanges({
  required QuizDetail initial,
  required String title,
  required String description,
  required DateTime startLocal,
  required int? durationMinutes,
  required bool randomizeQuestions,
  required bool showCorrectAnswers,
  required bool enableAutoGradingForWritten,
  required bool enableCheatDetection,
  required List<QuizQuestionDraft> questions,
}) {
  final summary = initial.summary;
  if (title.trim() != summary.title.trim()) return true;
  if (description.trim() != (summary.description?.trim() ?? '')) return true;

  final origStart = summary.startDateTime.toLocal();
  if (startLocal.year != origStart.year ||
      startLocal.month != origStart.month ||
      startLocal.day != origStart.day ||
      startLocal.hour != origStart.hour ||
      startLocal.minute != origStart.minute) {
    return true;
  }

  if (durationMinutes != summary.durationMinutes) return true;
  if (randomizeQuestions != initial.randomizeQuestions) return true;
  if (showCorrectAnswers != initial.showCorrectAnswers) return true;
  if (enableAutoGradingForWritten !=
      summary.enableAutoGradingForWrittenQuestions) {
    return true;
  }
  if (enableCheatDetection != summary.enableCheatDetection) return true;

  if (questions.length != initial.questions.length) return true;
  for (var i = 0; i < questions.length; i++) {
    final d = questions[i];
    final orig = initial.questions[i];
    if (d.questionType != orig.questionType) return true;
    if (d.textController.text.trim() != orig.questionText.trim()) return true;
    if ((d.parsedPoints - orig.points).abs() > 1e-6) return true;
    if (d.pickedImageFile != null) return true;
    if ((d.existingAttachmentPath?.trim() ?? '') !=
        (orig.attachmentPath?.trim() ?? '')) {
      return true;
    }

    if (d.questionType == QuizQuestionType.mcq) {
      var origCorrect = orig.correctOptionIndex ?? -1;
      if (origCorrect < 0 || origCorrect >= orig.options.length) {
        origCorrect = orig.options.indexWhere((o) => o.isCorrect);
      }
      if (origCorrect < 0) origCorrect = 0;
      if (d.correctOptionIndex != origCorrect) return true;
      if (d.options.length != orig.options.length) return true;
      for (var j = 0; j < d.options.length; j++) {
        if (d.options[j].controller.text.trim() !=
            orig.options[j].optionText.trim()) {
          return true;
        }
      }
    } else {
      if (d.expectedAnswerController.text.trim() !=
          (orig.correctAnswer?.trim() ?? '')) {
        return true;
      }
    }
  }
  return false;
}
