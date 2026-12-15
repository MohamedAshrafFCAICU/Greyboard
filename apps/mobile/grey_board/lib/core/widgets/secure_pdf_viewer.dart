import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../l10n/l10n_extension.dart';
import '../theme/theme.dart';
import 'app_content_card.dart';
import 'secure_attachment_viewer_parts.dart';

/// Monochrome Greyboard PDF viewer wrapping [SfPdfViewer.memory] with
/// session-memoized plugin readiness, pinch/step zoom capsule, page restoration,
/// and graceful fallback UI.
class SecurePdfViewer extends StatefulWidget {
  static const double minZoomLevel = 1.0;
  static const double maxZoomLevel = 3.0;
  static const double zoomStep = 0.25;

  final Uint8List bytes;
  final PdfViewerController? controller;
  final int initialPageNumber;
  final Future<bool> Function()? pluginReadyChecker;
  final void Function(int currentPage, int totalPages)? onPageStateChanged;

  const SecurePdfViewer({
    super.key,
    required this.bytes,
    this.controller,
    this.initialPageNumber = 1,
    this.pluginReadyChecker,
    this.onPageStateChanged,
  });

  /// Clears the session-memoized Android plugin readiness probe (for tests).
  @visibleForTesting
  static void resetPluginProbeCacheForTest() {
    _SecurePdfViewerState._cachedAndroidPluginReady = null;
  }

  @override
  State<SecurePdfViewer> createState() => _SecurePdfViewerState();
}

class _SecurePdfViewerState extends State<SecurePdfViewer> {
  static const MethodChannel _deviceInfoChannel = MethodChannel(
    'dev.fluttercommunity.plus/device_info',
  );
  static bool? _cachedAndroidPluginReady;

  late final PdfViewerController _controller;
  late final bool _ownsController;
  int _pageCount = 0;
  double _zoomLevel = SecurePdfViewer.minZoomLevel;
  bool _hasRestoredInitialPage = false;
  String? _loadError;
  bool _pluginUnavailable = false;
  bool _probingPlugin = false;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller!;
      _ownsController = false;
    } else {
      _controller = PdfViewerController();
      _ownsController = true;
    }
    _checkNativePluginAvailability();
  }

  Future<void> _checkNativePluginAvailability() async {
    final checker = widget.pluginReadyChecker;
    if (checker != null) {
      setState(() => _probingPlugin = true);
      final ready = await _safeRunProbe(checker);
      if (!mounted) return;
      setState(() {
        _probingPlugin = false;
        _pluginUnavailable = !ready;
      });
      return;
    }

    final needsAndroidProbe =
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        !Platform.environment.containsKey('FLUTTER_TEST');
    if (!needsAndroidProbe) return;

    if (_cachedAndroidPluginReady != null) {
      _pluginUnavailable = !_cachedAndroidPluginReady!;
      return;
    }

    setState(() => _probingPlugin = true);
    final ready = await _safeRunProbe(
      () async =>
          (await _deviceInfoChannel.invokeMethod<dynamic>('getDeviceInfo')) !=
          null,
    );
    _cachedAndroidPluginReady = ready;
    if (!mounted) return;
    setState(() {
      _probingPlugin = false;
      _pluginUnavailable = !ready;
    });
  }

  Future<bool> _safeRunProbe(Future<bool> Function() probe) async {
    try {
      return await probe();
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return true;
    } catch (_) {
      return true;
    }
  }

  @override
  void didUpdateWidget(covariant SecurePdfViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bytes != widget.bytes) {
      _loadError = null;
      _pageCount = 0;
      _zoomLevel = SecurePdfViewer.minZoomLevel;
      _hasRestoredInitialPage = false;
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _applyZoom(double targetZoom, {bool strongHaptic = false}) {
    final clamped = targetZoom
        .clamp(SecurePdfViewer.minZoomLevel, SecurePdfViewer.maxZoomLevel)
        .toDouble();
    _controller.zoomLevel = clamped;
    setState(() => _zoomLevel = clamped);
    if (strongHaptic) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.selectionClick();
    }
  }

  void _zoomIn() {
    if (_zoomLevel >= SecurePdfViewer.maxZoomLevel - 0.01) return;
    _applyZoom(_zoomLevel + SecurePdfViewer.zoomStep);
  }

  void _zoomOut() {
    if (_zoomLevel <= SecurePdfViewer.minZoomLevel + 0.01) return;
    _applyZoom(_zoomLevel - SecurePdfViewer.zoomStep);
  }

  void _resetZoom() {
    if (_zoomLevel <= SecurePdfViewer.minZoomLevel + 0.01) return;
    _applyZoom(SecurePdfViewer.minZoomLevel, strongHaptic: true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    if (_probingPlugin) {
      return const SizedBox.expand();
    }

    if (_pluginUnavailable || _loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: AppContentCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  AppIcons.filePdf,
                  size: 42,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.attachmentViewerLoadFailedTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _pluginUnavailable
                      ? l10n.pdfViewerPluginUnavailableNotice
                      : _loadError!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final initialPage = widget.initialPageNumber < 1
        ? 1
        : widget.initialPageNumber;

    return Stack(
      children: [
        SfPdfViewer.memory(
          widget.bytes,
          controller: _controller,
          initialPageNumber: initialPage,
          maxZoomLevel: SecurePdfViewer.maxZoomLevel,
          canShowScrollHead: false,
          canShowPageLoadingIndicator: false,
          enableDoubleTapZooming: true,
          onZoomLevelChanged: (details) {
            if (!mounted) return;
            final clamped = details.newZoomLevel
                .clamp(
                  SecurePdfViewer.minZoomLevel,
                  SecurePdfViewer.maxZoomLevel,
                )
                .toDouble();
            if ((clamped - _zoomLevel).abs() > 0.005) {
              setState(() => _zoomLevel = clamped);
            }
          },
          onDocumentLoaded: (details) {
            if (!mounted) return;
            final total = details.document.pages.count;
            final clampedInitial = total > 0 ? initialPage.clamp(1, total) : 1;
            if (total > 0 && _controller.pageNumber != clampedInitial) {
              _controller.jumpToPage(clampedInitial);
            }
            _hasRestoredInitialPage = true;
            setState(() => _pageCount = total);
            if (total > 0) {
              widget.onPageStateChanged?.call(clampedInitial, total);
            }
          },
          onPageChanged: (details) {
            if (!mounted || !_hasRestoredInitialPage || _pageCount <= 0) return;
            widget.onPageStateChanged?.call(details.newPageNumber, _pageCount);
          },
          onDocumentLoadFailed: (details) {
            if (!mounted) return;
            setState(() => _loadError = details.description);
          },
        ),
        if (_pageCount > 0)
          PositionedDirectional(
            end: 12,
            bottom: 16,
            child: SafeArea(
              top: false,
              left: false,
              right: false,
              child: PdfZoomControlCapsule(
                zoomLevel: _zoomLevel,
                canZoomIn: _zoomLevel < SecurePdfViewer.maxZoomLevel - 0.01,
                canZoomOut: _zoomLevel > SecurePdfViewer.minZoomLevel + 0.01,
                onZoomIn: _zoomIn,
                onResetZoom: _resetZoom,
                onZoomOut: _zoomOut,
              ),
            ),
          ),
      ],
    );
  }
}
