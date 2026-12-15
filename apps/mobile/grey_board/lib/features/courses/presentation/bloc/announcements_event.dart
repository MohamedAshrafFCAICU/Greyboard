import 'package:equatable/equatable.dart';

import '../../domain/entities/announcement_inputs.dart';
import '../../domain/entities/course_announcement.dart';

abstract class AnnouncementsEvent extends Equatable {
  const AnnouncementsEvent();

  @override
  List<Object?> get props => [];
}

class AnnouncementsLoadRequested extends AnnouncementsEvent {
  final bool forceRefresh;

  const AnnouncementsLoadRequested({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

class AnnouncementExpansionToggled extends AnnouncementsEvent {
  final String announcementId;

  const AnnouncementExpansionToggled(this.announcementId);

  @override
  List<Object?> get props => [announcementId];
}

class AnnouncementPrepareEditRequested extends AnnouncementsEvent {
  final String announcementId;

  const AnnouncementPrepareEditRequested(this.announcementId);

  @override
  List<Object?> get props => [announcementId];
}

class AnnouncementEditPromptConsumed extends AnnouncementsEvent {
  const AnnouncementEditPromptConsumed();
}

class AnnouncementCreateRequested extends AnnouncementsEvent {
  final CreateAnnouncementInput input;

  const AnnouncementCreateRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class AnnouncementUpdateRequested extends AnnouncementsEvent {
  final UpdateAnnouncementInput input;

  const AnnouncementUpdateRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class AnnouncementPinToggled extends AnnouncementsEvent {
  final CourseAnnouncement announcement;

  const AnnouncementPinToggled(this.announcement);

  @override
  List<Object?> get props => [announcement];
}

class AnnouncementDeleteRequested extends AnnouncementsEvent {
  final String announcementId;

  const AnnouncementDeleteRequested(this.announcementId);

  @override
  List<Object?> get props => [announcementId];
}

class AnnouncementsUpdatedFromStream extends AnnouncementsEvent {
  final List<CourseAnnouncement> items;

  const AnnouncementsUpdatedFromStream(this.items);

  @override
  List<Object?> get props => [items];
}

class AnnouncementsCourseRemovedFromStream extends AnnouncementsEvent {
  const AnnouncementsCourseRemovedFromStream();
}

class AnnouncementsFeedbackCleared extends AnnouncementsEvent {
  const AnnouncementsFeedbackCleared();
}
