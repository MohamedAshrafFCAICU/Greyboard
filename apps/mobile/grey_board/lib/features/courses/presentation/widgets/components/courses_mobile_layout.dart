import 'package:material_ui/material_ui.dart';

import '../../../../../core/layout_manager/app_layout.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/media_url_resolver.dart';
import '../../../domain/entities/course_enums.dart';
import '../../../domain/entities/course_summary.dart';
import '../course_card.dart';

/// Mobile (`< 600px`) layout: 1 full-width [CourseCard] per row.
class CoursesMobileLayout extends StatelessWidget {
  final List<CourseSummary> courses;
  final ValueChanged<CourseSummary> onCourseTap;
  final MediaUrlResolver? mediaUrlResolver;
  final ValueChanged<CourseSummary>? onUnarchiveCourse;
  final Set<String> busyCourseIds;

  const CoursesMobileLayout({
    super.key,
    required this.courses,
    required this.onCourseTap,
    this.mediaUrlResolver,
    this.onUnarchiveCourse,
    this.busyCourseIds = const {},
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppLayout.bottomShellClearance(context),
      ),
      itemCount: courses.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        final course = courses[index];
        return CourseCard(
          course: course,
          mediaUrlResolver: mediaUrlResolver,
          onTap: () => onCourseTap(course),
          isBusy: busyCourseIds.contains(course.courseId),
          onUnarchive:
              onUnarchiveCourse != null &&
                  course.isArchived &&
                  course.userRole == CourseUserRole.creator
              ? () => onUnarchiveCourse!(course)
              : null,
        );
      },
    );
  }
}
