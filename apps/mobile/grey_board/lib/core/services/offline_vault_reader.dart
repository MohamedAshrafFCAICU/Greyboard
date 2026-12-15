import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Read-only seam implemented in Step 4B-2 by the encrypted `.gbenc` offline
/// vault so Step 4B-1's [SecureAttachmentService] and [SecureMediaPreviewService]
/// can resolve offline copies without network access or Step 4B-1 rework.
abstract interface class IOfflineVaultReader {
  /// Returns true if an encrypted offline copy exists for [courseId] / [itemId].
  Future<bool> hasItem({required String courseId, required String itemId});

  /// Decrypts and returns in-memory bytes for small documents/images (`<= 50 MB`),
  /// or `null` if no offline copy exists.
  Future<Uint8List?> readDecryptedBytes({
    required String courseId,
    required String itemId,
  });

  /// Streams and decrypts an encrypted `.gbenc` media item into [destinationFile]
  /// inside app-private ephemeral preview storage, returning [destinationFile]
  /// on success or `null` when absent.
  Future<File?> decryptToFile({
    required String courseId,
    required String itemId,
    required File destinationFile,
    void Function(int processed, int total)? onProgress,
    CancelToken? cancelToken,
  });
}
