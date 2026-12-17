import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/shell/feature_sub_screen_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_live_session.dart';
import '../../domain/entities/course_workspace_tab.dart';
import '../bloc/live_session_room_bloc.dart';
import '../bloc/live_session_room_event.dart';
import '../bloc/live_session_room_state.dart';
import '../utils/jitsi_room_controller.dart';
import '../widgets/components/live_session_room_desktop_layout.dart';
import '../widgets/components/live_session_room_mobile_layout.dart';
import '../widgets/components/live_session_room_tablet_layout.dart';

/// Full-screen edge-to-edge dark Course Live Session classroom hosting Jitsi,
/// `FLAG_SECURE`, iOS capture detection, and moving subtle student watermark.
class LiveSessionRoomScreen extends StatefulWidget {
  final String courseId;
  final String sessionId;
  final CourseDetail? initialCourse;
  final CourseLiveSession? initialSession;
  final LiveSessionRoomBloc? bloc;
  final IJitsiRoomController? roomController;

  const LiveSessionRoomScreen({
    super.key,
    required this.courseId,
    required this.sessionId,
    this.initialCourse,
    this.initialSession,
    this.bloc,
    this.roomController,
  });

  @override
  State<LiveSessionRoomScreen> createState() => _LiveSessionRoomScreenState();
}

class _LiveSessionRoomScreenState extends State<LiveSessionRoomScreen> {
  late final LiveSessionRoomBloc _bloc;
  late final bool _ownsBloc;
  bool _exited = false;
  bool _isFilmStripToggled = false;
  bool _isTileViewToggled = false;

  @override
  void initState() {
    super.initState();
    _ownsBloc = widget.bloc == null;
    _bloc =
        widget.bloc ??
        sl<LiveSessionRoomBloc>(
          param1: LiveSessionRoomBlocParams(
            courseId: widget.courseId,
            sessionId: widget.sessionId,
            roomControllerOverride: widget.roomController,
          ),
        );
    _bloc.add(const LiveSessionRoomStarted());
  }

  @override
  void dispose() {
    if (_ownsBloc) {
      unawaited(_bloc.close());
    }
    super.dispose();
  }

  void _exitRoom() {
    if (_exited || !mounted) return;
    _exited = true;
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    } else if (GoRouter.maybeOf(context) != null) {
      context.go(
        AppRouter.courseDetailLocation(
          widget.courseId,
          tab: CourseWorkspaceTab.liveSessions,
        ),
      );
    }
  }

  Future<void> _handleExitAttempt(LiveSessionRoomState state) async {
    if (state.status != LiveSessionRoomStatus.active) {
      _exitRoom();
      return;
    }

    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.liveSessionLeaveConfirmTitle,
      message: l10n.liveSessionLeaveConfirmMessage,
      confirmLabel: l10n.liveSessionLeaveConfirmAction,
      cancelLabel: l10n.cancel,
      isDestructive: true,
      icon: AppIcons.leaveCourse,
    );
    if (!confirmed || !mounted) return;
    _exitRoom();
  }

  void _handleToggleFilmStrip() {
    unawaited(_bloc.roomController.toggleFilmStrip());
    setState(() => _isFilmStripToggled = !_isFilmStripToggled);
  }

  void _handleToggleTileView() {
    unawaited(_bloc.roomController.toggleTileView());
    setState(() => _isTileViewToggled = !_isTileViewToggled);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocConsumer<LiveSessionRoomBloc, LiveSessionRoomState>(
      bloc: _bloc,
      listenWhen: (prev, curr) =>
          prev.accessRevoked != curr.accessRevoked ||
          prev.status != curr.status,
      listener: (context, state) {
        if (ModalRoute.of(context)?.isCurrent != true) return;
        if (state.accessRevoked) {
          SnackBarUtils.showError(context, l10n.courseAccessRevokedToast);
          if (GoRouter.maybeOf(context) != null) {
            context.go(AppRouter.coursesPath);
          } else {
            _exitRoom();
          }
          return;
        }
        if (state.status == LiveSessionRoomStatus.closed) {
          _exitRoom();
        }
      },
      builder: (context, state) {
        final canPop = state.status != LiveSessionRoomStatus.active;
        final title =
            state.joinInfo?.title ??
            widget.initialSession?.title ??
            l10n.courseTabLiveSessions;
        final isActive = state.status == LiveSessionRoomStatus.active;
        final isStrictProtected = state.joinInfo?.isStrictProtected ?? false;

        return PopScope(
          canPop: canPop,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              unawaited(_handleExitAttempt(state));
            }
          },
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light,
            child: FeatureSubScreenShell(
              showAppBar: false,
              isStandalone: true,
              enableScroll: false,
              showUtilityActions: false,
              body: ColoredBox(
                key: const Key('live_session_dark_canvas'),
                color: const Color(0xFF09090B),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _RoomTopBar(
                      title: title,
                      isActive: isActive,
                      isStrictProtected: isStrictProtected,
                      isSecureActive: state.isSecureActive,
                      isFilmStripToggled: _isFilmStripToggled,
                      isTileViewToggled: _isTileViewToggled,
                      onBack: () => unawaited(_handleExitAttempt(state)),
                      onToggleFilmStrip: _handleToggleFilmStrip,
                      onToggleTileView: _handleToggleTileView,
                    ),
                    Expanded(
                      child: AdaptiveLayoutManager(
                        mobileLayout: (_) => LiveSessionRoomMobileLayout(
                          state: state,
                          roomController: _bloc.roomController,
                          onRetry: () =>
                              _bloc.add(const LiveSessionRoomRetryRequested()),
                          onExit: _exitRoom,
                        ),
                        tabletLayout: (_) => LiveSessionRoomTabletLayout(
                          state: state,
                          roomController: _bloc.roomController,
                          onRetry: () =>
                              _bloc.add(const LiveSessionRoomRetryRequested()),
                          onExit: _exitRoom,
                        ),
                        desktopLayout: (_) => LiveSessionRoomDesktopLayout(
                          state: state,
                          roomController: _bloc.roomController,
                          onRetry: () =>
                              _bloc.add(const LiveSessionRoomRetryRequested()),
                          onExit: _exitRoom,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RoomTopBar extends StatelessWidget {
  final String title;
  final bool isActive;
  final bool isStrictProtected;
  final bool isSecureActive;
  final bool isFilmStripToggled;
  final bool isTileViewToggled;
  final VoidCallback onBack;
  final VoidCallback onToggleFilmStrip;
  final VoidCallback onToggleTileView;

  const _RoomTopBar({
    required this.title,
    required this.isActive,
    required this.isStrictProtected,
    required this.isSecureActive,
    required this.isFilmStripToggled,
    required this.isTileViewToggled,
    required this.onBack,
    required this.onToggleFilmStrip,
    required this.onToggleTileView,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF09090B),
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 48,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(4, 0, 8, 0),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(
                    AppIcons.arrowBack,
                    color: Color(0xFFFAFAFA),
                    size: 20,
                  ),
                  tooltip: l10n.backButtonTooltip,
                  onPressed: onBack,
                ),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: const Color(0xFFFAFAFA),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (isStrictProtected)
                  Tooltip(
                    message: l10n.liveSessionStrictProtectedBadge,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(
                        isSecureActive ? AppIcons.shield : AppIcons.lock,
                        key: const Key('live_session_protection_indicator'),
                        size: 16,
                        color: const Color(0xFFA1A1AA),
                      ),
                    ),
                  ),
                if (isActive) ...[
                  _TopBarActionButton(
                    buttonKey: const Key('live_session_toggle_strip_button'),
                    icon: isFilmStripToggled
                        ? AppIcons.participantsStripOff
                        : AppIcons.participantsStrip,
                    tooltip: l10n.liveSessionToggleParticipantsStripTooltip,
                    isSelected: isFilmStripToggled,
                    onPressed: onToggleFilmStrip,
                  ),
                  const SizedBox(width: 2),
                  _TopBarActionButton(
                    buttonKey: const Key('live_session_toggle_tileview_button'),
                    icon: AppIcons.tileView,
                    tooltip: l10n.liveSessionToggleTileViewTooltip,
                    isSelected: isTileViewToggled,
                    onPressed: onToggleTileView,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBarActionButton extends StatelessWidget {
  final Key buttonKey;
  final IconData icon;
  final String tooltip;
  final bool isSelected;
  final VoidCallback onPressed;

  const _TopBarActionButton({
    required this.buttonKey,
    required this.icon,
    required this.tooltip,
    required this.isSelected,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: buttonKey,
      tooltip: tooltip,
      onPressed: onPressed,
      constraints: const BoxConstraints.tightFor(width: 38, height: 38),
      padding: EdgeInsets.zero,
      style: IconButton.styleFrom(
        backgroundColor: isSelected
            ? const Color(0xFF27272A)
            : Colors.transparent,
        foregroundColor: isSelected
            ? const Color(0xFFFAFAFA)
            : const Color(0xFFA1A1AA),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: Icon(icon, size: 19),
    );
  }
}
