import 'package:equatable/equatable.dart';

import '../../domain/entities/course_enums.dart';
import '../../domain/entities/course_member.dart';
import '../../domain/entities/course_people_inputs.dart';
import 'course_people_state.dart';

abstract class CoursePeopleEvent extends Equatable {
  const CoursePeopleEvent();

  @override
  List<Object?> get props => const [];
}

class CoursePeopleLoadRequested extends CoursePeopleEvent {
  final bool allowWaitlist;
  final bool forceRefresh;

  const CoursePeopleLoadRequested({
    required this.allowWaitlist,
    this.forceRefresh = false,
  });

  @override
  List<Object?> get props => [allowWaitlist, forceRefresh];
}

class CoursePeopleAllowWaitlistSynced extends CoursePeopleEvent {
  final bool allowWaitlist;

  const CoursePeopleAllowWaitlistSynced(this.allowWaitlist);

  @override
  List<Object?> get props => [allowWaitlist];
}

class CoursePeopleSearchChanged extends CoursePeopleEvent {
  final String query;

  const CoursePeopleSearchChanged(this.query);

  @override
  List<Object?> get props => [query];
}

class CoursePeopleSegmentChanged extends CoursePeopleEvent {
  final CoursePeopleSegment segment;

  const CoursePeopleSegmentChanged(this.segment);

  @override
  List<Object?> get props => [segment];
}

class CoursePeopleInstructorsSectionToggled extends CoursePeopleEvent {
  const CoursePeopleInstructorsSectionToggled();
}

class CoursePeopleStudentsSectionToggled extends CoursePeopleEvent {
  const CoursePeopleStudentsSectionToggled();
}

class CoursePeopleSelectionModeToggled extends CoursePeopleEvent {
  final bool? enabled;

  const CoursePeopleSelectionModeToggled({this.enabled});

  @override
  List<Object?> get props => [enabled];
}

class CoursePeopleRequestSelectionToggled extends CoursePeopleEvent {
  final String userId;

  const CoursePeopleRequestSelectionToggled(this.userId);

  @override
  List<Object?> get props => [userId];
}

class CoursePeopleSelectAllRequestsToggled extends CoursePeopleEvent {
  const CoursePeopleSelectAllRequestsToggled();
}

class CoursePeopleRespondRequested extends CoursePeopleEvent {
  final WaitingListRequest request;
  final EnrollmentResponseChoice response;
  final StudentIdGenerationType? idGenType;

  const CoursePeopleRespondRequested({
    required this.request,
    required this.response,
    this.idGenType,
  });

  @override
  List<Object?> get props => [request, response, idGenType];
}

class CoursePeopleBulkRespondRequested extends CoursePeopleEvent {
  final EnrollmentResponseChoice response;

  const CoursePeopleBulkRespondRequested(this.response);

  @override
  List<Object?> get props => [response];
}

class CoursePeopleManageRequested extends CoursePeopleEvent {
  final CourseMember member;
  final CoursePeopleAction action;

  const CoursePeopleManageRequested({
    required this.member,
    required this.action,
  });

  @override
  List<Object?> get props => [member, action];
}

class CoursePeopleResetDeviceRequested extends CoursePeopleEvent {
  final CourseMember member;

  const CoursePeopleResetDeviceRequested(this.member);

  @override
  List<Object?> get props => [member];
}

class CoursePeopleUpdatedFromStream extends CoursePeopleEvent {
  final CoursePeopleSnapshot snapshot;

  const CoursePeopleUpdatedFromStream(this.snapshot);

  @override
  List<Object?> get props => [snapshot];
}

class CoursePeopleRemovedFromStream extends CoursePeopleEvent {
  const CoursePeopleRemovedFromStream();
}

class CoursePeopleFeedbackCleared extends CoursePeopleEvent {
  const CoursePeopleFeedbackCleared();
}
