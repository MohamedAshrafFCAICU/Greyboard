import 'package:equatable/equatable.dart';

/// Lifecycle status matching backend `LiveSessionStatus`.
enum LiveSessionStatus {
  scheduled('Scheduled'),
  live('Live'),
  ended('Ended');

  final String wireValue;

  const LiveSessionStatus(this.wireValue);

  static LiveSessionStatus fromWire(Object? raw) {
    if (raw is int) {
      return switch (raw) {
        1 => LiveSessionStatus.live,
        2 => LiveSessionStatus.ended,
        _ => LiveSessionStatus.scheduled,
      };
    }
    final normalized = raw?.toString().trim().toLowerCase() ?? '';
    return switch (normalized) {
      'live' || '1' => LiveSessionStatus.live,
      'ended' || '2' => LiveSessionStatus.ended,
      _ => LiveSessionStatus.scheduled,
    };
  }
}

/// Violation categories matching backend `LiveSessionViolationType`.
enum LiveSessionViolationType {
  screenRecorderDetected('ScreenRecorderDetected'),
  watermarkTampered('WatermarkTampered'),
  virtualCameraDetected('VirtualCameraDetected'),
  screenCaptureAttempt('ScreenCaptureAttempt'),
  devToolsOpened('DevToolsOpened'),
  unauthorizedClient('UnauthorizedClient');

  final String wireValue;

  const LiveSessionViolationType(this.wireValue);

  static LiveSessionViolationType fromWire(Object? raw) {
    if (raw is int) {
      return switch (raw) {
        1 => LiveSessionViolationType.screenRecorderDetected,
        2 => LiveSessionViolationType.watermarkTampered,
        3 => LiveSessionViolationType.virtualCameraDetected,
        4 => LiveSessionViolationType.screenCaptureAttempt,
        5 => LiveSessionViolationType.devToolsOpened,
        6 => LiveSessionViolationType.unauthorizedClient,
        _ => LiveSessionViolationType.screenCaptureAttempt,
      };
    }
    final normalized = raw?.toString().trim().toLowerCase() ?? '';
    return switch (normalized) {
      'screenrecorderdetected' ||
      '1' => LiveSessionViolationType.screenRecorderDetected,
      'watermarktampered' || '2' => LiveSessionViolationType.watermarkTampered,
      'virtualcameradetected' ||
      '3' => LiveSessionViolationType.virtualCameraDetected,
      'devtoolopened' ||
      'devtoolsopened' ||
      '5' => LiveSessionViolationType.devToolsOpened,
      'unauthorizedclient' ||
      '6' => LiveSessionViolationType.unauthorizedClient,
      _ => LiveSessionViolationType.screenCaptureAttempt,
    };
  }
}

/// Pure-Dart domain entity representing safe Course Live Session metadata.
class CourseLiveSession extends Equatable {
  final String id;
  final String courseId;
  final String title;
  final String? description;
  final String roomName;
  final LiveSessionStatus status;
  final DateTime? scheduledAtUtc;
  final DateTime? startedAtUtc;
  final DateTime? endedAtUtc;
  final bool isStrictProtected;
  final bool enableWatermark;
  final bool allowStudentRecording;
  final int violationCount;
  final DateTime createdOnUtc;

  const CourseLiveSession({
    required this.id,
    required this.courseId,
    required this.title,
    this.description,
    required this.roomName,
    required this.status,
    this.scheduledAtUtc,
    this.startedAtUtc,
    this.endedAtUtc,
    required this.isStrictProtected,
    required this.enableWatermark,
    required this.allowStudentRecording,
    this.violationCount = 0,
    required this.createdOnUtc,
  });

  bool get isLive => status == LiveSessionStatus.live;
  bool get isScheduled => status == LiveSessionStatus.scheduled;
  bool get isEnded => status == LiveSessionStatus.ended;

  CourseLiveSession copyWith({
    String? id,
    String? courseId,
    String? title,
    String? description,
    String? roomName,
    LiveSessionStatus? status,
    DateTime? scheduledAtUtc,
    DateTime? startedAtUtc,
    DateTime? endedAtUtc,
    bool? isStrictProtected,
    bool? enableWatermark,
    bool? allowStudentRecording,
    int? violationCount,
    DateTime? createdOnUtc,
  }) {
    return CourseLiveSession(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      title: title ?? this.title,
      description: description ?? this.description,
      roomName: roomName ?? this.roomName,
      status: status ?? this.status,
      scheduledAtUtc: scheduledAtUtc ?? this.scheduledAtUtc,
      startedAtUtc: startedAtUtc ?? this.startedAtUtc,
      endedAtUtc: endedAtUtc ?? this.endedAtUtc,
      isStrictProtected: isStrictProtected ?? this.isStrictProtected,
      enableWatermark: enableWatermark ?? this.enableWatermark,
      allowStudentRecording:
          allowStudentRecording ?? this.allowStudentRecording,
      violationCount: violationCount ?? this.violationCount,
      createdOnUtc: createdOnUtc ?? this.createdOnUtc,
    );
  }

  @override
  List<Object?> get props => [
    id,
    courseId,
    title,
    description,
    roomName,
    status,
    scheduledAtUtc,
    startedAtUtc,
    endedAtUtc,
    isStrictProtected,
    enableWatermark,
    allowStudentRecording,
    violationCount,
    createdOnUtc,
  ];
}

/// Strictly Tier-1 RAM-only room credentials returned by `POST .../join`.
/// Never persisted to Hive or disk.
class JoinLiveSessionInfo extends Equatable {
  final String sessionId;
  final String title;
  final String jitsiDomain;
  final String roomName;
  final String? jwt;
  final bool isModerator;
  final String displayName;
  final String email;
  final String? studentIdInCourse;
  final bool isStrictProtected;
  final bool enableWatermark;
  final bool allowStudentRecording;
  final String watermarkText;

  const JoinLiveSessionInfo({
    required this.sessionId,
    required this.title,
    required this.jitsiDomain,
    required this.roomName,
    this.jwt,
    required this.isModerator,
    required this.displayName,
    required this.email,
    this.studentIdInCourse,
    required this.isStrictProtected,
    required this.enableWatermark,
    required this.allowStudentRecording,
    required this.watermarkText,
  });

  @override
  List<Object?> get props => [
    sessionId,
    title,
    jitsiDomain,
    roomName,
    jwt,
    isModerator,
    displayName,
    email,
    studentIdInCourse,
    isStrictProtected,
    enableWatermark,
    allowStudentRecording,
    watermarkText,
  ];
}

/// Strictly Tier-1 RAM-only security violation item returned to Instructors.
class LiveSessionViolation extends Equatable {
  final String id;
  final String liveSessionId;
  final String userId;
  final String userFullName;
  final String? studentIdInCourse;
  final LiveSessionViolationType violationType;
  final String details;
  final String clientPlatform;
  final DateTime occurredAtUtc;

  const LiveSessionViolation({
    required this.id,
    required this.liveSessionId,
    required this.userId,
    required this.userFullName,
    this.studentIdInCourse,
    required this.violationType,
    required this.details,
    required this.clientPlatform,
    required this.occurredAtUtc,
  });

  @override
  List<Object?> get props => [
    id,
    liveSessionId,
    userId,
    userFullName,
    studentIdInCourse,
    violationType,
    details,
    clientPlatform,
    occurredAtUtc,
  ];
}

class CreateLiveSessionInput extends Equatable {
  final String courseId;
  final String title;
  final String? description;
  final DateTime? scheduledAtUtc;
  final bool startImmediately;
  final bool isStrictProtected;
  final bool enableWatermark;

  const CreateLiveSessionInput({
    required this.courseId,
    required this.title,
    this.description,
    this.scheduledAtUtc,
    this.startImmediately = true,
    this.isStrictProtected = false,
    this.enableWatermark = true,
  });

  @override
  List<Object?> get props => [
    courseId,
    title,
    description,
    scheduledAtUtc,
    startImmediately,
    isStrictProtected,
    enableWatermark,
  ];
}

class ReportLiveSessionViolationInput extends Equatable {
  final String courseId;
  final String sessionId;
  final LiveSessionViolationType violationType;
  final String details;

  const ReportLiveSessionViolationInput({
    required this.courseId,
    required this.sessionId,
    required this.violationType,
    required this.details,
  });

  @override
  List<Object?> get props => [courseId, sessionId, violationType, details];
}
