import 'dart:async';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../domain/entities/course_attendance.dart';
import '../utils/attendance_ui_helper.dart';

/// Displays the active Tier-1 generated QR code with an always-white quiet zone
/// (`#FFFFFF` / `#000000` modules), copyable code, and wall-clock countdown.
class AttendanceQrDisplayDialog extends StatefulWidget {
  final GeneratedAttendanceQr qr;
  final VoidCallback onRegenerate;

  const AttendanceQrDisplayDialog({
    super.key,
    required this.qr,
    required this.onRegenerate,
  });

  static Future<void> show(
    BuildContext context, {
    required GeneratedAttendanceQr qr,
    required VoidCallback onRegenerate,
  }) {
    final l10n = context.l10n;
    return AppDialog.show<void>(
      context,
      title: qr.topicName,
      icon: AppIcons.qrCode,
      useRootNavigator: true,
      content: AttendanceQrDisplayDialog(qr: qr, onRegenerate: onRegenerate),
      actions: [AppDialogAction.cancel(label: l10n.close)],
    );
  }

  @override
  State<AttendanceQrDisplayDialog> createState() =>
      _AttendanceQrDisplayDialogState();
}

class _AttendanceQrDisplayDialogState extends State<AttendanceQrDisplayDialog> {
  Timer? _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _remaining = _computeRemaining();
    if (_remaining > Duration.zero) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        final next = _computeRemaining();
        setState(() => _remaining = next);
        if (next <= Duration.zero) {
          _timer?.cancel();
        }
      });
    }
  }

  Duration _computeRemaining() {
    final diff = widget.qr.expiresAtUtc.difference(DateTime.now().toUtc());
    return diff.isNegative ? Duration.zero : diff;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _copyCode(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: widget.qr.generatedCode));
    if (!context.mounted) return;
    SnackBarUtils.showSuccess(
      context,
      context.l10n.attendanceQrCodeCopiedToast,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final isExpired = _remaining <= Duration.zero;
    final localeName = Localizations.localeOf(context).languageCode;
    final expiresLabel = DateFormat.yMMMd(localeName)
        .add_jm()
        .format(widget.qr.expiresAtUtc.toLocal());

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            key: const Key('attendance_qr_quiet_zone'),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(color: theme.dividerColor, width: 1.0),
            ),
            child: QrImageView(
              data: widget.qr.generatedCode,
              version: QrVersions.auto,
              size: 196,
              backgroundColor: const Color(0xFFFFFFFF),
              eyeStyle: const QrEyeStyle(
                eyeShape: QrEyeShape.square,
                color: Color(0xFF000000),
              ),
              dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: Color(0xFF000000),
              ),
              errorCorrectionLevel: QrErrorCorrectLevel.M,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(
                    l10n.attendanceQrCodeLabel,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  SelectableText(
                    '\u2066${widget.qr.generatedCode}\u2069',
                    key: const Key('attendance_qr_code_text'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontFamily: AppConstants.jetBrainsMonoFontFamily,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.6,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  IconButton(
                    key: const Key('attendance_qr_copy_button'),
                    tooltip: l10n.attendanceQrCopyCodeAction,
                    onPressed: () => _copyCode(context),
                    icon: const Icon(AppIcons.copy, size: 18),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const Divider(height: 12),
              Row(
                children: [
                  Text(
                    l10n.attendanceQrExpiresLabel,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  Flexible(
                    child: Text(
                      '\u2066$expiresLabel\u2069',
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    l10n.attendanceQrRemainingLabel,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    isExpired
                        ? l10n.attendanceQrExpiredLabel
                        : AttendanceUiHelper.formatCountdown(_remaining),
                    key: const Key('attendance_qr_countdown_text'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontFamily: AppConstants.jetBrainsMonoFontFamily,
                      fontWeight: FontWeight.w700,
                      color: isExpired
                          ? theme.colorScheme.error
                          : theme.colorScheme.primary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (isExpired) ...[
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            key: const Key('attendance_qr_regenerate_button'),
            onPressed: () {
              Navigator.of(context).pop();
              widget.onRegenerate();
            },
            icon: const Icon(AppIcons.refresh, size: 18),
            label: Text(l10n.attendanceQrRegenerateAction),
          ),
        ],
      ],
    );
  }
}
