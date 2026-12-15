import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/services/app_lifecycle_notifier.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../utils/attendance_ui_helper.dart';
import 'attendance_sheet_parts.dart';

/// Monochrome camera QR scanner embedded inside [AttendanceCheckInSheet].
class AttendanceQrScannerView extends StatefulWidget {
  final bool isSubmitting;
  final ValueChanged<String> onCodeDetected;
  final VoidCallback onSwitchToManual;
  final AppLifecycleNotifier? lifecycleNotifier;

  const AttendanceQrScannerView({
    super.key,
    required this.isSubmitting,
    required this.onCodeDetected,
    required this.onSwitchToManual,
    this.lifecycleNotifier,
  });

  static String? extractAttendanceCode(String? rawValue) =>
      AttendanceUiHelper.extractAttendanceCode(rawValue);

  @override
  State<AttendanceQrScannerView> createState() =>
      _AttendanceQrScannerViewState();
}

class _AttendanceQrScannerViewState extends State<AttendanceQrScannerView> {
  static const _cooldown = Duration(milliseconds: 2500);

  late final MobileScannerController _controller;
  String? _lastSubmittedCode;
  DateTime? _lastSubmittedAt;
  bool _showInvalidFormatHint = false;
  Timer? _formatHintTimer;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      formats: const [BarcodeFormat.qrCode],
      detectionSpeed: DetectionSpeed.normal,
    );
    widget.lifecycleNotifier?.stateNotifier.addListener(_onLifecycleChanged);
  }

  @override
  void dispose() {
    widget.lifecycleNotifier?.stateNotifier.removeListener(_onLifecycleChanged);
    _formatHintTimer?.cancel();
    unawaited(_controller.dispose());
    super.dispose();
  }

  void _onLifecycleChanged() {
    final notifier = widget.lifecycleNotifier;
    if (notifier == null || !mounted) return;
    if (notifier.isBackgrounded) {
      unawaited(_controller.stop());
    } else if (notifier.currentState == AppLifecycleState.resumed) {
      unawaited(_controller.start());
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (!mounted || widget.isSubmitting) return;
    final firstRaw = capture.barcodes
        .map((b) => b.rawValue?.trim() ?? '')
        .firstWhere((v) => v.isNotEmpty, orElse: () => '');
    if (firstRaw.isEmpty) return;

    final code = AttendanceQrScannerView.extractAttendanceCode(firstRaw);
    if (code == null) {
      _triggerFormatHint();
      return;
    }

    final now = DateTime.now();
    if (_lastSubmittedCode == code &&
        _lastSubmittedAt != null &&
        now.difference(_lastSubmittedAt!) < _cooldown) {
      return;
    }

    _lastSubmittedCode = code;
    _lastSubmittedAt = now;
    if (_showInvalidFormatHint) {
      _formatHintTimer?.cancel();
      setState(() => _showInvalidFormatHint = false);
    }
    unawaited(HapticFeedback.mediumImpact());
    widget.onCodeDetected(code);
  }

  void _triggerFormatHint() {
    _formatHintTimer?.cancel();
    if (!_showInvalidFormatHint) setState(() => _showInvalidFormatHint = true);
    _formatHintTimer = Timer(_cooldown, () {
      if (mounted && _showInvalidFormatHint) {
        setState(() => _showInvalidFormatHint = false);
      }
    });
  }

  Future<void> _toggleTorch() async {
    try {
      await _controller.toggleTorch();
    } on MobileScannerException {
      // Ignore unsupported torch hardware errors.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 248,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFF0A0A0A),
                border: Border.all(color: theme.colorScheme.outlineVariant),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MobileScanner(
                    key: const Key('attendance_mobile_scanner'),
                    controller: _controller,
                    useAppLifecycleState: widget.lifecycleNotifier == null,
                    onDetect: _onDetect,
                    errorBuilder: (ctx, err) => _buildFallbackCard(ctx, err),
                    overlayBuilder: (ctx, _) => _buildOverlay(ctx),
                  ),
                  if (widget.isSubmitting)
                    const ColoredBox(
                      color: Color(0x88000000),
                      child: Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Color(0xFFFFFFFF),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          _showInvalidFormatHint
              ? l10n.attendanceScannerInvalidQrFormat
              : l10n.attendanceScannerAlignHint,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: _showInvalidFormatHint
                ? theme.colorScheme.error
                : theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildOverlay(BuildContext context) {
    final l10n = context.l10n;
    return Stack(
      fit: StackFit.expand,
      children: [
        const Center(
          child: SizedBox(
            width: 176,
            height: 176,
            child: CustomPaint(painter: AttendanceScannerReticlePainter()),
          ),
        ),
        PositionedDirectional(
          top: AppSpacing.sm,
          end: AppSpacing.sm,
          child: ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (context, state, _) {
              final torch = state.torchState;
              if (!state.isInitialized ||
                  state.error != null ||
                  torch == TorchState.unavailable) {
                return const SizedBox.shrink();
              }
              final isOn = torch == TorchState.on;
              return Material(
                color: const Color(0x99000000),
                shape: const CircleBorder(),
                child: IconButton(
                  key: const Key('attendance_scanner_torch_btn'),
                  tooltip: isOn
                      ? l10n.attendanceScannerFlashOffTooltip
                      : l10n.attendanceScannerFlashOnTooltip,
                  icon: Icon(
                    isOn ? AppIcons.flashOn : AppIcons.flashOff,
                    color: const Color(0xFFFFFFFF),
                    size: 20,
                  ),
                  onPressed: widget.isSubmitting ? null : _toggleTorch,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFallbackCard(BuildContext context, MobileScannerException err) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDenied = err.errorCode == MobileScannerErrorCode.permissionDenied;

    return Container(
      key: const Key('attendance_scanner_fallback'),
      color: theme.colorScheme.surfaceContainerLow,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            AppIcons.camera,
            size: 28,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          Text(
            isDenied
                ? l10n.attendanceScannerPermissionDeniedTitle
                : l10n.attendanceScannerUnavailableTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            isDenied
                ? l10n.attendanceScannerPermissionDeniedBody
                : l10n.attendanceScannerUnavailableBody,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppActionButton(
            key: const Key('attendance_scanner_manual_fallback_btn'),
            label: l10n.attendanceScannerEnterCodeManuallyAction,
            variant: AppButtonVariant.outline,
            isFullWidth: false,
            onPressed: widget.onSwitchToManual,
          ),
        ],
      ),
    );
  }
}
