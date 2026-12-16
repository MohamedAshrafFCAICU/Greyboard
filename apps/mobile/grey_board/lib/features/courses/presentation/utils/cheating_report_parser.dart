import 'dart:convert';

class CheatingBehaviorItem {
  final String label;
  final int? count;
  final String? details;

  const CheatingBehaviorItem({required this.label, this.count, this.details});
}

class CheatingDetectedObjectItem {
  final String label;
  final int? count;
  final String? formattedTime;
  final String? imageFileName;

  const CheatingDetectedObjectItem({
    required this.label,
    this.count,
    this.formattedTime,
    this.imageFileName,
  });
}

class CheatingTimelineEvent {
  final String label;
  final String? timestamp;
  final String? details;

  const CheatingTimelineEvent({
    required this.label,
    this.timestamp,
    this.details,
  });
}

class CheatingReportSummary {
  final int totalViolations;
  final int framesProcessed;
  final Map<String, int> violationCounts;

  const CheatingReportSummary({
    required this.totalViolations,
    required this.framesProcessed,
    this.violationCounts = const <String, int>{},
  });
}

class ParsedCheatingReport {
  final CheatingReportSummary? summary;
  final List<CheatingTimelineEvent> violations;

  const ParsedCheatingReport({
    this.summary,
    this.violations = const <CheatingTimelineEvent>[],
  });
}

/// Pure-Dart parser for `CheatingDetectionReportResponse` (`suspiciousBehavior`,
/// `detectedObjects`, and `reportJson` emitted by `proctor.py`).
class CheatingReportParser {
  const CheatingReportParser._();

  static String prettyFormatJson(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    try {
      final decoded = jsonDecode(trimmed);
      return const JsonEncoder.withIndent('  ').convert(decoded);
    } catch (_) {
      return raw;
    }
  }

  static List<CheatingBehaviorItem> parseBehaviors(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return const <CheatingBehaviorItem>[];
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is List) {
        return List<CheatingBehaviorItem>.unmodifiable(
          decoded.map(_behaviorFromDynamic).whereType<CheatingBehaviorItem>(),
        );
      }
      if (decoded is Map) {
        final item = _behaviorFromDynamic(decoded);
        return item == null ? const [] : List.unmodifiable([item]);
      }
    } catch (_) {}

    return List<CheatingBehaviorItem>.unmodifiable(
      trimmed
          .split(RegExp(r'[,\n]+'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .map((s) => CheatingBehaviorItem(label: formatLabel(s))),
    );
  }

  static CheatingBehaviorItem? _behaviorFromDynamic(dynamic raw) {
    if (raw is String) {
      final t = raw.trim();
      return t.isEmpty ? null : CheatingBehaviorItem(label: formatLabel(t));
    }
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      final rawType =
          map['type'] ??
          map['behavior'] ??
          map['name'] ??
          map['event'] ??
          map['label'];
      final label = rawType != null && rawType.toString().trim().isNotEmpty
          ? formatLabel(rawType.toString())
          : 'Suspicious Event';
      final count = _asNullableInt(map['count']);
      final details = (map['description'] ?? map['details'] ?? map['message'])
          ?.toString()
          .trim();
      return CheatingBehaviorItem(
        label: label,
        count: count,
        details: (details == null || details.isEmpty) ? null : details,
      );
    }
    return null;
  }

  static List<CheatingDetectedObjectItem> parseDetectedObjects(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return const <CheatingDetectedObjectItem>[];
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is List) {
        return List<CheatingDetectedObjectItem>.unmodifiable(
          decoded
              .map(_objectFromDynamic)
              .whereType<CheatingDetectedObjectItem>(),
        );
      }
      if (decoded is Map) {
        final item = _objectFromDynamic(decoded);
        return item == null ? const [] : List.unmodifiable([item]);
      }
    } catch (_) {}

    return List<CheatingDetectedObjectItem>.unmodifiable(
      trimmed
          .split(RegExp(r'[,\n]+'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .map((s) => CheatingDetectedObjectItem(label: formatLabel(s))),
    );
  }

  static CheatingDetectedObjectItem? _objectFromDynamic(dynamic raw) {
    if (raw is String) {
      final t = raw.trim();
      return t.isEmpty
          ? null
          : CheatingDetectedObjectItem(label: formatLabel(t));
    }
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      final timeVal = map['video_time'] ?? map['timestamp'] ?? map['time'];
      final formattedTime = _formatSeconds(timeVal);
      final imagePath =
          (map['image_path'] ?? map['image'] ?? map['screenshot'] ?? map['url'])
              ?.toString()
              .trim();
      final fileName = extractFileName(imagePath);

      var rawLabel =
          (map['object_name'] ?? map['label'] ?? map['type'] ?? map['name'])
              ?.toString()
              .trim();
      if ((rawLabel == null || rawLabel.isEmpty) && map['objects'] is List) {
        final objs = (map['objects'] as List)
            .map((e) => e?.toString().trim() ?? '')
            .where((s) => s.isNotEmpty)
            .toList();
        if (objs.isNotEmpty) rawLabel = objs.join(', ');
      }
      if (rawLabel == null || rawLabel.isEmpty) {
        final upper = (imagePath ?? '').toUpperCase();
        if (upper.contains('PHONE')) {
          rawLabel = 'Mobile Phone';
        } else if (upper.contains('OBJECT_DETECTED')) {
          rawLabel = 'Prohibited Object';
        } else {
          rawLabel = 'Detected Object';
        }
      }

      return CheatingDetectedObjectItem(
        label: formatLabel(rawLabel),
        count: _asNullableInt(map['count']),
        formattedTime: formattedTime,
        imageFileName: fileName.isEmpty ? null : fileName,
      );
    }
    return null;
  }

  static ParsedCheatingReport? tryParseReportJson(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map) return null;
      final map = Map<String, dynamic>.from(decoded);

      CheatingReportSummary? summary;
      final rawSummary = map['summary'];
      if (rawSummary is Map) {
        final sMap = Map<String, dynamic>.from(rawSummary);
        final counts = <String, int>{};
        final rawCounts = sMap['violation_counts'];
        if (rawCounts is Map) {
          for (final entry in rawCounts.entries) {
            final v = _asNullableInt(entry.value);
            if (v != null) counts[formatLabel(entry.key.toString())] = v;
          }
        }
        summary = CheatingReportSummary(
          totalViolations: _asNullableInt(sMap['total_violations']) ?? 0,
          framesProcessed: _asNullableInt(sMap['frames_processed']) ?? 0,
          violationCounts: Map<String, int>.unmodifiable(counts),
        );
      }

      final rawViolations = map['violations'];
      final violations = rawViolations is List
          ? rawViolations
                .whereType<Map>()
                .map((e) => _eventFromMap(Map<String, dynamic>.from(e)))
                .toList(growable: false)
          : const <CheatingTimelineEvent>[];

      if (summary == null && violations.isEmpty) return null;
      return ParsedCheatingReport(
        summary: summary,
        violations: List<CheatingTimelineEvent>.unmodifiable(violations),
      );
    } catch (_) {
      return null;
    }
  }

  static CheatingTimelineEvent _eventFromMap(Map<String, dynamic> map) {
    final typeRaw = (map['type'] ?? map['event'] ?? 'Violation').toString();
    final ts = map['timestamp']?.toString().trim();
    final meta = map['metadata'];
    String? details;
    if (meta is Map) {
      final m = Map<String, dynamic>.from(meta);
      final duration = m['duration']?.toString().trim();
      final objs = m['objects'];
      if (objs is List && objs.isNotEmpty) {
        details = objs.map((e) => formatLabel(e.toString())).join(', ');
      } else if (duration != null && duration.isNotEmpty) {
        details = duration;
      }
    }
    return CheatingTimelineEvent(
      label: formatLabel(typeRaw),
      timestamp: (ts == null || ts.isEmpty) ? null : ts,
      details: details,
    );
  }

  static String formatLabel(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Unknown Event';
    final upper = trimmed.toUpperCase();
    switch (upper) {
      case 'OBJECT_DETECTED':
        return 'Prohibited Object Detected';
      case 'MOUTH_MOVING':
        return 'Mouth Moving / Speaking';
      case 'NO_FACE':
      case 'FACE_MISSING':
      case 'FACE_DISAPPEARED':
      case 'FACE_NOT_FOUND':
        return 'Student Face Missing';
      case 'MULTIPLE_FACES':
        return 'Multiple Faces Detected';
      case 'LOOKING_AWAY':
      case 'GAZE_AWAY':
        return 'Looking Away from Screen';
      case 'TAB_SWITCH':
      case 'FOCUS_LOST':
        return 'Screen Focus Lost';
      case 'PHONE_DETECTED':
      case 'CELL_PHONE':
        return 'Mobile Phone Detected';
    }
    return trimmed
        .replaceAll('_', ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

  static String extractFileName(String? path) {
    final p = path?.trim() ?? '';
    if (p.isEmpty) return '';
    final normalized = p.replaceAll('\\', '/');
    final idx = normalized.lastIndexOf('/');
    return idx >= 0 ? normalized.substring(idx + 1) : normalized;
  }

  static String? _formatSeconds(dynamic raw) {
    if (raw == null) return null;
    final parsed = raw is num
        ? raw.toDouble()
        : double.tryParse(raw.toString().trim());
    if (parsed == null || parsed.isNaN || parsed < 0) return null;
    final secs = parsed.floor();
    final m = secs ~/ 60;
    final s = secs % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  static int? _asNullableInt(dynamic raw) {
    if (raw == null) return null;
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw.toString().trim());
  }
}
