import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_url_resolver.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_people_inputs.dart';
import '../bloc/course_people_bloc.dart';
import '../bloc/course_people_event.dart';
import '../bloc/course_people_state.dart';
import '../utils/people_ui_helper.dart';
import 'people_controls_row.dart';
import 'people_member_card.dart';
import 'people_skeleton.dart';
import 'people_tab_sections.dart';
import 'people_waitlist_bulk_bar.dart';

/// Sliver-based Course People tab embedded inside [CourseWorkspaceScreen]'s
/// `CustomScrollView` so scrolling collapses [CourseWorkspaceBanner] while
/// keeping [CourseWorkspaceTabBar] pinned.
class PeopleTabSliver extends StatelessWidget {
  final CourseDetail course;
  final CoursePeopleBloc bloc;
  final String? currentUserId;
  final MediaUrlResolver? mediaUrlResolver;
  final VoidCallback? onAccessRevoked;

  const PeopleTabSliver({
    super.key,
    required this.course,
    required this.bloc,
    this.currentUserId,
    this.mediaUrlResolver,
    this.onAccessRevoked,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocConsumer<CoursePeopleBloc, CoursePeopleState>(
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
        final successMsg = PeopleUiHelper.mutationSuccessToast(state, l10n);
        if (successMsg != null) {
          SnackBarUtils.showSuccess(context, successMsg);
          bloc.add(const CoursePeopleFeedbackCleared());
          return;
        }
        if (state.actionError != null &&
            state.actionError!.isNotEmpty &&
            state.hasVisibleContent) {
          SnackBarUtils.showError(
            context,
            PeopleUiHelper.resolveActionError(state, l10n),
          );
          bloc.add(const CoursePeopleFeedbackCleared());
        }
      },
      builder: (context, state) {
        final showRequestsSegment =
            course.allowWaitlist || state.pendingRequests.isNotEmpty;
        final activeSegment = showRequestsSegment
            ? state.activeSegment
            : CoursePeopleSegment.members;

        return SliverMainAxisGroup(
          slivers: [
            _buildControlsSliver(
              state: state,
              showRequestsSegment: showRequestsSegment,
              activeSegment: activeSegment,
            ),
            if (!state.hasVisibleContent &&
                (state.status == CoursePeopleStatus.initial ||
                    state.status == CoursePeopleStatus.loading))
              const SliverToBoxAdapter(child: PeopleSkeletonList(itemCount: 4))
            else if (!state.hasVisibleContent &&
                state.status == CoursePeopleStatus.error)
              SliverToBoxAdapter(
                child: EmptyStateIndicator(
                  icon: AppIcons.statusError,
                  title: l10n.peopleLoadErrorTitle,
                  message: PeopleUiHelper.resolveActionError(state, l10n),
                  actionText: l10n.retry,
                  onAction: () => bloc.add(
                    CoursePeopleLoadRequested(
                      allowWaitlist: course.allowWaitlist,
                      forceRefresh: true,
                    ),
                  ),
                ),
              )
            else if (activeSegment == CoursePeopleSegment.requests)
              _buildRequestsSliver(context, l10n: l10n, state: state)
            else
              _buildMembersSliver(context, l10n: l10n, state: state),
          ],
        );
      },
    );
  }

  Widget _buildControlsSliver({
    required CoursePeopleState state,
    required bool showRequestsSegment,
    required CoursePeopleSegment activeSegment,
  }) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: PeopleControlsRow(
          showRequestsSegment: showRequestsSegment,
          activeSegment: activeSegment,
          membersCount: state.instructors.length + state.students.length,
          pendingCount: state.pendingRequests.length,
          searchQuery: state.searchQuery,
          onSegmentChanged: (seg) => bloc.add(CoursePeopleSegmentChanged(seg)),
          onSearchChanged: (q) => bloc.add(CoursePeopleSearchChanged(q)),
        ),
      ),
    );
  }

  Widget _buildMembersSliver(
    BuildContext context, {
    required AppLocalizations l10n,
    required CoursePeopleState state,
  }) {
    final instructors = PeopleUiHelper.filterMembers(
      state.instructors,
      state.searchQuery,
    );
    final students = PeopleUiHelper.filterMembers(
      state.students,
      state.searchQuery,
    );
    final hasQuery = state.searchQuery.trim().isNotEmpty;

    if (instructors.isEmpty && students.isEmpty) {
      return SliverToBoxAdapter(
        child: EmptyStateIndicator(
          icon: hasQuery ? AppIcons.search : AppIcons.students,
          title: hasQuery
              ? l10n.peopleNoSearchResultsTitle
              : l10n.peopleEmptyMembersTitle,
          message: hasQuery
              ? l10n.peopleNoSearchResultsSubtitle
              : l10n.peopleEmptyMembersSubtitle,
        ),
      );
    }

    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (instructors.isNotEmpty)
            PeopleCollapsibleSection(
              sectionKey: const Key('people_instructors_section'),
              headerKey: const Key('people_instructors_header'),
              title: l10n.peopleInstructorsSection,
              count: instructors.length,
              isExpanded: hasQuery || state.instructorsExpanded,
              onToggle: () =>
                  bloc.add(const CoursePeopleInstructorsSectionToggled()),
              children: [
                for (var i = 0; i < instructors.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.sm),
                  PeopleMemberCard(
                    course: course,
                    member: instructors[i],
                    currentUserId: currentUserId,
                    mediaUrlResolver: mediaUrlResolver,
                    isBusy: state.busyUserIds.contains(instructors[i].userId),
                    onRemove: () => PeopleTabDialogs.confirmRemove(
                      context,
                      bloc,
                      instructors[i],
                    ),
                  ),
                ],
              ],
            ),
          if (instructors.isNotEmpty && students.isNotEmpty)
            const SizedBox(height: AppSpacing.md),
          if (students.isNotEmpty)
            PeopleCollapsibleSection(
              sectionKey: const Key('people_students_section'),
              headerKey: const Key('people_students_header'),
              title: l10n.peopleStudentsSection,
              count: students.length,
              isExpanded: hasQuery || state.studentsExpanded,
              onToggle: () =>
                  bloc.add(const CoursePeopleStudentsSectionToggled()),
              children: [
                for (var i = 0; i < students.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.sm),
                  PeopleMemberCard(
                    course: course,
                    member: students[i],
                    currentUserId: currentUserId,
                    mediaUrlResolver: mediaUrlResolver,
                    isBusy: state.busyUserIds.contains(students[i].userId),
                    onPromote: () => PeopleTabDialogs.confirmPromote(
                      context,
                      bloc,
                      students[i],
                    ),
                    onResetDevice: () => PeopleTabDialogs.confirmResetDevice(
                      context,
                      bloc,
                      students[i],
                    ),
                    onRemove: () => PeopleTabDialogs.confirmRemove(
                      context,
                      bloc,
                      students[i],
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildRequestsSliver(
    BuildContext context, {
    required AppLocalizations l10n,
    required CoursePeopleState state,
  }) {
    final filtered = PeopleUiHelper.filterRequests(
      state.pendingRequests,
      state.searchQuery,
    );
    final hasQuery = state.searchQuery.trim().isNotEmpty;
    final canAct = PeopleUiHelper.canManageWaitlist(course);

    if (filtered.isEmpty) {
      return SliverToBoxAdapter(
        child: EmptyStateIndicator(
          icon: hasQuery ? AppIcons.search : AppIcons.waitlist,
          title: hasQuery
              ? l10n.peopleNoSearchResultsTitle
              : l10n.peopleEmptyRequestsTitle,
          message: hasQuery
              ? l10n.peopleNoSearchResultsSubtitle
              : l10n.peopleEmptyRequestsSubtitle,
        ),
      );
    }

    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (canAct) ...[
            PeopleWaitlistBulkBar(
              totalCount: filtered.length,
              selectedCount: state.selectedUserIds.length,
              isSelectionMode: state.isSelectionMode,
              isSubmitting: state.isBulkSubmitting,
              onToggleSelectionMode: () =>
                  bloc.add(const CoursePeopleSelectionModeToggled()),
              onToggleSelectAll: () =>
                  bloc.add(const CoursePeopleSelectAllRequestsToggled()),
              onAcceptSelected: () => PeopleTabDialogs.confirmBulkRespond(
                context,
                bloc,
                choice: EnrollmentResponseChoice.accept,
                count: state.selectedUserIds.length,
              ),
              onRejectSelected: () => PeopleTabDialogs.confirmBulkRespond(
                context,
                bloc,
                choice: EnrollmentResponseChoice.reject,
                count: state.selectedUserIds.length,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          for (var i = 0; i < filtered.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            PeopleWaitlistCard(
              request: filtered[i],
              mediaUrlResolver: mediaUrlResolver,
              isSelectionMode: state.isSelectionMode,
              isSelected: state.selectedUserIds.contains(filtered[i].userId),
              isBusy:
                  state.isBulkSubmitting ||
                  state.busyUserIds.contains(filtered[i].userId),
              readOnly: !canAct,
              onToggleSelect: () => bloc.add(
                CoursePeopleRequestSelectionToggled(filtered[i].userId),
              ),
              onAccept: () => bloc.add(
                CoursePeopleRespondRequested(
                  request: filtered[i],
                  response: EnrollmentResponseChoice.accept,
                  idGenType: course.idGenType,
                ),
              ),
              onReject: () => PeopleTabDialogs.confirmRejectSingle(
                context,
                bloc,
                course,
                filtered[i],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
