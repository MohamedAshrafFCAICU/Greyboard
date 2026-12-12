import 'dart:async';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Abstract service for inspecting the playback duration of a picked video file.
abstract class IVideoDurationReader {
  /// Returns the video's [Duration], or `null` when duration cannot be determined.
  Future<Duration?> readDuration(XFile file, {String? extensionHint});
}

/// Pure-Dart container duration parser (`mvhd` for MP4/MOV, EBML `Duration`
/// in first 64 KB for WebM) that reads only bounded byte ranges from [XFile]
/// without loading full video files into memory.
class PureDartVideoContainerDurationParser {
  const PureDartVideoContainerDurationParser._();

  static const int _maxTopLevelBoxes = 128;
  static const int _maxChildBoxes = 128;
  static const int _webmScanLimitBytes = 64 * 1024;

  static Future<Duration?> parse(XFile file, {String? extensionHint}) async {
    final int totalLength;
    try {
      totalLength = await file.length();
    } catch (_) {
      return null;
    }
    if (totalLength < 12) return null;

    final header = await _readRange(file, 0, 12);
    if (header.length < 8) return null;

    final ext = extensionHint?.toLowerCase().trim();
    if (ext == 'webm' ||
        (header[0] == 0x1A &&
            header[1] == 0x45 &&
            header[2] == 0xDF &&
            header[3] == 0xA3)) {
      return _parseWebmDuration(file, totalLength);
    }

    return _parseMp4MovDuration(file, totalLength);
  }

  static Future<Duration?> _parseMp4MovDuration(
    XFile file,
    int totalLength,
  ) async {
    var offset = 0;
    for (
      var boxIdx = 0;
      boxIdx < _maxTopLevelBoxes && offset + 8 <= totalLength;
      boxIdx++
    ) {
      final header = await _readRange(file, offset, 16);
      if (header.length < 8) break;

      final data = ByteData.sublistView(header);
      var boxSize = data.getUint32(0, Endian.big);
      final boxType = String.fromCharCodes(header.sublist(4, 8));
      var headerSize = 8;

      if (boxSize == 1) {
        if (header.length < 16) break;
        boxSize = data.getUint64(8, Endian.big);
        headerSize = 16;
      } else if (boxSize == 0) {
        boxSize = totalLength - offset;
      }

      if (boxSize < headerSize || offset + boxSize > totalLength) {
        break;
      }

      if (boxType == 'moov') {
        final moovEnd = offset + boxSize;
        var childOffset = offset + headerSize;
        for (
          var childIdx = 0;
          childIdx < _maxChildBoxes && childOffset + 8 <= moovEnd;
          childIdx++
        ) {
          final childHeader = await _readRange(file, childOffset, 16);
          if (childHeader.length < 8) break;

          final childData = ByteData.sublistView(childHeader);
          var childSize = childData.getUint32(0, Endian.big);
          final childType = String.fromCharCodes(childHeader.sublist(4, 8));
          var childHeaderSize = 8;

          if (childSize == 1) {
            if (childHeader.length < 16) break;
            childSize = childData.getUint64(8, Endian.big);
            childHeaderSize = 16;
          } else if (childSize == 0) {
            childSize = moovEnd - childOffset;
          }

          if (childSize < childHeaderSize ||
              childOffset + childSize > moovEnd) {
            break;
          }

          if (childType == 'mvhd') {
            final payloadSize = (childSize - childHeaderSize).clamp(0, 64);
            if (payloadSize < 20) return null;
            final mvhd = await _readRange(
              file,
              childOffset + childHeaderSize,
              payloadSize,
            );
            if (mvhd.length < 20) return null;

            final mvhdData = ByteData.sublistView(mvhd);
            final version = mvhd[0];
            if (version == 0 && mvhd.length >= 20) {
              final timeScale = mvhdData.getUint32(12, Endian.big);
              final duration = mvhdData.getUint32(16, Endian.big);
              if (timeScale <= 0 || duration <= 0) return null;
              return Duration(
                milliseconds: ((duration * 1000.0) / timeScale).round(),
              );
            }
            if (version == 1 && mvhd.length >= 32) {
              final timeScale = mvhdData.getUint32(20, Endian.big);
              final duration = mvhdData.getUint64(24, Endian.big);
              if (timeScale <= 0 || duration <= 0) return null;
              return Duration(
                milliseconds: ((duration * 1000.0) / timeScale).round(),
              );
            }
            return null;
          }

          childOffset += childSize;
        }
        return null;
      }

      offset += boxSize;
    }

    return null;
  }

  static Future<Duration?> _parseWebmDuration(
    XFile file,
    int totalLength,
  ) async {
    final scanLen = totalLength < _webmScanLimitBytes
        ? totalLength
        : _webmScanLimitBytes;
    final buffer = await _readRange(file, 0, scanLen);
    if (buffer.length < 12) return null;

    var timecodeScaleNs = 1000000.0;
    final data = ByteData.sublistView(buffer);

    for (var i = 0; i <= buffer.length - 7; i++) {
      // TimecodeScale element: 0x2AD7B1
      if (buffer[i] == 0x2A && buffer[i + 1] == 0xD7 && buffer[i + 2] == 0xB1) {
        final len = buffer[i + 3] & 0x7F;
        if (len >= 1 && len <= 4 && i + 4 + len <= buffer.length) {
          var scale = 0;
          for (var b = 0; b < len; b++) {
            scale = (scale << 8) | buffer[i + 4 + b];
          }
          if (scale > 0) {
            timecodeScaleNs = scale.toDouble();
          }
        }
      }

      // Segment Info Duration element: 0x4489
      if (buffer[i] == 0x44 && buffer[i + 1] == 0x89) {
        final floatLen = buffer[i + 2] & 0x7F;
        if (floatLen == 4 && i + 7 <= buffer.length) {
          final rawDuration = data.getFloat32(i + 3, Endian.big);
          final seconds = rawDuration * (timecodeScaleNs / 1000000000.0);
          if (seconds.isFinite && seconds > 0) {
            return Duration(milliseconds: (seconds * 1000.0).round());
          }
        } else if (floatLen == 8 && i + 11 <= buffer.length) {
          final rawDuration = data.getFloat64(i + 3, Endian.big);
          final seconds = rawDuration * (timecodeScaleNs / 1000000000.0);
          if (seconds.isFinite && seconds > 0) {
            return Duration(milliseconds: (seconds * 1000.0).round());
          }
        }
      }
    }

    return null;
  }

  static Future<Uint8List> _readRange(XFile file, int start, int length) async {
    final builder = BytesBuilder(copy: false);
    await for (final chunk in file.openRead(start, start + length)) {
      builder.add(chunk);
      if (builder.length >= length) break;
    }
    final bytes = builder.takeBytes();
    if (bytes.length <= length) return bytes;
    return Uint8List.sublistView(bytes, 0, length);
  }
}

/// Composite duration reader trying an optional [primary] reader (e.g.
/// `video_player`) first and falling back to [PureDartVideoContainerDurationParser].
class CompositeVideoDurationReader implements IVideoDurationReader {
  final IVideoDurationReader? primary;

  const CompositeVideoDurationReader({this.primary});

  @override
  Future<Duration?> readDuration(XFile file, {String? extensionHint}) async {
    final primaryDuration = await primary?.readDuration(
      file,
      extensionHint: extensionHint,
    );
    if (primaryDuration != null && primaryDuration > Duration.zero) {
      return primaryDuration;
    }

    return PureDartVideoContainerDurationParser.parse(
      file,
      extensionHint: extensionHint,
    );
  }
}
