import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_live_session.dart';

class LiveSessionRoomRouteArgs {
  final CourseDetail? course;
  final CourseLiveSession? session;

  const LiveSessionRoomRouteArgs({this.course, this.session});
}
