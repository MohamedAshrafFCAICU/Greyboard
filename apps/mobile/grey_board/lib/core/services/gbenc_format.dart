import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

/// Binding context folded into per-chunk AES-256-GCM Additional Authenticated
/// Data (AAD) so `.gbenc` files cannot be transplanted across users, courses,
/// tabs, items, or chunk indices.
class GbencAadContext {
  final String userId;
  final String courseId;
  final String scope;
  final String itemId;

  const GbencAadContext({
    required this.userId,
    required this.courseId,
    required this.scope,
    required this.itemId,
  });

  Uint8List encodeChunkAad({
    required int chunkIndex,
    required int chunkSize,
    required int plaintextTotalBytes,
  }) => Uint8List.fromList(
    utf8.encode(
      'gbenc:v1|$userId|$courseId|$scope|$itemId|'
      '$chunkIndex|$chunkSize|$plaintextTotalBytes',
    ),
  );
}

/// Thrown when a `.gbenc` header, GCM tag, plaintext length, or EOF framing
/// check fails integrity verification.
class GbencCorruptException implements Exception {
  final String message;

  const GbencCorruptException(this.message);

  @override
  String toString() => 'GbencCorruptException: $message';
}

/// Binary wire header helpers for `GBEN` v1 (`36`-byte header + chunk frames).
class GbencHeader {
  static const int headerByteLength = 36;
  static const int nonceByteLength = 12;
  static const int macByteLength = 16;
  static const int formatVersion = 1;
  static const int keyByteLength = 32;
  static const int maxValidChunkSize = 16 * 1024 * 1024;
  static const List<int> magicBytes = <int>[0x47, 0x42, 0x45, 0x4E];

  final int version;
  final int chunkSize;
  final int plaintextTotalBytes;
  final Uint8List baseNonce;

  const GbencHeader({
    required this.version,
    required this.chunkSize,
    required this.plaintextTotalBytes,
    required this.baseNonce,
  });

  static Uint8List generateRandomKey([Random? rng]) {
    final random = rng ?? Random.secure();
    return Uint8List.fromList(
      List<int>.generate(keyByteLength, (_) => random.nextInt(256)),
    );
  }

  static Uint8List encode({
    required int chunkSize,
    required int plaintextTotalBytes,
    required Uint8List baseNonce,
  }) {
    final bytes = Uint8List(headerByteLength);
    bytes.setRange(0, 4, magicBytes);
    bytes[4] = formatVersion;
    final view = ByteData.sublistView(bytes);
    view.setUint32(5, chunkSize, Endian.big);
    view.setUint64(9, plaintextTotalBytes, Endian.big);
    bytes.setRange(17, 17 + nonceByteLength, baseNonce);
    return bytes;
  }

  static Future<GbencHeader> readAndValidate(RandomAccessFile inRaf) async {
    final fileLength = await inRaf.length();
    if (fileLength < headerByteLength) {
      throw const GbencCorruptException('Corrupt .gbenc header: truncated.');
    }
    final raw = await inRaf.read(headerByteLength);
    if (raw.length != headerByteLength) {
      throw const GbencCorruptException('Corrupt .gbenc header length.');
    }
    for (var i = 0; i < magicBytes.length; i++) {
      if (raw[i] != magicBytes[i]) {
        throw const GbencCorruptException('Invalid .gbenc magic bytes.');
      }
    }
    final version = raw[4];
    if (version != formatVersion) {
      throw GbencCorruptException('Unsupported .gbenc version: $version.');
    }
    final view = ByteData.sublistView(raw);
    final chunkSize = view.getUint32(5, Endian.big);
    final plaintextTotal = view.getUint64(9, Endian.big);
    if (chunkSize <= 0 ||
        chunkSize > maxValidChunkSize ||
        plaintextTotal <= 0) {
      throw const GbencCorruptException('Invalid .gbenc header bounds.');
    }
    return GbencHeader(
      version: version,
      chunkSize: chunkSize,
      plaintextTotalBytes: plaintextTotal,
      baseNonce: Uint8List.fromList(raw.sublist(17, 17 + nonceByteLength)),
    );
  }

  static Uint8List deriveChunkNonce(Uint8List baseNonce, int chunkIndex) {
    final nonce = Uint8List.fromList(baseNonce);
    final idxBytes = Uint8List(8);
    ByteData.sublistView(idxBytes).setUint64(0, chunkIndex, Endian.big);
    for (var i = 0; i < 8; i++) {
      nonce[4 + i] ^= idxBytes[i];
    }
    return nonce;
  }
}
