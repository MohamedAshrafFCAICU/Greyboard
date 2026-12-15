import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/services/gbenc_chunk_cipher.dart';

void main() {
  late Directory tempDir;
  late GbencChunkCipher cipher;
  late Uint8List keyBytes;
  const aadContext = GbencAadContext(
    userId: 'u1',
    courseId: 'c1',
    scope: 'content',
    itemId: 'mat1',
  );

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('gbenc_cipher_test_');
    cipher = const GbencChunkCipher(chunkSize: 64 * 1024); // 64 KB chunks
    keyBytes = GbencChunkCipher.generateRandomKey();
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Uint8List makePatternBytes(int length) {
    final data = Uint8List(length);
    for (var i = 0; i < length; i++) {
      data[i] = (i * 31 + 7) & 0xFF;
    }
    return data;
  }

  test('multi-chunk encrypt/decrypt round-trip matches plaintext exactly in file & byte modes', () async {
    final rawBytes = makePatternBytes(175 * 1024 + 123); // ~2.75 chunks
    final srcFile = File('${tempDir.path}/source.bin')
      ..writeAsBytesSync(rawBytes);
    final gbencFile = File('${tempDir.path}/sealed.gbenc');
    final outFile = File('${tempDir.path}/restored.bin');

    final encProgress = <int>[];
    await cipher.encryptFile(
      sourceFile: srcFile,
      destinationFile: gbencFile,
      keyBytes: keyBytes,
      aadContext: aadContext,
      onProgress: (done, total) => encProgress.add(done),
    );
    expect(encProgress.last, equals(rawBytes.length));
    expect(await gbencFile.exists(), isTrue);

    final decProgress = <int>[];
    final restoredLength = await cipher.decryptToFile(
      sourceFile: gbencFile,
      destinationFile: outFile,
      keyBytes: keyBytes,
      aadContext: aadContext,
      onProgress: (done, total) => decProgress.add(done),
    );
    expect(restoredLength, equals(rawBytes.length));
    expect(decProgress.last, equals(rawBytes.length));
    expect(await outFile.readAsBytes(), equals(rawBytes));

    final memBytes = await cipher.decryptToBytes(
      sourceFile: gbencFile,
      keyBytes: keyBytes,
      aadContext: aadContext,
    );
    expect(memBytes, equals(rawBytes));
  });

  test('AAD mismatch, wrong key, ciphertext bit-flip, trailing EOF byte, and truncation all throw GbencCorruptException and remove .part output', () async {
    final rawBytes = makePatternBytes(90 * 1024);
    final srcFile = File('${tempDir.path}/source.bin')
      ..writeAsBytesSync(rawBytes);
    final gbencFile = File('${tempDir.path}/sealed.gbenc');
    await cipher.encryptFile(
      sourceFile: srcFile,
      destinationFile: gbencFile,
      keyBytes: keyBytes,
      aadContext: aadContext,
    );

    final partOut = File('${tempDir.path}/restored.part');

    // Wrong userId / courseId / scope / itemId
    for (final badAad in const [
      GbencAadContext(
        userId: 'u2',
        courseId: 'c1',
        scope: 'content',
        itemId: 'mat1',
      ),
      GbencAadContext(
        userId: 'u1',
        courseId: 'c2',
        scope: 'content',
        itemId: 'mat1',
      ),
      GbencAadContext(
        userId: 'u1',
        courseId: 'c1',
        scope: 'announcements',
        itemId: 'mat1',
      ),
      GbencAadContext(
        userId: 'u1',
        courseId: 'c1',
        scope: 'content',
        itemId: 'mat2',
      ),
    ]) {
      await expectLater(
        cipher.decryptToFile(
          sourceFile: gbencFile,
          destinationFile: partOut,
          keyBytes: keyBytes,
          aadContext: badAad,
        ),
        throwsA(isA<GbencCorruptException>()),
      );
      expect(await partOut.exists(), isFalse);
    }

    // Wrong key
    final wrongKey = GbencChunkCipher.generateRandomKey();
    await expectLater(
      cipher.decryptToBytes(
        sourceFile: gbencFile,
        keyBytes: wrongKey,
        aadContext: aadContext,
      ),
      throwsA(isA<GbencCorruptException>()),
    );

    // Trailing unauthenticated byte appended past EOF
    final sealedBytes = await gbencFile.readAsBytes();
    final trailingFile = File('${tempDir.path}/trailing.gbenc')
      ..writeAsBytesSync(<int>[...sealedBytes, 0xFF]);
    await expectLater(
      cipher.decryptToFile(
        sourceFile: trailingFile,
        destinationFile: partOut,
        keyBytes: keyBytes,
        aadContext: aadContext,
      ),
      throwsA(isA<GbencCorruptException>()),
    );
    expect(await partOut.exists(), isFalse);

    // Truncated final byte
    final truncatedFile = File('${tempDir.path}/truncated.gbenc')
      ..writeAsBytesSync(sealedBytes.sublist(0, sealedBytes.length - 1));
    await expectLater(
      cipher.decryptToFile(
        sourceFile: truncatedFile,
        destinationFile: partOut,
        keyBytes: keyBytes,
        aadContext: aadContext,
      ),
      throwsA(isA<GbencCorruptException>()),
    );
    expect(await partOut.exists(), isFalse);

    // Ciphertext payload byte flip
    final tampered = Uint8List.fromList(sealedBytes);
    tampered[GbencChunkCipher.headerByteLength + 10] ^= 0x01;
    final tamperedFile = File('${tempDir.path}/tampered.gbenc')
      ..writeAsBytesSync(tampered);
    await expectLater(
      cipher.decryptToBytes(
        sourceFile: tamperedFile,
        keyBytes: keyBytes,
        aadContext: aadContext,
      ),
      throwsA(isA<GbencCorruptException>()),
    );
  });

  test(
    'cancellation mid-stream deletes partial destination output cleanly',
    () async {
      final rawBytes = makePatternBytes(190 * 1024);
      final srcFile = File('${tempDir.path}/source.bin')
        ..writeAsBytesSync(rawBytes);
      final gbencPart = File('${tempDir.path}/sealed.gbenc.part');
      final token = CancelToken();

      await expectLater(
        cipher.encryptFile(
          sourceFile: srcFile,
          destinationFile: gbencPart,
          keyBytes: keyBytes,
          aadContext: aadContext,
          cancelToken: token,
          onProgress: (processed, total) {
            if (!token.isCancelled) token.cancel('user cancelled');
          },
        ),
        throwsA(isA<DioException>()),
      );
      expect(await gbencPart.exists(), isFalse);
    },
  );
}
