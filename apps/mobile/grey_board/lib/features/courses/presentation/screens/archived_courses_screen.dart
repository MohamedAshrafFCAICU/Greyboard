import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/shell/feature_sub_screen_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_url_resolver.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_refresh_indicator.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../domain/entities/course_summary.dart';
import '../bloc/archived_courses_bloc.dart';
import '../bloc/archived_courses_event.dart';
import '../bloc/archived_courses_state.dart';
import '../utils/course_ui_helper.dart';
import '../widgets/components/courses_desktop_layout.dart';
import '../widgets/components/courses_mobile_layout.dart';
import '../widgets/components/courses_tablet_layout.dart';
import '../widgets/course_skeleton.dart';
import '../widgets/courses_search_header.dart';

/// Archived Courses dashboard inside [MainAppShell].
class ArchivedCoursesScreen extends StatefulWidget {
  final ArchivedCoursesBloc? bloc;
  final MediaUrlResolver? mediaUrlResolver;

  const ArchivedCoursesScreen({super.key, this.bloc, this.mediaUrlResolver});

  @override
  State<ArchivedCoursesScreen> createState() => _ArchivedCoursesScreenState();
}

class _ArchivedCoursesScreenState extends State<ArchivedCoursesScreen> {
  late final ArchivedCoursesBloc _bloc;
  late final bool _ownsBloc;
  late final MediaUrlResolver _mediaUrlResolver;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _mediaUrlResolver =
        widget.mediaUrlResolver ??
        (sl.isRegistered<MediaUrlResolver>()
            ? sl<MediaUrlResolver>()
            : const MediaUrlResolver());
    if (widget.bloc != null) {
      _bloc = widget.bloc!;
      _ownsBloc = false;
    } else {
      ArchivedCoursesBloc? existing;
      try {
        existing = context.read<ArchivedCoursesBloc>();
      } catch (_) {
        existing = null;
      }
      if (existing != null) {
        _bloc = existing;
        _ownsBloc = false;
      } else {
        _bloc = sl<ArchivedCoursesBloc>();
        _ownsBloc = true;
      }
    }
    _bloc.add(const ArchivedCoursesLoadRequested());
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (_ownsBloc) {
      _bloc.close();
    }
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    _bloc.add(const ArchivedCoursesLoadRequested(forceRefresh: true));
    await _bloc.stream.firstWhere(
      (s) => !s.isRefreshing && s.status != ArchivedCoursesStatus.loading,
    );
  }

  void _openCourseWorkspace(CourseSummary course) {
    FocusManager.instance.primaryFocus?.unfocus();
    context.push(AppRouter.courseDetailLocation(course.courseId), extra: true);
  }

  Future<void> _confirmUnarchiveCourse(CourseSummary course) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.courseUnarchiveConfirmTitle,
      message: l10n.courseUnarchiveConfirmMessage(course.courseName),
      confirmLabel: l10n.courseUnarchiveAction,
      cancelLabel: l10n.cancel,
    );
    if (!confirmed || !mounted) return;
    _bloc.add(ArchivedCoursesUnarchiveRequested(course.courseId));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return FeatureSubScreenShell(
      isStandalone: false,
      body: BlocProvider<ArchivedCoursesBloc>.value(
        value: _bloc,
        child: BlocConsumer<ArchivedCoursesBloc, ArchivedCoursesState>(
          listenWhen: (prev, curr) =>
              prev.actionTimestamp != curr.actionTimestamp &&
              curr.actionTimestamp != null,
          listener: (context, state) {
            if (ModalRoute.of(context)?.isCurrent != true) return;
            final l10n = context.l10n;
            if (state.actionMessage ==
                ArchivedCoursesBloc.unarchivedMessageKey) {
              SnackBarUtils.showSuccess(
                context,
                l10n.courseUnarchivedSuccessToast,
              );
              _bloc.add(const ArchivedCoursesFeedbackCleared());
              return;
            }
            if ((state.actionErrorCode != null &&
                    state.actionErrorCode!.isNotEmpty) ||
                (state.actionError != null && state.actionError!.isNotEmpty)) {
              final resolvedError = CourseUiHelper.resolveArchiveErrorMessage(
                state.actionErrorCode,
                state.actionError,
                l10n,
              );
              if (resolvedError.isNotEmpty) {
                SnackBarUtils.showError(context, resolvedError);
              }
              _bloc.add(const ArchivedCoursesFeedbackCleared());
            }
          },
          builder: (context, state) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CoursesSearchHeader(
                  searchBarKey: const Key('archived_courses_search_bar'),
                  controller: _searchController,
                  hintText: l10n.archivedCoursesSearchHint,
                  onSearch: (q) => _bloc.add(ArchivedCoursesSearchChanged(q)),
                ),
                Expanded(child: _buildBody(context, state)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, ArchivedCoursesState state) {
    final l10n = context.l10n;

    if (state.courses.isEmpty &&
        (state.status == ArchivedCoursesStatus.initial ||
            state.status == ArchivedCoursesStatus.loading ||
            state.isSearching)) {
      return const CoursesGridSkeleton();
    }

    if (state.courses.isEmpty && state.status == ArchivedCoursesStatus.error) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: AppLayout.bottomShellClearance(context),
        ),
        child: EmptyStateIndicator(
          icon: AppIcons.statusError,
          title: l10n.coursesLoadErrorTitle,
          message: state.actionError ?? l10n.unexpectedError,
          actionText: l10n.retry,
          onAction: () =>
              _bloc.add(const ArchivedCoursesLoadRequested(forceRefresh: true)),
        ),
      );
    }

    if (state.courses.isEmpty) {
      final isSearchEmpty = state.searchQuery.trim().isNotEmpty;
      return AppRefreshIndicator(
        onRefresh: _handleRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(
            top: AppSpacing.xxl,
            bottom: AppLayout.bottomShellClearance(context),
          ),
          children: [
            EmptyStateIndicator(
              icon: isSearchEmpty ? AppIcons.search : AppIcons.archived,
              title: isSearchEmpty
                  ? l10n.coursesSearchEmptyTitle
                  : l10n.archivedEmptyTitle,
              message: isSearchEmpty
                  ? l10n.coursesSearchEmptyMessage
                  : l10n.archivedEmptyMessage,
            ),
          ],
        ),
      );
    }

    return AppRefreshIndicator(
      onRefresh: _handleRefresh,
      child: AdaptiveLayoutManager(
        mobileLayout: (_) => CoursesMobileLayout(
          courses: state.courses,
          mediaUrlResolver: _mediaUrlResolver,
          onCourseTap: _openCourseWorkspace,
          onUnarchiveCourse: _confirmUnarchiveCourse,
          busyCourseIds: state.unarchivingIds,
        ),
        tabletLayout: (_) => CoursesTabletLayout(
          courses: state.courses,
          mediaUrlResolver: _mediaUrlResolver,
          onCourseTap: _openCourseWorkspace,
          onUnarchiveCourse: _confirmUnarchiveCourse,
          busyCourseIds: state.unarchivingIds,
        ),
        desktopLayout: (_) => CoursesDesktopLayout(
          courses: state.courses,
          mediaUrlResolver: _mediaUrlResolver,
          onCourseTap: _openCourseWorkspace,
          onUnarchiveCourse: _confirmUnarchiveCourse,
          busyCourseIds: state.unarchivingIds,
        ),
      ),
    );
  }
}
