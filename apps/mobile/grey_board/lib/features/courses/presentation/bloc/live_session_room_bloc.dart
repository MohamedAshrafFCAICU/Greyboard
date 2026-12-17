import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/services/live_media_permissions_service.dart';
import '../../../../core/services/window_security_service.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_live_session.dart';
import '../../domain/usecases/course_live_sessions_usecases.dart';
import '../utils/jitsi_room_controller.dart';
import 'live_session_room_event.dart';
import 'live_session_room_state.dart';

class LiveSessionRoomBlocParams {
  final String courseId;
  final String sessionId;
  final IJitsiRoomController? roomControllerOverride;

  const LiveSessionRoomBlocParams({
    required this.courseId,
    required this.sessionId,
    this.roomControllerOverride,
  });
}

class LiveSessionRoomBloc
    extends Bloc<LiveSessionRoomEvent, LiveSessionRoomState> {
  final String courseId;
  final String sessionId;
  final JoinLiveSessionUseCase joinLiveSessionUseCase;
  final ReportLiveSessionViolationUseCase reportViolationUseCase;
  final LiveMediaPermissionsService permissionsService;
  final WindowSecurityService windowSecurityService;
  final IJitsiRoomController roomController;

  StreamSubscription<bool>? _captureSub;
  bool _hasReportedCapture = false;
  int _connectSeq = 0;

  String get _securityToken => 'live_session:$sessionId';

  LiveSessionRoomBloc({
    required this.courseId,
    required this.sessionId,
    required this.joinLiveSessionUseCase,
    required this.reportViolationUseCase,
    required this.permissionsService,
    required this.windowSecurityService,
    required this.roomController,
  }) : super(LiveSessionRoomState(courseId: courseId, sessionId: sessionId)) {
    on<LiveSessionRoomStarted>(_onConnectRequested);
    on<LiveSessionRoomRetryRequested>(_onConnectRequested);
    on<LiveSessionRoomScreenCaptureDetected>(_onScreenCaptureDetected);
    on<LiveSessionRoomWebViewFailed>(_onWebViewFailed);
    on<LiveSessionRoomRemoteClosed>(_onRemoteClosed);
  }

  Future<void> _onConnectRequested(
    LiveSessionRoomEvent event,
    Emitter<LiveSessionRoomState> emit,
  ) async {
    final seq = ++_connectSeq;
    _hasReportedCapture = false;
    await _captureSub?.cancel();
    _captureSub = null;

    emit(
      state.copyWith(
        status: LiveSessionRoomStatus.connecting,
        errorCode: const FieldUpdate<String?>(null),
        errorMessage: const FieldUpdate<String?>(null),
      ),
    );

    final granted = await permissionsService
        .ensureCameraAndMicrophonePermissions();
    if (isClosed || seq != _connectSeq) return;
    if (!granted) {
      emit(state.copyWith(status: LiveSessionRoomStatus.permissionDenied));
      return;
    }

    final result = await joinLiveSessionUseCase(courseId, sessionId);
    if (isClosed || seq != _connectSeq) return;

    await result.fold(
      (failure) async {
        if (failure is CourseAccessRevokedFailure) {
          emit(
            state.copyWith(
              status: LiveSessionRoomStatus.error,
              accessRevoked: true,
              errorMessage: FieldUpdate<String?>(failure.message),
            ),
          );
          return;
        }
        final errorCode = failure is ServerFailure ? failure.errorCode : null;
        emit(
          state.copyWith(
            status: LiveSessionRoomStatus.error,
            errorCode: FieldUpdate<String?>(errorCode),
            errorMessage: FieldUpdate<String?>(failure.message),
          ),
        );
      },
      (info) async {
        final enforceProtection = info.isStrictProtected && !info.isModerator;
        if (enforceProtection) {
          await windowSecurityService.acquireSecureScreen(_securityToken);
          final capturedNow = await windowSecurityService.isScreenCaptured();
          if (isClosed || seq != _connectSeq) return;
          if (capturedNow) {
            await _triggerCaptureViolation(emit);
            return;
          }
          _captureSub = windowSecurityService.screenCaptureChanges.listen((
            captured,
          ) {
            if (captured && !isClosed) {
              add(const LiveSessionRoomScreenCaptureDetected());
            }
          });
        } else {
          await windowSecurityService.releaseSecureScreen(_securityToken);
        }

        await roomController.loadRoom(
          info,
          onReadyToClose: () {
            if (!isClosed) add(const LiveSessionRoomRemoteClosed());
          },
          onError: (msg) {
            if (!isClosed) add(LiveSessionRoomWebViewFailed(msg));
          },
        );
        if (isClosed || seq != _connectSeq) return;

        emit(
          state.copyWith(
            status: LiveSessionRoomStatus.active,
            joinInfo: FieldUpdate<JoinLiveSessionInfo?>(info),
            isSecureActive: enforceProtection,
          ),
        );
      },
    );
  }

  Future<void> _onScreenCaptureDetected(
    LiveSessionRoomScreenCaptureDetected event,
    Emitter<LiveSessionRoomState> emit,
  ) async {
    if (state.status == LiveSessionRoomStatus.blockedViolation) return;
    await _triggerCaptureViolation(emit);
  }

  Future<void> _triggerCaptureViolation(
    Emitter<LiveSessionRoomState> emit,
  ) async {
    await roomController.dispose();
    if (!_hasReportedCapture) {
      _hasReportedCapture = true;
      unawaited(
        reportViolationUseCase(
          ReportLiveSessionViolationInput(
            courseId: courseId,
            sessionId: sessionId,
            violationType: LiveSessionViolationType.screenCaptureAttempt,
            details: 'Native OS screen capture / mirroring detected during strict protected mobile session.',
          ),
        ),
      );
    }
    emit(state.copyWith(status: LiveSessionRoomStatus.blockedViolation));
  }

  Future<void> _onWebViewFailed(
    LiveSessionRoomWebViewFailed event,
    Emitter<LiveSessionRoomState> emit,
  ) async {
    if (state.status == LiveSessionRoomStatus.blockedViolation) return;
    emit(
      state.copyWith(
        status: LiveSessionRoomStatus.error,
        errorMessage: FieldUpdate<String?>(event.message),
      ),
    );
  }

  void _onRemoteClosed(
    LiveSessionRoomRemoteClosed event,
    Emitter<LiveSessionRoomState> emit,
  ) {
    emit(state.copyWith(status: LiveSessionRoomStatus.closed));
  }

  @override
  Future<void> close() async {
    await _captureSub?.cancel();
    _captureSub = null;
    await roomController.dispose();
    await windowSecurityService.releaseSecureScreen(_securityToken);
    return super.close();
  }
}
