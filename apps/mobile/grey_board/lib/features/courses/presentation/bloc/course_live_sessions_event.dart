import 'package:equatable/equatable.dart';

import '../../domain/entities/course_live_session.dart';

abstract class CourseLiveSessionsEvent extends Equatable {
  const CourseLiveSessionsEvent();

  @override
  List<Object?> get props => const [];
}

class CourseLiveSessionsLoadRequested extends CourseLiveSessionsEvent {
  final bool forceRefresh;

  const CourseLiveSessionsLoadRequested({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

class CourseLiveSessionCreateSubmitted extends CourseLiveSessionsEvent {
  final CreateLiveSessionInput input;

  const CourseLiveSessionCreateSubmitted(this.input);

  @override
  List<Object?> get props => [input];
}

class CourseLiveSessionStartRequested extends CourseLiveSessionsEvent {
  final String sessionId;

  const CourseLiveSessionStartRequested(this.sessionId);

  @override
  List<Object?> get props => [sessionId];
}

class CourseLiveSessionEndRequested extends CourseLiveSessionsEvent {
  final String sessionId;

  const CourseLiveSessionEndRequested(this.sessionId);

  @override
  List<Object?> get props => [sessionId];
}

class CourseLiveSessionDeleteRequested extends CourseLiveSessionsEvent {
  final String sessionId;

  const CourseLiveSessionDeleteRequested(this.sessionId);

  @override
  List<Object?> get props => [sessionId];
}

class CourseLiveSessionViolationsRequested extends CourseLiveSessionsEvent {
  final String sessionId;
  final bool forceRefresh;

  const CourseLiveSessionViolationsRequested(
    this.sessionId, {
    this.forceRefresh = false,
  });

  @override
  List<Object?> get props => [sessionId, forceRefresh];
}

class CourseLiveSessionsCacheUpdated extends CourseLiveSessionsEvent {
  final List<CourseLiveSession> sessions;

  const CourseLiveSessionsCacheUpdated(this.sessions);

  @override
  List<Object?> get props => [sessions];
}

class CourseLiveSessionsAccessRevokedDetected extends CourseLiveSessionsEvent {
  const CourseLiveSessionsAccessRevokedDetected();
}

class CourseLiveSessionsFeedbackCleared extends CourseLiveSessionsEvent {
  const CourseLiveSessionsFeedbackCleared();
}
