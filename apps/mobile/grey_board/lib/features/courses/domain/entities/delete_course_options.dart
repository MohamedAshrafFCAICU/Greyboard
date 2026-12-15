import 'package:equatable/equatable.dart';

/// Pure-Dart selective course/data deletion options matching
/// `DeleteCourseOptionsRequest` on `DELETE /api/course/{id}`.
class DeleteCourseOptions extends Equatable {
  final bool deleteCourse;
  final bool deleteAnnouncements;
  final bool deleteClasswork;
  final bool deleteContent;
  final bool deletePeople;
  final bool deleteCalendar;
  final bool deleteGrades;
  final bool deleteAttendance;

  const DeleteCourseOptions({
    this.deleteCourse = false,
    this.deleteAnnouncements = false,
    this.deleteClasswork = false,
    this.deleteContent = false,
    this.deletePeople = false,
    this.deleteCalendar = false,
    this.deleteGrades = false,
    this.deleteAttendance = false,
  });

  bool get hasAnyDataSelection =>
      deleteAnnouncements ||
      deleteClasswork ||
      deleteContent ||
      deletePeople ||
      deleteCalendar ||
      deleteGrades ||
      deleteAttendance;

  bool get hasAnySelection => deleteCourse || hasAnyDataSelection;

  bool get areAllDataSectionsSelected =>
      deleteAnnouncements &&
      deleteClasswork &&
      deleteContent &&
      deletePeople &&
      deleteCalendar &&
      deleteGrades &&
      deleteAttendance;

  DeleteCourseOptions copyWith({
    bool? deleteCourse,
    bool? deleteAnnouncements,
    bool? deleteClasswork,
    bool? deleteContent,
    bool? deletePeople,
    bool? deleteCalendar,
    bool? deleteGrades,
    bool? deleteAttendance,
  }) {
    return DeleteCourseOptions(
      deleteCourse: deleteCourse ?? this.deleteCourse,
      deleteAnnouncements: deleteAnnouncements ?? this.deleteAnnouncements,
      deleteClasswork: deleteClasswork ?? this.deleteClasswork,
      deleteContent: deleteContent ?? this.deleteContent,
      deletePeople: deletePeople ?? this.deletePeople,
      deleteCalendar: deleteCalendar ?? this.deleteCalendar,
      deleteGrades: deleteGrades ?? this.deleteGrades,
      deleteAttendance: deleteAttendance ?? this.deleteAttendance,
    );
  }

  DeleteCourseOptions withAllDataSections(bool selected) {
    return copyWith(
      deleteAnnouncements: selected,
      deleteClasswork: selected,
      deleteContent: selected,
      deletePeople: selected,
      deleteCalendar: selected,
      deleteGrades: selected,
      deleteAttendance: selected,
    );
  }

  Map<String, dynamic> toQueryParameters() => <String, dynamic>{
    'deleteCourse': deleteCourse,
    'deleteAnnouncements': deleteAnnouncements,
    'deleteClasswork': deleteClasswork,
    'deleteContent': deleteContent,
    'deletePeople': deletePeople,
    'deleteCalendar': deleteCalendar,
    'deleteGrades': deleteGrades,
    'deleteAttendance': deleteAttendance,
  };

  @override
  List<Object?> get props => [
    deleteCourse,
    deleteAnnouncements,
    deleteClasswork,
    deleteContent,
    deletePeople,
    deleteCalendar,
    deleteGrades,
    deleteAttendance,
  ];
}

/// Outcome returned by `DELETE /api/course/{id}`.
class DeleteCourseResult extends Equatable {
  final bool courseDeleted;

  const DeleteCourseResult({required this.courseDeleted});

  @override
  List<Object?> get props => [courseDeleted];
}
