import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

enum QuizRecorderErrorKind {
  permissionDenied,
  noCameraAvailable,
  initializationFailed,
  recordingFailed,
}

class QuizProctoringException implements Exception {
  final QuizRecorderErrorKind kind;
  final String message;

  const QuizProctoringException(this.kind, [this.message = '']);

  @override
  String toString() => 'QuizProctoringException($kind, $message)';
}

/// Abstract camera recording seam so `QuizTakeBloc` and `QuizTakeScreen` remain
/// testable in widget/unit tests without native Android/iOS camera hardware.
abstract class IQuizProctoringRecorder {
  bool get isInitialized;
  bool get isRecording;

  Future<void> initializeFrontCamera();
  Future<void> startVideoOnlyRecording();
  Future<String?> stopAndGetVideoPath();
  Future<void> discardAndDeleteTempFile();
  Widget buildPreview(BuildContext context);
  Future<void> dispose();
}

/// Official `camera` implementation recording strictly **video-only**
/// (`enableAudio: false`) into `getTemporaryDirectory()/greyboard_quiz_proctoring/`.
class CameraQuizProctoringRecorder implements IQuizProctoringRecorder {
  static const String _proctoringFolder = 'greyboard_quiz_proctoring';

  final Future<Directory> Function() _tempDirProvider;
  CameraController? _controller;
  bool _isRecording = false;
  bool _disposed = false;
  String? _lastVideoPath;

  CameraQuizProctoringRecorder({Future<Directory> Function()? tempDirProvider})
    : _tempDirProvider = tempDirProvider ?? getTemporaryDirectory;

  @override
  bool get isInitialized =>
      !_disposed && (_controller?.value.isInitialized ?? false);

  @override
  bool get isRecording => !_disposed && _isRecording;

  @override
  Future<void> initializeFrontCamera() async {
    if (_disposed) return;
    await _sweepProctoringDirectory();

    final List<CameraDescription> cameras;
    try {
      cameras = await availableCameras();
    } on CameraException catch (e) {
      throw QuizProctoringException(
        _classifyCameraError(e),
        e.description ?? '',
      );
    } catch (e) {
      throw QuizProctoringException(
        QuizRecorderErrorKind.initializationFailed,
        e.toString(),
      );
    }

    if (cameras.isEmpty) {
      throw const QuizProctoringException(
        QuizRecorderErrorKind.noCameraAvailable,
      );
    }

    final front =
        cameras.firstWhereOrNull(
          (c) => c.lensDirection == CameraLensDirection.front,
        ) ??
        cameras.first;

    final controller = CameraController(
      front,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );

    try {
      await controller.initialize();
      if (_disposed) {
        await controller.dispose();
        return;
      }
      _controller = controller;
    } on CameraException catch (e) {
      await controller.dispose();
      throw QuizProctoringException(
        _classifyCameraError(e),
        e.description ?? '',
      );
    } catch (e) {
      await controller.dispose();
      throw QuizProctoringException(
        QuizRecorderErrorKind.initializationFailed,
        e.toString(),
      );
    }
  }

  @override
  Future<void> startVideoOnlyRecording() async {
    final controller = _controller;
    if (_disposed || controller == null || !controller.value.isInitialized) {
      throw const QuizProctoringException(
        QuizRecorderErrorKind.initializationFailed,
      );
    }
    if (_isRecording) return;
    try {
      await controller.prepareForVideoRecording();
    } catch (_) {
      // Optional on some platforms; startVideoRecording proceeds safely.
    }
    try {
      await controller.startVideoRecording();
      _isRecording = true;
    } on CameraException catch (e) {
      throw QuizProctoringException(
        _classifyCameraError(e),
        e.description ?? '',
      );
    } catch (e) {
      throw QuizProctoringException(
        QuizRecorderErrorKind.recordingFailed,
        e.toString(),
      );
    }
  }

  @override
  Future<String?> stopAndGetVideoPath() async {
    final controller = _controller;
    if (!_isRecording || controller == null) return _lastVideoPath;
    _isRecording = false;

    try {
      final XFile recorded = await controller.stopVideoRecording().timeout(
        const Duration(seconds: 2),
      );
      final targetDir = await _ensureProctoringDirectory();
      final sep = Platform.pathSeparator;
      final destPath =
          '${targetDir.path}${sep}rec_${DateTime.now().microsecondsSinceEpoch}.mp4';
      final srcFile = File(recorded.path);
      if (await srcFile.exists()) {
        try {
          await srcFile.rename(destPath);
          _lastVideoPath = destPath;
        } catch (_) {
          await srcFile.copy(destPath);
          try {
            await srcFile.delete();
          } catch (_) {}
          _lastVideoPath = destPath;
        }
      }
      return _lastVideoPath;
    } catch (_) {
      return _lastVideoPath;
    }
  }

  @override
  Future<void> discardAndDeleteTempFile() async {
    if (_isRecording && _controller != null) {
      _isRecording = false;
      try {
        final stopped = await _controller!.stopVideoRecording().timeout(
          const Duration(seconds: 2),
        );
        await _deletePathSafely(stopped.path);
      } catch (_) {}
    }
    await _deletePathSafely(_lastVideoPath);
    _lastVideoPath = null;
  }

  @override
  Widget buildPreview(BuildContext context) {
    final controller = _controller;
    if (_disposed || controller == null || !controller.value.isInitialized) {
      return const SizedBox.shrink();
    }
    return CameraPreview(controller);
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    final controller = _controller;
    _controller = null;

    if (_isRecording && controller != null) {
      _isRecording = false;
      try {
        final xFile = await controller.stopVideoRecording().timeout(
          const Duration(seconds: 2),
        );
        await _deletePathSafely(xFile.path);
      } catch (_) {}
    }
    try {
      await controller?.dispose();
    } catch (_) {}
    await _deletePathSafely(_lastVideoPath);
    _lastVideoPath = null;
  }

  QuizRecorderErrorKind _classifyCameraError(CameraException e) {
    final code = e.code.toLowerCase();
    if (code.contains('accessdenied') ||
        code.contains('permission') ||
        code.contains('cameraaccess')) {
      return QuizRecorderErrorKind.permissionDenied;
    }
    return QuizRecorderErrorKind.initializationFailed;
  }

  Future<Directory> _ensureProctoringDirectory() async {
    final root = await _tempDirProvider();
    final dir = Directory(
      '${root.path}${Platform.pathSeparator}$_proctoringFolder',
    );
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<void> _sweepProctoringDirectory() async {
    try {
      final root = await _tempDirProvider();
      final dir = Directory(
        '${root.path}${Platform.pathSeparator}$_proctoringFolder',
      );
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    } catch (_) {}
  }

  Future<void> _deletePathSafely(String? rawPath) async {
    final path = rawPath?.trim() ?? '';
    if (path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }
}
