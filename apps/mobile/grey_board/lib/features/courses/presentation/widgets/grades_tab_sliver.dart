import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_gradebook.dart';
import '../bloc/course_grades_bloc.dart';
import '../bloc/course_grades_event.dart';
import '../bloc/course_grades_state.dart';
import '../utils/grades_ui_helper.dart';
import 'grade_edit_score_sheet.dart';
import 'grade_import_sheet.dart';
import 'grade_reorder_sheet.dart';
import 'grade_total_points_sheet.dart';
import 'grades_instructor_controls_row.dart';
import 'grades_instructor_item_card.dart';
import 'grades_instructor_student_card.dart';
import 'grades_skeleton.dart';
import 'grades_student_view.dart';

typedef GradebookSaveFileCallback = Future<Uri?> Function({
  required String fileName,
  required Uint8List bytes,
  String mimeType,
  String? dialogTitle,
});

/// Sliver-based Course Grades tab embedded inside [CourseWorkspaceScreen]'s
/// `CustomScrollView` (no redundant header row per Rule 15).
class GradesTabSliver extends StatelessWidget {
  final CourseDetail course;
  final CourseGradesBloc bloc;
  final GradebookPickExcelCallback? pickExcelFile;
  final GradebookSaveFileCallback? saveFileOverride;
  final VoidCallback? onAccessRevoked;

  const GradesTabSliver({
    super.key,
    required this.course,
    required this.bloc,
    this.pickExcelFile,
    this.saveFileOverride,
    this.onAccessRevoked,
  });

  Future<void> _handleExportBytes(BuildContext context, Uint8List bytes) async {
    final l10n = context.l10n;
    if (bytes.isEmpty) {
      SnackBarUtils.showError(context, l10n.gradesExportEmptyError);
      return;
    }
    try {
      final saver = saveFileOverride ?? FilePicker.saveFile;
      final savedUri = await saver(
        fileName: 'gradebook.xlsx',
        bytes: bytes,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        dialogTitle: l10n.gradesExportExcelAction,
      );
      if (savedUri != null && context.mounted) {
        SnackBarUtils.showSuccess(context, l10n.gradesExportSuccessToast);
      }
    } catch (_) {
      if (context.mounted) {
        SnackBarUtils.showError(context, l10n.gradesExportEmptyError);
      }
    } finally {
      if (!bloc.isClosed) {
        bloc.add(const CourseGradesExportCleared());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isStudent = GradesUiHelper.isStudentView(course);
    final canManage = GradesUiHelper.canManageGrades(course);
    final bottomClearance = canManage ? 72.0 : 0.0;

    return BlocConsumer<CourseGradesBloc, CourseGradesState>(
      bloc: bloc,
      listenWhen: (prev, curr) =>
          prev.actionTimestamp != curr.actionTimestamp ||
          prev.exportTimestamp != curr.exportTimestamp ||
          prev.accessRevoked != curr.accessRevoked,
      listener: (context, state) {
        if (ModalRoute.of(context)?.isCurrent != true) return;
        if (state.accessRevoked) {
          onAccessRevoked?.call();
          return;
        }
        if (state.exportedBytes != null && state.exportTimestamp != null) {
          _handleExportBytes(context, state.exportedBytes!);
          return;
        }
        final successMsg = GradesUiHelper.mutationSuccessToast(
          state.lastMutation,
          l10n,
        );
        if (successMsg != null) {
          SnackBarUtils.showSuccess(context, successMsg);
          if (!bloc.isClosed) {
            bloc.add(const CourseGradesFeedbackCleared());
          }
          return;
        }
        if (state.actionError != null &&
            state.actionError!.isNotEmpty &&
            state.hasVisibleContent &&
            !state.isSubmitting) {
          SnackBarUtils.showError(
            context,
            GradesUiHelper.resolveError(
              state.actionErrorCode,
              state.actionError,
              l10n,
            ),
          );
          if (!bloc.isClosed) {
            bloc.add(const CourseGradesFeedbackCleared());
          }
        }
      },
      builder: (context, state) {
        if (!state.hasVisibleContent &&
            (state.status == CourseGradesStatus.initial ||
                state.status == CourseGradesStatus.loading)) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomClearance),
              child: const GradesSkeletonList(itemCount: 4),
            ),
          );
        }

        if (!state.hasVisibleContent &&
            state.status == CourseGradesStatus.error) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomClearance),
              child: EmptyStateIndicator(
                icon: AppIcons.statusError,
                title: l10n.gradesLoadErrorTitle,
                message: GradesUiHelper.resolveError(
                  state.actionErrorCode,
                  state.actionError,
                  l10n,
                ),
                actionText: l10n.retry,
                onAction: () => bloc.add(
                  CourseGradesLoadRequested(
                    isStudentView: isStudent,
                    forceRefresh: true,
                  ),
                ),
              ),
            ),
          );
        }

        final snapshot = state.snapshot;
        if (snapshot == null) {
          return const SliverToBoxAdapter(child: SizedBox.shrink());
        }

        if (isStudent) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomClearance),
              child: GradesStudentView(snapshot: snapshot),
            ),
          );
        }

        return _buildInstructorSliver(
          context,
          state: state,
          snapshot: snapshot,
          canManage: canManage,
          bottomClearance: bottomClearance,
        );
      },
    );
  }

  Widget _buildInstructorSliver(
    BuildContext context, {
    required CourseGradesState state,
    required CourseGradebookSnapshot snapshot,
    required bool canManage,
    required double bottomClearance,
  }) {
    final l10n = context.l10n;
    final items = snapshot.gradeItems;
    final students = snapshot.students;

    if (items.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomClearance),
          child: EmptyStateIndicator(
            key: const Key('grades_instructor_empty'),
            icon: AppIcons.grades,
            title: l10n.gradesEmptyInstructorTitle,
            message: l10n.gradesEmptyInstructorSubtitle,
            actionText: canManage ? l10n.gradesImportExternalAction : null,
            onAction: canManage
                ? () => GradeImportSheet.showAndImport(
                    context,
                    bloc: bloc,
                    courseId: course.courseId,
                    pickExcelFile: pickExcelFile,
                  )
                : null,
          ),
        ),
      );
    }

    final filteredStudents = GradesUiHelper.filterStudents(
      students,
      state.searchQuery,
    );
    final hasQuery = state.searchQuery.trim().isNotEmpty;

    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: GradesInstructorControlsRow(
              viewMode: state.viewMode,
              studentCount: students.length,
              itemCount: items.length,
              searchQuery: state.searchQuery,
              canManage: canManage,
              isExporting: state.isExporting,
              onViewModeChanged: (mode) =>
                  bloc.add(CourseGradesViewModeChanged(mode)),
              onSearchChanged: (q) => bloc.add(CourseGradesSearchChanged(q)),
              onExportExcel: () =>
                  bloc.add(const CourseGradesDownloadRequested()),
              onReorderItems: () => GradeReorderSheet.showAndReorder(
                context,
                bloc: bloc,
                courseId: course.courseId,
                items: items,
              ),
            ),
          ),
        ),
        if (state.viewMode == GradesViewMode.byStudent)
          if (filteredStudents.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(bottom: bottomClearance),
                child: EmptyStateIndicator(
                  key: const Key('grades_students_empty'),
                  icon: hasQuery ? AppIcons.search : AppIcons.students,
                  title: hasQuery
                      ? l10n.gradesNoSearchResultsTitle
                      : l10n.gradesEmptyStudentsTitle,
                  message: hasQuery
                      ? l10n.gradesNoSearchResultsSubtitle
                      : l10n.gradesEmptyStudentsSubtitle,
                ),
              ),
            )
          else
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(bottom: bottomClearance),
                child: _ResponsiveCardList(
                  children: [
                    for (final student in filteredStudents)
                      GradesInstructorStudentCard(
                        student: student,
                        gradeItems: items,
                        totalMaxPoints: snapshot.totalMaxPoints,
                        isExpanded: state.expandedIds.contains(
                          student.studentUserId,
                        ),
                        canManage: canManage,
                        busyKeys: state.busyKeys,
                        onToggleExpanded: () => bloc.add(
                          CourseGradesExpansionToggled(student.studentUserId),
                        ),
                        onEditItemScore: (item, currentScore) =>
                            GradeEditScoreSheet.showAndEdit(
                              context,
                              bloc: bloc,
                              courseId: course.courseId,
                              item: item,
                              student: student,
                              currentScore: currentScore,
                            ),
                      ),
                  ],
                ),
              ),
            )
        else
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomClearance),
              child: _ResponsiveCardList(
                children: [
                  for (final item in items)
                    GradesInstructorItemCard(
                      item: item,
                      students: students,
                      isExpanded: state.expandedIds.contains(item.gradeItemId),
                      canManage: canManage,
                      busyKeys: state.busyKeys,
                      onToggleExpanded: () => bloc.add(
                        CourseGradesExpansionToggled(item.gradeItemId),
                      ),
                      onEditTotalPoints: () =>
                          GradeTotalPointsSheet.showAndEdit(
                            context,
                            bloc: bloc,
                            courseId: course.courseId,
                            item: item,
                          ),
                      onEditStudentScore: (student, currentScore) =>
                          GradeEditScoreSheet.showAndEdit(
                            context,
                            bloc: bloc,
                            courseId: course.courseId,
                            item: item,
                            student: student,
                            currentScore: currentScore,
                          ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ResponsiveCardList extends StatelessWidget {
  final List<Widget> children;

  const _ResponsiveCardList({required this.children});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 600) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.sm),
                children[i],
              ],
            ],
          );
        }
        final rows = <Widget>[];
        for (var i = 0; i < children.length; i += 2) {
          final first = children[i];
          final second = i + 1 < children.length ? children[i + 1] : null;
          if (i > 0) rows.add(const SizedBox(height: AppSpacing.sm));
          rows.add(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: first),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: second ?? const SizedBox.shrink()),
              ],
            ),
          );
        }
        return Column(mainAxisSize: MainAxisSize.min, children: rows);
      },
    );
  }
}
