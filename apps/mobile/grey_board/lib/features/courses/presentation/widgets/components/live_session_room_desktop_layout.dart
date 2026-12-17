import 'package:material_ui/material_ui.dart';

import '../../bloc/live_session_room_state.dart';
import '../../utils/jitsi_room_controller.dart';
import '../live_session_room_stage.dart';

class LiveSessionRoomDesktopLayout extends StatelessWidget {
  final LiveSessionRoomState state;
  final IJitsiRoomController roomController;
  final VoidCallback onRetry;
  final VoidCallback onExit;

  const LiveSessionRoomDesktopLayout({
    super.key,
    required this.state,
    required this.roomController,
    required this.onRetry,
    required this.onExit,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: true,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: LiveSessionRoomStage(
            state: state,
            roomController: roomController,
            onRetry: onRetry,
            onExit: onExit,
          ),
        ),
      ),
    );
  }
}
