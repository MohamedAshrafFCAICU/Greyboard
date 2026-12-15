import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n_extension.dart';
import '../layout_manager/app_layout.dart';
import '../theme/theme.dart';
import '../utils/arabic_number_utils.dart';
import 'app_action_button.dart';
import 'app_content_card.dart';
import 'app_dialog.dart';
import 'app_header_badge.dart';
import 'app_loading_status_view.dart';
import 'app_status_badge.dart';
import 'app_text_field.dart';
import 'empty_state_indicator.dart';

/// Loading view with optional percentage progress & cancel action for
/// [SecureAttachmentViewerScreen].
class AttachmentViewerLoadingView extends StatelessWidget {
  final String fileName;
  final IconData icon;
  final double? progress;
  final VoidCallback onCancel;

  const AttachmentViewerLoadingView({
    super.key,
    required this.fileName,
    required this.icon,
    required this.progress,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppLayout.subScreenBottomClearance(context),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppLoadingStatusView(
                message: l10n.attachmentViewerLoadingTitle,
                icon: icon,
              ),
              if (progress != null) ...[
                Text(
                  '\u2066${(progress! * 100).round()}%\u2069',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              AppActionButton(
                label: l10n.cancel,
                variant: AppButtonVariant.outline,
                onPressed: onCancel,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Interactive pinch-to-zoom image viewer for [SecureAttachmentViewerScreen].
class AttachmentViewerImageView extends StatelessWidget {
  final Uint8List bytes;

  const AttachmentViewerImageView({super.key, required this.bytes});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Container(
      color: theme.scaffoldBackgroundColor,
      alignment: Alignment.center,
      child: InteractiveViewer(
        minScale: 0.8,
        maxScale: 4.0,
        child: Image.memory(
          bytes,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => EmptyStateIndicator(
            icon: AppIcons.fileImage,
            title: l10n.attachmentViewerLoadFailedTitle,
            message: l10n.attachmentViewerLoadFailedBody,
          ),
        ),
      ),
    );
  }
}

/// UTF-8 monospace code/text previewer for [SecureAttachmentViewerScreen].
class AttachmentViewerTextView extends StatelessWidget {
  final Uint8List bytes;

  const AttachmentViewerTextView({super.key, required this.bytes});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final decoded = utf8.decode(bytes, allowMalformed: true);

    return Scrollbar(
      child: SingleChildScrollView(
        padding: EdgeInsetsDirectional.fromSTEB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppLayout.subScreenBottomClearance(context),
        ),
        child: AppContentCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: SelectableText(
              decoded,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFamily: 'JetBrainsMono',
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fail-closed monochrome notice shown for unsupported binaries while device
/// downloads are disabled by course policy.
class AttachmentViewerRestrictedView extends StatelessWidget {
  final String fileName;
  final VoidCallback onClose;

  const AttachmentViewerRestrictedView({
    super.key,
    required this.fileName,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsetsDirectional.fromSTEB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppLayout.subScreenBottomClearance(context),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: AppContentCard(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppHeaderBadge(icon: AppIcons.lock),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.attachmentViewerRestrictedTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs + 2),
                Text(
                  l10n.attachmentViewerRestrictedBody('\u2066$fileName\u2069'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: AppStatusBadge(
                    label: l10n.attachmentDownloadsDisabledBadge,
                    icon: AppIcons.shield,
                    variant: AppStatusBadgeVariant.neutral,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppActionButton(
                  label: l10n.close,
                  variant: AppButtonVariant.outline,
                  onPressed: onClose,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive AppBar monochrome pill displaying `\u2066current / total\u2069` for loaded PDFs.
class AppBarPdfPagePill extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final VoidCallback onTap;

  const AppBarPdfPagePill({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final isDark = theme.brightness == Brightness.dark;
    final fillColor = isDark
        ? theme.colorScheme.surfaceContainerHigh.withValues(alpha: 0.72)
        : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.75);

    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
        child: Tooltip(
          message: l10n.pdfPageIndicatorTooltip,
          child: Semantics(
            button: true,
            label: l10n.pdfPageIndicatorTooltip,
            child: Material(
              color: fillColor,
              shape: StadiumBorder(
                side: BorderSide(color: theme.dividerColor, width: 1.0),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const Key('pdf_appbar_page_pill'),
                onTap: () {
                  HapticFeedback.selectionClick();
                  onTap();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: 6.0,
                  ),
                  child: Text(
                    '\u2066$currentPage / $totalPages\u2069',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact [AppDialog] prompting for a PDF page number with Eastern Arabic
/// numeral normalization and `1..totalPages` validation.
class PdfPageJumpDialog extends StatefulWidget {
  final int currentPage;
  final int totalPages;

  const PdfPageJumpDialog({
    super.key,
    required this.currentPage,
    required this.totalPages,
  });

  static Future<int?> show(
    BuildContext context, {
    required int currentPage,
    required int totalPages,
  }) {
    return showGeneralDialog<int>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black.withValues(alpha: 0.54),
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (_, _, _) =>
          PdfPageJumpDialog(currentPage: currentPage, totalPages: totalPages),
      transitionBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
    );
  }

  @override
  State<PdfPageJumpDialog> createState() => _PdfPageJumpDialogState();
}

class _PdfPageJumpDialogState extends State<PdfPageJumpDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.currentPage.toString());
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final normalized = ArabicNumberUtils.normalizeDigits(
      _controller.text.trim(),
    );
    final parsed = int.tryParse(normalized);
    if (parsed == null || parsed < 1 || parsed > widget.totalPages) {
      setState(() {
        _errorText = context.l10n.pdfJumpToPageInvalidError(widget.totalPages);
      });
      return;
    }
    Navigator.of(context).pop(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppDialog<int>(
      title: l10n.pdfJumpToPageTitle,
      maxWidth: 340,
      content: AppTextField(
        key: const Key('pdf_jump_page_field'),
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.go,
        hintText: l10n.pdfJumpToPageHint(widget.totalPages),
        errorText: _errorText,
        onChanged: (_) {
          if (_errorText != null) {
            setState(() => _errorText = null);
          }
        },
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        AppDialogAction<int>.cancel(label: l10n.cancel),
        AppDialogAction<int>.primary(
          label: l10n.pdfJumpToPageAction,
          autoPop: false,
          onPressed: _submit,
        ),
      ],
    );
  }
}

/// Monochrome vertical floating zoom capsule (`+` / `X%` / `-`) anchored at
/// bottom-end inside [SecurePdfViewer].
class PdfZoomControlCapsule extends StatelessWidget {
  final double zoomLevel;
  final bool canZoomIn;
  final bool canZoomOut;
  final VoidCallback onZoomIn;
  final VoidCallback onResetZoom;
  final VoidCallback onZoomOut;

  const PdfZoomControlCapsule({
    super.key,
    required this.zoomLevel,
    required this.canZoomIn,
    required this.canZoomOut,
    required this.onZoomIn,
    required this.onResetZoom,
    required this.onZoomOut,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final isDark = theme.brightness == Brightness.dark;
    final percent = (zoomLevel * 100).round();

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(
          alpha: isDark ? 0.92 : 0.95,
        ),
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: theme.dividerColor, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.32 : 0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(12.0),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 39.0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ZoomCapsuleIconButton(
                buttonKey: const Key('pdf_zoom_in_button'),
                icon: AppIcons.add,
                tooltip: l10n.pdfZoomInTooltip,
                enabled: canZoomIn,
                onTap: onZoomIn,
              ),
              const Divider(height: 1, thickness: 1),
              Tooltip(
                message: l10n.pdfZoomResetTooltip,
                child: InkWell(
                  key: const Key('pdf_zoom_reset_button'),
                  onTap: canZoomOut ? onResetZoom : null,
                  child: SizedBox(
                    width: 39.0,
                    height: 29.0,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2.0),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '\u2066$percent%\u2069',
                            maxLines: 1,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 10.5,
                              height: 1.1,
                              fontWeight: FontWeight.w700,
                              color: canZoomOut
                                  ? theme.colorScheme.onSurface
                                  : theme.colorScheme.onSurfaceVariant,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const Divider(height: 1, thickness: 1),
              _ZoomCapsuleIconButton(
                buttonKey: const Key('pdf_zoom_out_button'),
                icon: AppIcons.remove,
                tooltip: l10n.pdfZoomOutTooltip,
                enabled: canZoomOut,
                onTap: onZoomOut,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ZoomCapsuleIconButton extends StatelessWidget {
  final Key buttonKey;
  final IconData icon;
  final String tooltip;
  final bool enabled;
  final VoidCallback onTap;

  const _ZoomCapsuleIconButton({
    required this.buttonKey,
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final iconColor = enabled
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onSurface.withValues(alpha: 0.35);

    return Tooltip(
      message: tooltip,
      child: InkWell(
        key: buttonKey,
        onTap: enabled ? onTap : null,
        child: SizedBox(
          width: 39.0,
          height: 29.0,
          child: Icon(icon, size: 15.5, color: iconColor),
        ),
      ),
    );
  }
}
