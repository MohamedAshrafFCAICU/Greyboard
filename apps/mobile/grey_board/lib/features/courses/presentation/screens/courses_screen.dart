import 'dart:async';

import 'package:flutter/services.dart';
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
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_modal_bottom_sheet.dart';
import '../../../../core/widgets/app_refresh_indicator.dart';
import '../../../../core/widgets/app_search_bar.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../domain/entities/course_summary.dart';
import '../bloc/courses_bloc.dart';
import '../bloc/courses_event.dart';
import '../bloc/courses_state.dart';
import '../bloc/create_course_cubit.dart';
import '../bloc/join_course_bloc.dart';
import '../widgets/components/courses_desktop_layout.dart';
import '../widgets/components/courses_mobile_layout.dart';
import '../widgets/components/courses_tablet_layout.dart';
import '../widgets/course_created_dialog.dart';
import '../widgets/course_skeleton.dart';
import '../widgets/create_course_sheet.dart';
import '../widgets/join_course_dialogs.dart';
import '../widgets/join_course_sheet.dart';

/// Active Courses dashboard inside [MainAppShell].
class CoursesScreen extends StatefulWidget {
  final CoursesBloc? bloc;
  final CoverImagePickerCallback? pickCoverImage;
  final CreateCourseCubit? createCourseCubit;
  final JoinCourseBloc? joinCourseBloc;

  const CoursesScreen({
    super.key,
    this.bloc,
    this.pickCoverImage,
    this.createCourseCubit,
    this.joinCourseBloc,
  });

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  late final CoursesBloc _bloc;
  late final bool _ownsBloc;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.bloc != null) {
      _bloc = widget.bloc!;
      _ownsBloc = false;
    } else {
      CoursesBloc? existing;
      try {
        existing = context.read<CoursesBloc>();
      } catch (_) {
        existing = null;
      }
      if (existing != null) {
        _bloc = existing;
        _ownsBloc = false;
      } else {
        _bloc = sl<CoursesBloc>();
        _ownsBloc = true;
      }
    }
    _bloc.add(const CoursesLoadRequested());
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
    _bloc.add(const CoursesLoadRequested(forceRefresh: true));
    await _bloc.stream.firstWhere(
      (s) => !s.isRefreshing && s.status != CoursesStatus.loading,
    );
  }

  void _openCourseWorkspace(CourseSummary course) {
    FocusManager.instance.primaryFocus?.unfocus();
    context.push(AppRouter.courseDetailLocation(course.courseId));
  }

  Future<void> _openCourseActionsChooser() async {
    FocusManager.instance.primaryFocus?.unfocus();
    unawaited(HapticFeedback.lightImpact());
    if (!mounted) return;

    final action = await showAppModalBottomSheet<String>(
      context: context,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final l10n = sheetCtx.l10n;
        return AppBottomSheetSurface(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.xs,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    l10n.courseActionsSheetTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const Divider(height: 1),
              _ChooserActionTile(
                key: const Key('courses_action_create'),
                icon: AppIcons.add,
                title: l10n.createCourseAction,
                subtitle: l10n.createCourseSubtitle,
                onTap: () => Navigator.of(sheetCtx).pop('create'),
              ),
              const Divider(height: 1, indent: 68),
              _ChooserActionTile(
                key: const Key('courses_action_join'),
                icon: AppIcons.joinByCode,
                title: l10n.joinCourseAction,
                subtitle: l10n.joinCourseSubtitle,
                onTap: () => Navigator.of(sheetCtx).pop('join'),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        );
      },
    );

    if (!mounted || action == null) return;
    if (action == 'create') {
      await _openCreateCourseFlow();
    } else if (action == 'join') {
      await _openJoinCourseFlow();
    }
  }

  Future<void> _openCreateCourseFlow() async {
    final result = await CreateCourseSheet.show(
      context,
      pickCoverImage: widget.pickCoverImage,
      cubit: widget.createCourseCubit,
    );
    if (!mounted || result == null) return;

    _bloc.add(const CoursesLoadRequested(forceRefresh: true));
    final goToCourse = await CourseCreatedDialog.show(context, result: result);
    if (goToCourse && mounted) {
      context.push(AppRouter.courseDetailLocation(result.courseId));
    }
  }

  Future<void> _openJoinCourseFlow() async {
    final result = await JoinCourseSheet.show(
      context,
      bloc: widget.joinCourseBloc,
    );
    if (!mounted || result == null) return;

    if (result.isWaitlisted) {
      await showWaitlistConfirmationDialog(
        context,
        courseName: result.courseName,
      );
      return;
    }

    _bloc.add(const CoursesLoadRequested(forceRefresh: true));
    SnackBarUtils.showSuccess(
      context,
      context.l10n.joinedCourseSuccessToast(result.courseName),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDesktop = MediaQuery.sizeOf(context).width >= 1024;
    final horizontalPad = MediaQuery.sizeOf(context).width < 600
        ? AppSpacing.md
        : AppSpacing.lg;

    return FeatureSubScreenShell(
      isStandalone: false,
      body: BlocProvider<CoursesBloc>.value(
        value: _bloc,
        child: BlocConsumer<CoursesBloc, CoursesState>(
          listenWhen: (prev, curr) =>
              prev.actionTimestamp != curr.actionTimestamp &&
              curr.actionTimestamp != null,
          listener: (context, state) {
            if (ModalRoute.of(context)?.isCurrent != true) return;
            if (state.actionError != null && state.actionError!.isNotEmpty) {
              SnackBarUtils.showError(context, state.actionError!);
              _bloc.add(const CoursesFeedbackCleared());
            }
          },
          builder: (context, state) {
            final searchRow = Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                horizontalPad,
                AppSpacing.sm,
                horizontalPad,
                AppSpacing.sm,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: AppSearchBar(
                      key: const Key('courses_search_bar'),
                      controller: _searchController,
                      hintText: l10n.coursesSearchHint,
                      onSearch: (q) => _bloc.add(CoursesSearchChanged(q)),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Tooltip(
                    message: l10n.coursesAddTooltip,
                    child: SizedBox(
                      width: 52,
                      height: 52,
                      child: Material(
                        color: theme.colorScheme.primary,
                        borderRadius: BorderRadius.circular(14.0),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          key: const Key('courses_add_action_button'),
                          onTap: _openCourseActionsChooser,
                          child: Center(
                            child: Icon(
                              AppIcons.add,
                              size: 24,
                              color: theme.colorScheme.onPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );

            final headerBar = isDesktop
                ? Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: searchRow,
                    ),
                  )
                : searchRow;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                headerBar,
                Expanded(child: _buildBody(context, state)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, CoursesState state) {
    final l10n = context.l10n;

    if (!state.hasCourses &&
        (state.status == CoursesStatus.initial ||
            state.status == CoursesStatus.loading ||
            state.isSearching)) {
      return const CoursesGridSkeleton();
    }

    if (!state.hasCourses && state.status == CoursesStatus.error) {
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
              _bloc.add(const CoursesLoadRequested(forceRefresh: true)),
        ),
      );
    }

    if (!state.hasCourses) {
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
              icon: isSearchEmpty ? AppIcons.search : AppIcons.courses,
              title: isSearchEmpty
                  ? l10n.coursesSearchEmptyTitle
                  : l10n.coursesEmptyTitle,
              message: isSearchEmpty
                  ? l10n.coursesSearchEmptyMessage
                  : l10n.coursesEmptyMessage,
              actionText: isSearchEmpty ? null : l10n.joinCourseAction,
              onAction: isSearchEmpty ? null : _openJoinCourseFlow,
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
          onCourseTap: _openCourseWorkspace,
        ),
        tabletLayout: (_) => CoursesTabletLayout(
          courses: state.courses,
          onCourseTap: _openCourseWorkspace,
        ),
        desktopLayout: (_) => CoursesDesktopLayout(
          courses: state.courses,
          onCourseTap: _openCourseWorkspace,
        ),
      ),
    );
  }
}

class _ChooserActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ChooserActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: isDark ? 0.55 : 0.75,
                ),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 19, color: theme.colorScheme.onSurface),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(
              AppIcons.chevronForward,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
