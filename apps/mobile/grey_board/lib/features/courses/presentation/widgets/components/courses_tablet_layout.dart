import 'package:material_ui/material_ui.dart';

import '../../../../../core/layout_manager/app_layout.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/media_url_resolver.dart';
import '../../../../../core/widgets/app_responsive_grid.dart';
import '../../../domain/entities/course_enums.dart';
import '../../../domain/entities/course_summary.dart';
import '../course_card.dart';

/// Tablet (`600px–1023px`) layout: 2-column responsive grid with natural card heights.
class CoursesTabletLayout extends StatelessWidget {
  final List<CourseSummary> courses;
  final ValueChanged<CourseSummary> onCourseTap;
  final MediaUrlResolver? mediaUrlResolver;
  final ValueChanged<CourseSummary>? onUnarchiveCourse;
  final Set<String> busyCourseIds;

  const CoursesTabletLayout({
    super.key,
    required this.courses,
    required this.onCourseTap,
    this.mediaUrlResolver,
    this.onUnarchiveCourse,
    this.busyCourseIds = const {},
  });

  @override
  Widget build(BuildContext context) {
    return AppResponsiveGridBuilder(
      itemCount: courses.length,
      crossAxisCount: 2,
      crossAxisSpacing: AppSpacing.md,
      mainAxisSpacing: AppSpacing.md,
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppLayout.bottomShellClearance(context),
      ),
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
