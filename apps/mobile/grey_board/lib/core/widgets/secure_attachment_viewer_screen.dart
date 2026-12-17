import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../di/injection_container.dart';
import '../errors/exceptions.dart';
import '../l10n/l10n_extension.dart';
import '../layout_manager/app_layout.dart';
import '../services/secure_attachment_service.dart';
import '../services/window_security_service.dart';
import '../shell/feature_sub_screen_shell.dart';
import '../theme/theme.dart';
import '../utils/media_error_l10n.dart';
import '../utils/media_file_validator.dart';
import '../utils/snackbar_utils.dart';
import 'empty_state_indicator.dart';
import 'secure_attachment_viewer_parts.dart';
import 'secure_pdf_viewer.dart';

/// Route arguments passed to [SecureAttachmentViewerScreen].
class AttachmentViewerArgs extends Equatable {
  final String courseId;
  final String attachmentId;
  final String endpointPath;
  final String? downloadEndpointPath;
  final String fileName;
  final int fileSizeBytes;
  final bool preventRecording;
  final bool allowDeviceDownload;

  const AttachmentViewerArgs({
    required this.courseId,
    required this.attachmentId,
    required this.endpointPath,
    this.downloadEndpointPath,
    required this.fileName,
    required this.fileSizeBytes,
    this.preventRecording = false,
    this.allowDeviceDownload = false,
  });

  @override
  List<Object?> get props => [
    courseId,
    attachmentId,
    endpointPath,
    downloadEndpointPath,
    fileName,
    fileSizeBytes,
    preventRecording,
    allowDeviceDownload,
  ];
}

typedef AttachmentSaveFileCallback = Future<String?> Function({
  String? dialogTitle,
  String? fileName,
  Uint8List? bytes,
});

/// Fail-closed in-app viewer for private course attachments.
class SecureAttachmentViewerScreen extends StatefulWidget {
  final AttachmentViewerArgs args;
  final SecureAttachmentService? attachmentService;
  final WindowSecurityService? windowSecurityService;
  final AttachmentSaveFileCallback? saveFileOverride;
  final PdfViewerController? pdfControllerOverride;
  final Widget Function(Uint8List bytes)? pdfBuilderOverride;
  final Widget Function(
    Uint8List bytes,
    PdfViewerController controller,
    int initialPageNumber,
    void Function(int currentPage, int totalPages) onPageStateChanged,
  )?
  pdfViewerOverride;

  const SecureAttachmentViewerScreen({
    super.key,
    required this.args,
    this.attachmentService,
    this.windowSecurityService,
    this.saveFileOverride,
    this.pdfControllerOverride,
    this.pdfBuilderOverride,
    this.pdfViewerOverride,
  });

  @override
  State<SecureAttachmentViewerScreen> createState() =>
      _SecureAttachmentViewerScreenState();
}

class _SecureAttachmentViewerScreenState
    extends State<SecureAttachmentViewerScreen> {
  late SecureAttachmentService _attachmentService;
  late WindowSecurityService _windowSecurity;
  late final String _securityToken;
  CancelToken? _cancelToken;
  PdfViewerController? _pdfController;

  LoadedAttachmentBytes? _payload;
  bool _isLoading = true;
  bool _isSavingToDevice = false;
  double? _progress;
  String? _errorMessage;
  bool _accessRevoked = false;
  int _initialPdfPage = 1;
  int _pdfCurrentPage = 1;
  int _pdfTotalPages = 0;
  int? _lastSavedPdfPage;

  @override
  void initState() {
    super.initState();
    _attachmentService =
        widget.attachmentService ?? sl<SecureAttachmentService>();
    _windowSecurity =
        widget.windowSecurityService ??
        (sl.isRegistered<WindowSecurityService>()
            ? sl<WindowSecurityService>()
            : WindowSecurityService());
    _securityToken = 'attachment_viewer_${identityHashCode(this)}';
    if (widget.args.preventRecording) {
      unawaited(_windowSecurity.acquireSecureScreen(_securityToken));
    }
    _initialPdfPage =
        _attachmentService.getSavedPdfPageSync(
          courseId: widget.args.courseId,
          attachmentId: widget.args.attachmentId,
        ) ??
        1;
    _pdfCurrentPage = _initialPdfPage;
    if (!_seedFromCacheSync()) {
      _loadAttachment();
    }
  }

  @override
  void didUpdateWidget(covariant SecureAttachmentViewerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.attachmentService != null &&
        widget.attachmentService != oldWidget.attachmentService) {
      _attachmentService = widget.attachmentService!;
    }
    if (oldWidget.args.preventRecording != widget.args.preventRecording) {
      if (widget.args.preventRecording) {
        unawaited(_windowSecurity.acquireSecureScreen(_securityToken));
      } else {
        unawaited(_windowSecurity.releaseSecureScreen(_securityToken));
      }
    }
    if (oldWidget.args != widget.args) {
      _cancelToken?.cancel();
      _accessRevoked = false;
      _payload = null;
      _isLoading = true;
      _errorMessage = null;
      _progress = null;
      _pdfTotalPages = 0;
      _lastSavedPdfPage = null;
      _initialPdfPage =
          _attachmentService.getSavedPdfPageSync(
            courseId: widget.args.courseId,
            attachmentId: widget.args.attachmentId,
          ) ??
          1;
      _pdfCurrentPage = _initialPdfPage;
      if (!_seedFromCacheSync()) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _loadAttachment();
        });
      }
    }
  }

  bool _seedFromCacheSync() {
    final cached = _attachmentService.getCachedSync(
      courseId: widget.args.courseId,
      attachmentId: widget.args.attachmentId,
    );
    if (cached == null) return false;
    _payload = cached;
    _isLoading = false;
    _errorMessage = null;
    _progress = null;
    return true;
  }

  PdfViewerController _ensurePdfController() => _pdfController ??=
      (widget.pdfControllerOverride ?? PdfViewerController());

  @override
  void dispose() {
    _cancelToken?.cancel();
    if (widget.pdfControllerOverride == null) {
      _pdfController?.dispose();
    }
    unawaited(_windowSecurity.releaseSecureScreen(_securityToken));
    super.dispose();
  }

  Future<void> _loadAttachment() async {
    final cached = _attachmentService.getCachedSync(
      courseId: widget.args.courseId,
      attachmentId: widget.args.attachmentId,
    );
    if (cached != null) {
      setState(() {
        _payload = cached;
        _isLoading = false;
        _errorMessage = null;
        _progress = null;
      });
      return;
    }

    _cancelToken?.cancel();
    final token = CancelToken();
    _cancelToken = token;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _progress = null;
    });

    try {
      final loaded = await _attachmentService.loadAttachmentBytes(
        courseId: widget.args.courseId,
        endpointPath: widget.args.endpointPath,
        attachmentId: widget.args.attachmentId,
        fileName: widget.args.fileName,
        cancelToken: token,
        onProgress: (received, total) {
          if (!mounted) return;
          final effectiveTotal = total > 0 ? total : widget.args.fileSizeBytes;
          if (effectiveTotal > 0) {
            setState(() {
              _progress = (received / effectiveTotal).clamp(0.0, 1.0);
            });
          }
        },
      );
      if (!mounted || token.isCancelled) return;
      setState(() {
        _payload = loaded;
        _isLoading = false;
        _progress = null;
      });
    } on CourseAccessRevokedException {
      if (!mounted || token.isCancelled) return;
      setState(() {
        _isLoading = false;
        _accessRevoked = true;
        _errorMessage = context.l10n.courseAccessRevokedToast;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        SnackBarUtils.showError(context, context.l10n.courseAccessRevokedToast);
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      });
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel || !mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = context.l10n.attachmentViewerLoadFailedBody;
      });
    } on ServerException catch (e) {
      if (!mounted || token.isCancelled) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
            context.l10n.courseRestrictionErrorMessage(e.errorCode) ??
            e.message;
      });
    } catch (_) {
      if (!mounted || token.isCancelled) return;
      setState(() {
        _isLoading = false;
        _errorMessage = context.l10n.attachmentViewerLoadFailedBody;
      });
    }
  }

  void _onPdfPageStateChanged(int currentPage, int totalPages) {
    if (!mounted) return;
    if (_pdfCurrentPage != currentPage || _pdfTotalPages != totalPages) {
      setState(() {
        _pdfCurrentPage = currentPage;
        _pdfTotalPages = totalPages;
      });
    }
    if (_lastSavedPdfPage != currentPage) {
      _lastSavedPdfPage = currentPage;
      unawaited(
        _attachmentService.savePdfPage(
          courseId: widget.args.courseId,
          attachmentId: widget.args.attachmentId,
          page: currentPage,
        ),
      );
    }
  }

  Future<void> _openJumpToPageDialog() async {
    if (_pdfTotalPages <= 0) return;
    final targetPage = await PdfPageJumpDialog.show(
      context,
      currentPage: _pdfCurrentPage,
      totalPages: _pdfTotalPages,
    );
    if (targetPage != null && mounted) {
      _ensurePdfController().jumpToPage(targetPage);
    }
  }

  Future<void> _handleSaveToDevice() async {
    final downloadPath = widget.args.downloadEndpointPath;
    if (_isSavingToDevice ||
        !widget.args.allowDeviceDownload ||
        downloadPath == null) {
      return;
    }
    final l10n = context.l10n;
    setState(() => _isSavingToDevice = true);
    try {
      final bytes = await _attachmentService.downloadBytesForDeviceExport(
        courseId: widget.args.courseId,
        endpointPath: downloadPath,
      );
      if (!mounted) return;
      final saver = widget.saveFileOverride ?? FilePicker.saveFile;
      final savedPath = await saver(
        dialogTitle: l10n.contentSaveToDeviceAction,
        fileName: widget.args.fileName,
        bytes: bytes,
      );
      if (savedPath != null && mounted) {
        SnackBarUtils.showSuccess(context, l10n.contentSavedToDeviceToast);
      }
    } on CourseAccessRevokedException {
      if (!mounted) return;
      SnackBarUtils.showError(context, l10n.courseAccessRevokedToast);
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } on ServerException catch (e) {
      if (!mounted) return;
      SnackBarUtils.showError(
        context,
        l10n.courseRestrictionErrorMessage(e.errorCode) ?? e.message,
      );
    } catch (_) {
      if (mounted) {
        SnackBarUtils.showError(context, l10n.contentSaveToDeviceFailedError);
      }
    } finally {
      if (mounted) setState(() => _isSavingToDevice = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final showPdfPagePill =
        !_isLoading &&
        _payload?.kind == DownloadedAttachmentKind.pdf &&
        _pdfTotalPages > 0;
    final showSaveButton =
        widget.args.allowDeviceDownload &&
        widget.args.downloadEndpointPath != null &&
        !_isLoading &&
        !_accessRevoked &&
        _errorMessage == null &&
        _payload != null;

    return FeatureSubScreenShell(
      enableScroll: false,
      title: '\u2066${widget.args.fileName}\u2069',
      titleIcon: _iconForFileName(widget.args.fileName),
      leadingActions: [
        if (showPdfPagePill)
          AppBarPdfPagePill(
            currentPage: _pdfCurrentPage,
            totalPages: _pdfTotalPages,
            onTap: _openJumpToPageDialog,
          ),
        if (showSaveButton)
          IconButton(
            key: const Key('attachment_viewer_save_button'),
            tooltip: l10n.contentSaveToDeviceAction,
            icon: const Icon(AppIcons.downloadFile, size: 22),
            onPressed: _isSavingToDevice ? null : _handleSaveToDevice,
          ),
      ],
      body: _buildBody(context, l10n),
    );
  }

  Widget _buildBody(BuildContext context, AppLocalizations l10n) {
    if (_isLoading) {
      return AttachmentViewerLoadingView(
        fileName: widget.args.fileName,
        icon: _iconForFileName(widget.args.fileName),
        progress: _progress,
        onCancel: () {
          _cancelToken?.cancel();
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        },
      );
    }

    if (_accessRevoked || _errorMessage != null || _payload == null) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: AppLayout.subScreenBottomClearance(context),
        ),
        child: EmptyStateIndicator(
          icon: AppIcons.statusError,
          title: l10n.attachmentViewerLoadFailedTitle,
          message: _errorMessage ?? l10n.attachmentViewerLoadFailedBody,
          actionText: _accessRevoked ? null : l10n.retry,
          onAction: _accessRevoked ? null : _loadAttachment,
        ),
      );
    }

    final payload = _payload!;
    switch (payload.kind) {
      case DownloadedAttachmentKind.pdf:
        if (widget.pdfViewerOverride != null) {
          return widget.pdfViewerOverride!(
            payload.bytes,
            _ensurePdfController(),
            _initialPdfPage,
            _onPdfPageStateChanged,
          );
        }
        return widget.pdfBuilderOverride?.call(payload.bytes) ??
            SecurePdfViewer(
              bytes: payload.bytes,
              controller: _ensurePdfController(),
              initialPageNumber: _initialPdfPage,
              onPageStateChanged: _onPdfPageStateChanged,
            );
      case DownloadedAttachmentKind.image:
        return AttachmentViewerImageView(bytes: payload.bytes);
      case DownloadedAttachmentKind.text:
        return AttachmentViewerTextView(bytes: payload.bytes);
      case DownloadedAttachmentKind.unsupportedBinary:
      case DownloadedAttachmentKind.invalid:
        return AttachmentViewerRestrictedView(
          fileName: widget.args.fileName,
          onClose: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
        );
    }
  }

  IconData _iconForFileName(String name) {
    final ext = name.contains('.')
        ? name.split('.').last.trim().toLowerCase()
        : '';
    if (ext == 'pdf') return AppIcons.filePdf;
    if (const {'jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp'}.contains(ext)) {
      return AppIcons.fileImage;
    }
    if (const {
      'txt',
      'md',
      'csv',
      'json',
      'py',
      'java',
      'cpp',
      'c',
      'cs',
      'js',
      'ts',
    }.contains(ext)) {
      return AppIcons.fileText;
    }
    if (const {'zip', 'rar'}.contains(ext)) return AppIcons.fileArchive;
    return AppIcons.fileGeneric;
  }
}
