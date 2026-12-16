import 'package:equatable/equatable.dart';

import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_quiz.dart';
import '../utils/quiz_proctoring_recorder.dart';

enum QuizTakeStatus {
  loading,
  consentRequired,
  proctoringPreparing,
  active,
  submitting,
  submitted,
  timeExpiredEmpty,
  terminatedCheating,
  error,
}

class QuizTakeState extends Equatable {
  final QuizTakeStatus status;
  final CourseDetail? course;
  final CourseQuiz? summary;
  final QuizDetail? detail;
  final Map<String, int> mcqAnswers;
  final Map<String, String> writtenAnswers;
  final DateTime? endAtUtc;
  final DateTime? graceDeadlineUtc;
  final int remainingSeconds;
  final bool isAutoSubmitting;
  final bool wasAutoSubmitted;
  final bool isRecordingActive;
  final bool accessRevoked;
  final String? errorCode;
  final String? errorMessage;
  final QuizRecorderErrorKind? recorderErrorKind;
  final String? inlineNoticeCode;
  final DateTime? noticeTimestamp;

  const QuizTakeState({
    this.status = QuizTakeStatus.loading,
    this.course,
    this.summary,
    this.detail,
    this.mcqAnswers = const <String, int>{},
    this.writtenAnswers = const <String, String>{},
    this.endAtUtc,
    this.graceDeadlineUtc,
    this.remainingSeconds = 0,
    this.isAutoSubmitting = false,
    this.wasAutoSubmitted = false,
    this.isRecordingActive = false,
    this.accessRevoked = false,
    this.errorCode,
    this.errorMessage,
    this.recorderErrorKind,
    this.inlineNoticeCode,
    this.noticeTimestamp,
  });

  bool get enableCheatDetection =>
      detail?.summary.enableCheatDetection ??
      summary?.enableCheatDetection ??
      false;

  int get totalQuestions => detail?.questions.length ?? 0;

  int get answeredCount {
    final questions = detail?.questions;
    if (questions == null) return 0;
    var count = 0;
    for (final q in questions) {
      if (q.questionType == QuizQuestionType.mcq) {
        if (mcqAnswers.containsKey(q.id)) count++;
      } else {
        final txt = writtenAnswers[q.id]?.trim() ?? '';
        if (txt.isNotEmpty) count++;
      }
    }
    return count;
  }

  QuizTakeState copyWith({
    QuizTakeStatus? status,
    FieldUpdate<CourseDetail?>? course,
    FieldUpdate<CourseQuiz?>? summary,
    FieldUpdate<QuizDetail?>? detail,
    Map<String, int>? mcqAnswers,
    Map<String, String>? writtenAnswers,
    FieldUpdate<DateTime?>? endAtUtc,
    FieldUpdate<DateTime?>? graceDeadlineUtc,
    int? remainingSeconds,
    bool? isAutoSubmitting,
    bool? wasAutoSubmitted,
    bool? isRecordingActive,
    bool? accessRevoked,
    FieldUpdate<String?>? errorCode,
    FieldUpdate<String?>? errorMessage,
    FieldUpdate<QuizRecorderErrorKind?>? recorderErrorKind,
    FieldUpdate<String?>? inlineNoticeCode,
    FieldUpdate<DateTime?>? noticeTimestamp,
  }) {
    return QuizTakeState(
      status: status ?? this.status,
      course: course != null ? course.value : this.course,
      summary: summary != null ? summary.value : this.summary,
      detail: detail != null ? detail.value : this.detail,
      mcqAnswers: mcqAnswers ?? this.mcqAnswers,
      writtenAnswers: writtenAnswers ?? this.writtenAnswers,
      endAtUtc: endAtUtc != null ? endAtUtc.value : this.endAtUtc,
      graceDeadlineUtc: graceDeadlineUtc != null
          ? graceDeadlineUtc.value
          : this.graceDeadlineUtc,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      isAutoSubmitting: isAutoSubmitting ?? this.isAutoSubmitting,
      wasAutoSubmitted: wasAutoSubmitted ?? this.wasAutoSubmitted,
      isRecordingActive: isRecordingActive ?? this.isRecordingActive,
      accessRevoked: accessRevoked ?? this.accessRevoked,
      errorCode: errorCode != null ? errorCode.value : this.errorCode,
      errorMessage: errorMessage != null
          ? errorMessage.value
          : this.errorMessage,
      recorderErrorKind: recorderErrorKind != null
          ? recorderErrorKind.value
          : this.recorderErrorKind,
      inlineNoticeCode: inlineNoticeCode != null
          ? inlineNoticeCode.value
          : this.inlineNoticeCode,
      noticeTimestamp: noticeTimestamp != null
          ? noticeTimestamp.value
          : this.noticeTimestamp,
    );
  }

  @override
  List<Object?> get props => [
    status,
    course,
    summary,
    detail,
    mcqAnswers,
    writtenAnswers,
    endAtUtc,
    graceDeadlineUtc,
    remainingSeconds,
    isAutoSubmitting,
    wasAutoSubmitted,
    isRecordingActive,
    accessRevoked,
    errorCode,
    errorMessage,
    recorderErrorKind,
    inlineNoticeCode,
    noticeTimestamp,
  ];
}
