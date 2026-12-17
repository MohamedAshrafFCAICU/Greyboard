import 'package:equatable/equatable.dart';

import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_live_session.dart';

enum LiveSessionRoomStatus {
  initial,
  connecting,
  permissionDenied,
  active,
  blockedViolation,
  error,
  closed,
}

class LiveSessionRoomState extends Equatable {
  final String courseId;
  final String sessionId;
  final LiveSessionRoomStatus status;
  final JoinLiveSessionInfo? joinInfo;
  final String? errorCode;
  final String? errorMessage;
  final bool isSecureActive;
  final bool accessRevoked;

  const LiveSessionRoomState({
    required this.courseId,
    required this.sessionId,
    this.status = LiveSessionRoomStatus.initial,
    this.joinInfo,
    this.errorCode,
    this.errorMessage,
    this.isSecureActive = false,
    this.accessRevoked = false,
  });

  LiveSessionRoomState copyWith({
    LiveSessionRoomStatus? status,
    FieldUpdate<JoinLiveSessionInfo?>? joinInfo,
    FieldUpdate<String?>? errorCode,
    FieldUpdate<String?>? errorMessage,
    bool? isSecureActive,
    bool? accessRevoked,
  }) {
    return LiveSessionRoomState(
      courseId: courseId,
      sessionId: sessionId,
      status: status ?? this.status,
      joinInfo: joinInfo != null ? joinInfo.value : this.joinInfo,
      errorCode: errorCode != null ? errorCode.value : this.errorCode,
      errorMessage: errorMessage != null
          ? errorMessage.value
          : this.errorMessage,
      isSecureActive: isSecureActive ?? this.isSecureActive,
      accessRevoked: accessRevoked ?? this.accessRevoked,
    );
  }

  @override
  List<Object?> get props => [
    courseId,
    sessionId,
    status,
    joinInfo,
    errorCode,
    errorMessage,
    isSecureActive,
    accessRevoked,
  ];
}
