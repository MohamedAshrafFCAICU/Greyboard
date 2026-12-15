import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:dio/dio.dart';

import '../constants/media_limits.dart';
import 'gbenc_format.dart';

export 'gbenc_format.dart';

/// Pure-Dart chunked AES-256-GCM file cipher (`GBEN` v1 wire format).
///
/// Splits payloads into [chunkSize] (`1 MB` default) chunks, executing each
/// chunk's cryptographic transform inside a background isolate via [Isolate.run]
/// so large (`<= 500 MB`) video encryption/decryption never blocks the UI thread
/// or buffers whole files in RAM.
class GbencChunkCipher {
  static const int headerByteLength = GbencHeader.headerByteLength;
  static const int nonceByteLength = GbencHeader.nonceByteLength;
  static const int macByteLength = GbencHeader.macByteLength;
  static const int formatVersion = GbencHeader.formatVersion;
  static const int keyByteLength = GbencHeader.keyByteLength;

  final int chunkSize;

  const GbencChunkCipher({this.chunkSize = MediaLimits.offlineVaultChunkBytes});

  /// Generates a fresh cryptographically random 256-bit AES key.
  static Uint8List generateRandomKey([Random? rng]) =>
      GbencHeader.generateRandomKey(rng);

  /// Streams [sourceFile] in [chunkSize] slices and writes an authenticated
  /// `.gbenc` file to [destinationFile].
  Future<void> encryptFile({
    required File sourceFile,
    required File destinationFile,
    required Uint8List keyBytes,
    required GbencAadContext aadContext,
    void Function(int processedBytes, int totalBytes)? onProgress,
    CancelToken? cancelToken,
    Random? random,
  }) async {
    _assertValidKey(keyBytes);
    final totalBytes = await sourceFile.length();
    if (totalBytes <= 0) {
      throw const GbencCorruptException('Cannot encrypt an empty file.');
    }

    final rng = random ?? Random.secure();
    final baseNonce = Uint8List.fromList(
      List<int>.generate(nonceByteLength, (_) => rng.nextInt(256)),
    );

    await destinationFile.parent.create(recursive: true);
    RandomAccessFile? inRaf;
    RandomAccessFile? outRaf;

    try {
      inRaf = await sourceFile.open(mode: FileMode.read);
      outRaf = await destinationFile.open(mode: FileMode.writeOnly);

      await outRaf.writeFrom(
        GbencHeader.encode(
          chunkSize: chunkSize,
          plaintextTotalBytes: totalBytes,
          baseNonce: baseNonce,
        ),
      );

      var processed = 0;
      var chunkIndex = 0;
      while (processed < totalBytes) {
        _throwIfCancelled(cancelToken, sourceFile.path);
        final remaining = totalBytes - processed;
        final toRead = remaining < chunkSize ? remaining : chunkSize;
        final plainChunk = await inRaf.read(toRead);
        if (plainChunk.length != toRead) {
          throw const GbencCorruptException(
            'Unexpected EOF reading plaintext.',
          );
        }

        final chunkNonce = GbencHeader.deriveChunkNonce(baseNonce, chunkIndex);
        final aad = aadContext.encodeChunkAad(
          chunkIndex: chunkIndex,
          chunkSize: chunkSize,
          plaintextTotalBytes: totalBytes,
        );

        final packedFrame = await Isolate.run(
          () => _encryptChunkIsolate(
            keyBytes: keyBytes,
            nonce: chunkNonce,
            aad: aad,
            plainChunk: plainChunk,
          ),
        );
        await outRaf.writeFrom(packedFrame);

        processed += plainChunk.length;
        chunkIndex++;
        onProgress?.call(processed, totalBytes);
      }
      await outRaf.flush();
    } catch (_) {
      await _safeClose(outRaf);
      outRaf = null;
      await _safeDelete(destinationFile);
      rethrow;
    } finally {
      await _safeClose(inRaf);
      await _safeClose(outRaf);
    }
  }

  /// Streams and authenticates [sourceFile] chunk-by-chunk into
  /// [destinationFile], enforcing exact plaintext length and exact EOF.
  Future<int> decryptToFile({
    required File sourceFile,
    required File destinationFile,
    required Uint8List keyBytes,
    required GbencAadContext aadContext,
    void Function(int processedBytes, int totalBytes)? onProgress,
    CancelToken? cancelToken,
  }) async {
    _assertValidKey(keyBytes);
    await destinationFile.parent.create(recursive: true);
    RandomAccessFile? inRaf;
    RandomAccessFile? outRaf;

    try {
      inRaf = await sourceFile.open(mode: FileMode.read);
      outRaf = await destinationFile.open(mode: FileMode.writeOnly);

      final header = await GbencHeader.readAndValidate(inRaf);
      var accumulated = 0;
      var chunkIndex = 0;

      while (accumulated < header.plaintextTotalBytes) {
        _throwIfCancelled(cancelToken, sourceFile.path);
        final plainChunk = await _readAndDecryptNextChunk(
          inRaf: inRaf,
          header: header,
          keyBytes: keyBytes,
          aadContext: aadContext,
          chunkIndex: chunkIndex,
          accumulatedBytes: accumulated,
        );
        await outRaf.writeFrom(plainChunk);
        accumulated += plainChunk.length;
        chunkIndex++;
        onProgress?.call(accumulated, header.plaintextTotalBytes);
      }

      await _assertExactEndOfStream(
        inRaf: inRaf,
        accumulatedPlaintextBytes: accumulated,
        expectedPlaintextTotalBytes: header.plaintextTotalBytes,
      );
      await outRaf.flush();
      return accumulated;
    } catch (_) {
      await _safeClose(outRaf);
      outRaf = null;
      await _safeDelete(destinationFile);
      rethrow;
    } finally {
      await _safeClose(inRaf);
      await _safeClose(outRaf);
    }
  }

  /// Reads, authenticates, and decrypts [sourceFile] into an in-memory buffer,
  /// enforcing exact plaintext length and exact EOF framing.
  Future<Uint8List> decryptToBytes({
    required File sourceFile,
    required Uint8List keyBytes,
    required GbencAadContext aadContext,
    CancelToken? cancelToken,
  }) async {
    _assertValidKey(keyBytes);
    RandomAccessFile? inRaf;
    try {
      inRaf = await sourceFile.open(mode: FileMode.read);
      final header = await GbencHeader.readAndValidate(inRaf);
      final builder = BytesBuilder(copy: false);
      var accumulated = 0;
      var chunkIndex = 0;

      while (accumulated < header.plaintextTotalBytes) {
        _throwIfCancelled(cancelToken, sourceFile.path);
        final plainChunk = await _readAndDecryptNextChunk(
          inRaf: inRaf,
          header: header,
          keyBytes: keyBytes,
          aadContext: aadContext,
          chunkIndex: chunkIndex,
          accumulatedBytes: accumulated,
        );
        builder.add(plainChunk);
        accumulated += plainChunk.length;
        chunkIndex++;
      }

      await _assertExactEndOfStream(
        inRaf: inRaf,
        accumulatedPlaintextBytes: accumulated,
        expectedPlaintextTotalBytes: header.plaintextTotalBytes,
      );
      return builder.takeBytes();
    } finally {
      await _safeClose(inRaf);
    }
  }

  Future<Uint8List> _readAndDecryptNextChunk({
    required RandomAccessFile inRaf,
    required GbencHeader header,
    required Uint8List keyBytes,
    required GbencAadContext aadContext,
    required int chunkIndex,
    required int accumulatedBytes,
  }) async {
    final lenBytes = await inRaf.read(4);
    if (lenBytes.length != 4) {
      throw const GbencCorruptException('Truncated chunk length prefix.');
    }
    final cipherLen = ByteData.sublistView(lenBytes).getUint32(0, Endian.big);
    if (cipherLen <= 0 ||
        cipherLen > header.chunkSize ||
        accumulatedBytes + cipherLen > header.plaintextTotalBytes) {
      throw const GbencCorruptException('Invalid chunk payload length.');
    }

    final frame = await inRaf.read(cipherLen + macByteLength);
    if (frame.length != cipherLen + macByteLength) {
      throw const GbencCorruptException('Truncated chunk ciphertext or MAC.');
    }

    final cipherText = Uint8List.sublistView(frame, 0, cipherLen);
    final macBytes = Uint8List.sublistView(
      frame,
      cipherLen,
      cipherLen + macByteLength,
    );
    final chunkNonce = GbencHeader.deriveChunkNonce(
      header.baseNonce,
      chunkIndex,
    );
    final aad = aadContext.encodeChunkAad(
      chunkIndex: chunkIndex,
      chunkSize: header.chunkSize,
      plaintextTotalBytes: header.plaintextTotalBytes,
    );

    try {
      final plain = await Isolate.run(
        () => _decryptChunkIsolate(
          keyBytes: keyBytes,
          nonce: chunkNonce,
          aad: aad,
          cipherText: cipherText,
          macBytes: macBytes,
        ),
      );
      if (plain.length != cipherLen) {
        throw const GbencCorruptException('Decrypted chunk length mismatch.');
      }
      return plain;
    } on SecretBoxAuthenticationError {
      throw const GbencCorruptException('AES-GCM authentication failed.');
    }
  }

  Future<void> _assertExactEndOfStream({
    required RandomAccessFile inRaf,
    required int accumulatedPlaintextBytes,
    required int expectedPlaintextTotalBytes,
  }) async {
    if (accumulatedPlaintextBytes != expectedPlaintextTotalBytes) {
      throw const GbencCorruptException('Plaintext byte count mismatch.');
    }
    final pos = await inRaf.position();
    final totalFileLength = await inRaf.length();
    if (pos != totalFileLength || await inRaf.readByte() != -1) {
      throw const GbencCorruptException('Trailing bytes found after EOF.');
    }
  }

  static void _assertValidKey(Uint8List keyBytes) {
    if (keyBytes.length != keyByteLength) {
      throw ArgumentError.value(
        keyBytes.length,
        'keyBytes.length',
        'Expected 32-byte AES-256 key.',
      );
    }
  }

  static void _throwIfCancelled(CancelToken? token, String path) {
    if (token?.isCancelled == true) {
      throw DioException.requestCancelled(
        requestOptions: RequestOptions(path: path),
        reason: token?.cancelError ?? 'Cancelled',
      );
    }
  }

  static Future<void> _safeClose(RandomAccessFile? raf) async {
    try {
      await raf?.close();
    } catch (_) {}
  }

  static Future<void> _safeDelete(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }
}

Future<Uint8List> _encryptChunkIsolate({
  required Uint8List keyBytes,
  required Uint8List nonce,
  required Uint8List aad,
  required Uint8List plainChunk,
}) async {
  final algorithm = AesGcm.with256bits();
  final secretBox = await algorithm.encrypt(
    plainChunk,
    secretKey: SecretKeyData(keyBytes),
    nonce: nonce,
    aad: aad,
  );
  final cipherText = secretBox.cipherText;
  final macBytes = secretBox.mac.bytes;
  final frame = Uint8List(4 + cipherText.length + macBytes.length);
  ByteData.sublistView(frame).setUint32(0, cipherText.length, Endian.big);
  frame.setRange(4, 4 + cipherText.length, cipherText);
  frame.setRange(4 + cipherText.length, frame.length, macBytes);
  return frame;
}

Future<Uint8List> _decryptChunkIsolate({
  required Uint8List keyBytes,
  required Uint8List nonce,
  required Uint8List aad,
  required Uint8List cipherText,
  required Uint8List macBytes,
}) async {
  final algorithm = AesGcm.with256bits();
  final plain = await algorithm.decrypt(
    SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes)),
    secretKey: SecretKeyData(keyBytes),
    aad: aad,
  );
  return Uint8List.fromList(plain);
}
