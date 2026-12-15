import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/services/app_lifecycle_notifier.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../domain/entities/course_attendance.dart';
import '../../domain/entities/course_attendance_inputs.dart';
import '../../domain/entities/course_detail.dart';
import '../bloc/course_attendance_bloc.dart';
import '../bloc/course_attendance_event.dart';
import '../bloc/course_attendance_state.dart';
import '../utils/attendance_ui_helper.dart';
import 'attendance_add_student_sheet.dart';
import 'attendance_check_in_sheet.dart';
import 'attendance_generate_qr_sheet.dart';
import 'attendance_skeleton.dart';
import 'attendance_student_record_card.dart';
import 'attendance_topic_card.dart';

/// Sliver-based Course Attendance tab embedded inside [CourseWorkspaceScreen]'s
/// `CustomScrollView` (no redundant header row per Rule 15).
class AttendanceTabSliver extends StatelessWidget {
  final CourseDetail course;
  final CourseAttendanceBloc bloc;
  final AppLifecycleNotifier? lifecycleNotifier;
  final AttendanceCameraScannerBuilder? cameraScannerBuilder;
  final VoidCallback? onAccessRevoked;

  const AttendanceTabSliver({
    super.key,
    required this.course,
    required this.bloc,
    this.lifecycleNotifier,
    this.cameraScannerBuilder,
    this.onAccessRevoked,
  });

  Future<void> _openGenerateQr(
    BuildContext context,
    List<AttendanceTopic> topics, {
    String? initialTopicName,
  }) {
    return AttendanceGenerateQrSheet.showAndDisplayQr(
      context,
      bloc: bloc,
      courseId: course.courseId,
      existingTopicNames: topics
          .map((t) => t.topicName)
          .toList(growable: false),
      initialTopicName: initialTopicName,
    );
  }

  Future<void> _openCheckIn(BuildContext context) {
    return AttendanceCheckInSheet.showAndCheckIn(
      context,
      bloc: bloc,
      courseId: course.courseId,
      lifecycleNotifier: lifecycleNotifier,
      cameraScannerBuilder: cameraScannerBuilder,
    );
  }

  Future<void> _confirmPublish(
    BuildContext context,
    AttendanceTopic topic,
  ) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.attendancePublishConfirmTitle,
      message: l10n.attendancePublishConfirmMessage(topic.topicName),
      confirmLabel: l10n.attendancePublishGradesAction,
      cancelLabel: l10n.cancel,
      icon: AppIcons.publish,
    );
    if (!confirmed || !context.mounted) return;
    bloc.add(
      CourseAttendancePublishGradesRequested(
        PublishAttendanceGradesInput(
          courseId: course.courseId,
          attendanceId: topic.id,
        ),
      ),
    );
  }

  Future<void> _confirmDeleteTopic(
    BuildContext context,
    AttendanceTopic topic,
  ) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.attendanceDeleteConfirmTitle,
      message: l10n.attendanceDeleteConfirmMessage(topic.topicName),
      confirmLabel: l10n.delete,
      cancelLabel: l10n.cancel,
      isDestructive: true,
      icon: AppIcons.trash,
    );
    if (!confirmed || !context.mounted) return;
    bloc.add(
      CourseAttendanceDeleteTopicRequested(
        DeleteAttendanceTopicInput(
          courseId: course.courseId,
          attendanceId: topic.id,
        ),
      ),
    );
  }

  Future<void> _confirmRemoveScan(
    BuildContext context,
    AttendanceTopic topic,
    AttendanceScan scan,
  ) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.attendanceRemoveScanConfirmTitle,
      message: l10n.attendanceRemoveScanConfirmMessage(scan.studentFullName),
      confirmLabel: l10n.attendanceRemoveScanAction,
      cancelLabel: l10n.cancel,
      isDestructive: true,
      icon: AppIcons.trash,
    );
    if (!confirmed || !context.mounted) return;
    bloc.add(
      CourseAttendanceRemoveScanRequested(
        RemoveAttendanceScanInput(
          courseId: course.courseId,
          attendanceId: topic.id,
          scanId: scan.scanId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isStudentView = AttendanceUiHelper.isStudentView(course);
    final canManage = AttendanceUiHelper.canManageAttendance(course);
    final canCheckIn = AttendanceUiHelper.canCheckIn(course);
    final hasFab = canManage || canCheckIn;

    return BlocConsumer<CourseAttendanceBloc, CourseAttendanceState>(
      bloc: bloc,
      listenWhen: (prev, curr) =>
          prev.actionTimestamp != curr.actionTimestamp ||
          prev.accessRevoked != curr.accessRevoked,
      listener: (context, state) {
        if (ModalRoute.of(context)?.isCurrent != true) return;
        if (state.accessRevoked) {
          onAccessRevoked?.call();
          return;
        }
        final successMsg = AttendanceUiHelper.mutationSuccessToast(
          state.lastMutation,
          l10n,
        );
        if (successMsg != null) {
          SnackBarUtils.showSuccess(context, successMsg);
          bloc.add(const CourseAttendanceFeedbackCleared());
          return;
        }
        if (state.actionError != null &&
            state.actionError!.isNotEmpty &&
            state.hasVisibleContent &&
            !state.isGeneratingQr &&
            !state.isAddingStudent &&
            !state.isCheckingIn) {
          SnackBarUtils.showError(
            context,
            AttendanceUiHelper.resolveError(
              state.actionErrorCode,
              state.actionError,
              l10n,
            ),
          );
          bloc.add(const CourseAttendanceFeedbackCleared());
        }
      },
      builder: (context, state) {
        final bottomClearance = hasFab ? 72.0 : 0.0;

        if (!state.hasVisibleContent &&
            (state.status == CourseAttendanceStatus.initial ||
                state.status == CourseAttendanceStatus.loading)) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomClearance),
              child: const AttendanceSkeletonList(itemCount: 4),
            ),
          );
        }

        if (!state.hasVisibleContent &&
            state.status == CourseAttendanceStatus.error) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomClearance),
              child: EmptyStateIndicator(
                icon: AppIcons.statusError,
                title: l10n.attendanceLoadErrorTitle,
                message: AttendanceUiHelper.resolveError(
                  state.actionErrorCode,
                  state.actionError,
                  l10n,
                ),
                actionText: l10n.retry,
                onAction: () => bloc.add(
                  CourseAttendanceLoadRequested(
                    isStudentView: isStudentView,
                    forceRefresh: true,
                  ),
                ),
              ),
            ),
          );
        }

        if (isStudentView) {
          final records = state.studentRecords;
          if (records.isEmpty) {
            return SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(bottom: bottomClearance),
                child: EmptyStateIndicator(
                  icon: AppIcons.attendance,
                  title: l10n.attendanceEmptyStudentTitle,
                  message: l10n.attendanceEmptyStudentSubtitle,
                  actionText: canCheckIn ? l10n.attendanceCheckInAction : null,
                  onAction: canCheckIn ? () => _openCheckIn(context) : null,
                ),
              ),
            );
          }

          return SliverPadding(
            padding: EdgeInsets.only(bottom: bottomClearance),
            sliver: SliverList.separated(
              itemCount: records.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) =>
                  AttendanceStudentRecordCard(record: records[index]),
            ),
          );
        }

        final topics = state.topics;
        if (topics.isEmpty) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomClearance),
              child: EmptyStateIndicator(
                icon: AppIcons.attendance,
                title: l10n.attendanceEmptyInstructorTitle,
                message: l10n.attendanceEmptyInstructorSubtitle,
                actionText: canManage ? l10n.attendanceGenerateQrAction : null,
                onAction: canManage
                    ? () => _openGenerateQr(context, topics)
                    : null,
              ),
            ),
          );
        }

        return SliverPadding(
          padding: EdgeInsets.only(bottom: bottomClearance),
          sliver: SliverList.separated(
            itemCount: topics.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final topic = topics[index];
              return AttendanceTopicCard(
                topic: topic,
                isExpanded: state.expandedTopicIds.contains(topic.id),
                canManage: canManage,
                isBusy: state.busyTopicIds.contains(topic.id),
                busyScanIds: state.busyScanIds,
                onToggleExpand: () =>
                    bloc.add(CourseAttendanceTopicExpansionToggled(topic.id)),
                onReissueQr: () => _openGenerateQr(
                  context,
                  topics,
                  initialTopicName: topic.topicName,
                ),
                onAddStudent: () => AttendanceAddStudentSheet.showAndAdd(
                  context,
                  bloc: bloc,
                  courseId: course.courseId,
                  attendanceId: topic.id,
                  topicName: topic.topicName,
                ),
                onPublishGrades: () => _confirmPublish(context, topic),
                onDeleteTopic: () => _confirmDeleteTopic(context, topic),
                onRemoveScan: (scan) =>
                    _confirmRemoveScan(context, topic, scan),
              );
            },
          ),
        );
      },
    );
  }
}
