import 'package:equatable/equatable.dart';

abstract class LiveSessionRoomEvent extends Equatable {
  const LiveSessionRoomEvent();

  @override
  List<Object?> get props => const [];
}

class LiveSessionRoomStarted extends LiveSessionRoomEvent {
  const LiveSessionRoomStarted();
}

class LiveSessionRoomRetryRequested extends LiveSessionRoomEvent {
  const LiveSessionRoomRetryRequested();
}

class LiveSessionRoomScreenCaptureDetected extends LiveSessionRoomEvent {
  const LiveSessionRoomScreenCaptureDetected();
}

class LiveSessionRoomWebViewFailed extends LiveSessionRoomEvent {
  final String message;

  const LiveSessionRoomWebViewFailed(this.message);

  @override
  List<Object?> get props => [message];
}

class LiveSessionRoomRemoteClosed extends LiveSessionRoomEvent {
  const LiveSessionRoomRemoteClosed();
}
