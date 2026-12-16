import 'package:equatable/equatable.dart';

import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_workspace_tab.dart';

sealed class CourseWorkspaceEvent extends Equatable {
  const CourseWorkspaceEvent();

  @override
  List<Object?> get props => [];
}

class CourseWorkspaceLoadRequested extends CourseWorkspaceEvent {
  final bool forceRefresh;

  const CourseWorkspaceLoadRequested({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

class CourseWorkspaceTabSelected extends CourseWorkspaceEvent {
  final CourseWorkspaceTab tab;

  const CourseWorkspaceTabSelected(this.tab);

  @override
  List<Object?> get props => [tab];
}

class CourseWorkspaceLeaveRequested extends CourseWorkspaceEvent {
  const CourseWorkspaceLeaveRequested();
}

class CourseWorkspaceArchiveToggled extends CourseWorkspaceEvent {
  final bool archive;

  const CourseWorkspaceArchiveToggled({required this.archive});

  @override
  List<Object?> get props => [archive];
}

class CourseWorkspaceDetailUpdatedFromStream extends CourseWorkspaceEvent {
  final CourseDetail detail;

  const CourseWorkspaceDetailUpdatedFromStream(this.detail);

  @override
  List<Object?> get props => [detail];
}

class CourseWorkspaceRemovedFromStream extends CourseWorkspaceEvent {
  const CourseWorkspaceRemovedFromStream();
}

class CourseWorkspaceFeedbackCleared extends CourseWorkspaceEvent {
  const CourseWorkspaceFeedbackCleared();
}
