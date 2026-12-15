import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_announcement.dart';

enum AnnouncementsStatus { initial, loading, loaded, error }

class AnnouncementsState extends Equatable {
  final AnnouncementsStatus status;
  final List<CourseAnnouncement> announcements;
  final Set<String> expandedIds;
  final Set<String> loadingDetailIds;
  final Set<String> busyAnnouncementIds;
  final bool isRefreshing;
  final bool isSubmitting;
  final bool editorSuccess;
  final bool accessRevoked;
  final CourseAnnouncement? readyToEditAnnouncement;
  final DateTime? editTriggerTimestamp;
  final Map<String, List<String>> editorFieldErrors;
  final MediaInputErrorCode? editorMediaErrorCode;
  final String? actionMessage;
  final String? actionError;
  final DateTime? actionTimestamp;

  const AnnouncementsState({
    this.status = AnnouncementsStatus.initial,
    this.announcements = const [],
    this.expandedIds = const {},
    this.loadingDetailIds = const {},
    this.busyAnnouncementIds = const {},
    this.isRefreshing = false,
    this.isSubmitting = false,
    this.editorSuccess = false,
    this.accessRevoked = false,
    this.readyToEditAnnouncement,
    this.editTriggerTimestamp,
    this.editorFieldErrors = const {},
    this.editorMediaErrorCode,
    this.actionMessage,
    this.actionError,
    this.actionTimestamp,
  });

  bool get hasVisibleContent =>
      status == AnnouncementsStatus.loaded || announcements.isNotEmpty;

  String? firstEditorFieldError(String key) {
    final target = key.trim().toLowerCase();
    for (final entry in editorFieldErrors.entries) {
      if (entry.key.toLowerCase() == target && entry.value.isNotEmpty) {
        return entry.value.first;
      }
    }
    return null;
  }

  AnnouncementsState copyWith({
    AnnouncementsStatus? status,
    List<CourseAnnouncement>? announcements,
    Set<String>? expandedIds,
    Set<String>? loadingDetailIds,
    Set<String>? busyAnnouncementIds,
    bool? isRefreshing,
    bool? isSubmitting,
    bool? editorSuccess,
    bool? accessRevoked,
    FieldUpdate<CourseAnnouncement?>? readyToEditAnnouncement,
    FieldUpdate<DateTime?>? editTriggerTimestamp,
    Map<String, List<String>>? editorFieldErrors,
    FieldUpdate<MediaInputErrorCode?>? editorMediaErrorCode,
    FieldUpdate<String?>? actionMessage,
    FieldUpdate<String?>? actionError,
    FieldUpdate<DateTime?>? actionTimestamp,
  }) {
    return AnnouncementsState(
      status: status ?? this.status,
      announcements: announcements ?? this.announcements,
      expandedIds: expandedIds ?? this.expandedIds,
      loadingDetailIds: loadingDetailIds ?? this.loadingDetailIds,
      busyAnnouncementIds: busyAnnouncementIds ?? this.busyAnnouncementIds,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      editorSuccess: editorSuccess ?? this.editorSuccess,
      accessRevoked: accessRevoked ?? this.accessRevoked,
      readyToEditAnnouncement: readyToEditAnnouncement != null
          ? readyToEditAnnouncement.value
          : this.readyToEditAnnouncement,
      editTriggerTimestamp: editTriggerTimestamp != null
          ? editTriggerTimestamp.value
          : this.editTriggerTimestamp,
      editorFieldErrors: editorFieldErrors ?? this.editorFieldErrors,
      editorMediaErrorCode: editorMediaErrorCode != null
          ? editorMediaErrorCode.value
          : this.editorMediaErrorCode,
      actionMessage: actionMessage != null
          ? actionMessage.value
          : this.actionMessage,
      actionError: actionError != null ? actionError.value : this.actionError,
      actionTimestamp: actionTimestamp != null
          ? actionTimestamp.value
          : this.actionTimestamp,
    );
  }

  AnnouncementsState clearedFeedback() => copyWith(
    editorSuccess: false,
    editorFieldErrors: const {},
    editorMediaErrorCode: const FieldUpdate<MediaInputErrorCode?>(null),
    actionMessage: const FieldUpdate<String?>(null),
    actionError: const FieldUpdate<String?>(null),
    actionTimestamp: const FieldUpdate<DateTime?>(null),
  );

  @override
  List<Object?> get props => [
    status,
    announcements,
    expandedIds,
    loadingDetailIds,
    busyAnnouncementIds,
    isRefreshing,
    isSubmitting,
    editorSuccess,
    accessRevoked,
    readyToEditAnnouncement,
    editTriggerTimestamp,
    editorFieldErrors,
    editorMediaErrorCode,
    actionMessage,
    actionError,
    actionTimestamp,
  ];
}
