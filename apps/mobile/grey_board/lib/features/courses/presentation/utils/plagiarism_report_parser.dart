import 'dart:convert';

enum PlagiarismSubmissionType {
  single,
  archive,
  unknown;

  static PlagiarismSubmissionType fromString(String? raw) {
    final lower = raw?.trim().toLowerCase() ?? '';
    return switch (lower) {
      'archive' => PlagiarismSubmissionType.archive,
      'single' => PlagiarismSubmissionType.single,
      _ => PlagiarismSubmissionType.unknown,
    };
  }
}

enum PlagiarismRiskLevel {
  critical,
  high,
  medium,
  low,
  unknown;

  static PlagiarismRiskLevel fromString(String? raw) {
    final lower = raw?.trim().toLowerCase() ?? '';
    return switch (lower) {
      'critical' => PlagiarismRiskLevel.critical,
      'high' => PlagiarismRiskLevel.high,
      'medium' => PlagiarismRiskLevel.medium,
      'low' => PlagiarismRiskLevel.low,
      _ => PlagiarismRiskLevel.unknown,
    };
  }
}

enum PlagiarismVerdict {
  suspicious,
  flagged,
  clear,
  unknown;

  static PlagiarismVerdict fromString(String? raw) {
    final upper = raw?.trim().toUpperCase() ?? '';
    return switch (upper) {
      'SUSPICIOUS' => PlagiarismVerdict.suspicious,
      'FLAGGED' => PlagiarismVerdict.flagged,
      'CLEAR' => PlagiarismVerdict.clear,
      _ => PlagiarismVerdict.unknown,
    };
  }
}

class PlagiarismDetectorScore {
  final String detector;
  final double normalizedPercent;

  const PlagiarismDetectorScore({
    required this.detector,
    required this.normalizedPercent,
  });
}

class PlagiarismMatchedSubmission {
  final String? submissionId;
  final String fileName;

  const PlagiarismMatchedSubmission({
    this.submissionId,
    required this.fileName,
  });
}

class PlagiarismMatch {
  final PlagiarismRiskLevel riskLevel;
  final double similarityPercent;
  final PlagiarismVerdict verdict;
  final String? matchedFilePath;
  final List<PlagiarismMatchedSubmission> matchedSubmissions;
  final List<PlagiarismDetectorScore> detectorScores;

  const PlagiarismMatch({
    required this.riskLevel,
    required this.similarityPercent,
    required this.verdict,
    this.matchedFilePath,
    this.matchedSubmissions = const <PlagiarismMatchedSubmission>[],
    this.detectorScores = const <PlagiarismDetectorScore>[],
  });
}

class ArchivePlagiarismSummary {
  final int totalFilesAnalyzed;
  final int totalFilesFlagged;
  final List<String> flaggedFileNames;

  const ArchivePlagiarismSummary({
    required this.totalFilesAnalyzed,
    required this.totalFilesFlagged,
    this.flaggedFileNames = const <String>[],
  });
}

class PlagiarismFileResult {
  final String filePath;
  final bool isFlagged;
  final PlagiarismRiskLevel riskLevel;
  final List<PlagiarismMatch> matches;

  const PlagiarismFileResult({
    required this.filePath,
    required this.isFlagged,
    required this.riskLevel,
    this.matches = const <PlagiarismMatch>[],
  });
}

class ParsedPlagiarismReport {
  final PlagiarismSubmissionType submissionType;
  final PlagiarismRiskLevel overallRiskLevel;
  final ArchivePlagiarismSummary? archiveSummary;
  final List<PlagiarismFileResult> fileResults;
  final List<PlagiarismMatch> matches;

  const ParsedPlagiarismReport({
    required this.submissionType,
    required this.overallRiskLevel,
    this.archiveSummary,
    this.fileResults = const <PlagiarismFileResult>[],
    this.matches = const <PlagiarismMatch>[],
  });

  bool get isArchive =>
      submissionType == PlagiarismSubmissionType.archive &&
      fileResults.isNotEmpty;
}

/// Pure-Dart parser for `PlagiarismReportResponse.reportJson`.
class PlagiarismReportParser {
  const PlagiarismReportParser._();

  /// Normalizes ratio scores (`0.0..1.0`) or percentage scores (`0..100`) cleanly
  /// into a `0.0..100.0` range.
  static double normalizeRatioScore(double raw) {
    if (raw.isNaN || raw.isInfinite || raw <= 0) return 0.0;
    final pct = raw <= 1.0 ? raw * 100.0 : raw;
    return pct.clamp(0.0, 100.0);
  }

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

  static ParsedPlagiarismReport? tryParse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map) return null;
      final map = Map<String, dynamic>.from(decoded);
      final type = PlagiarismSubmissionType.fromString(
        map['submissionType']?.toString(),
      );
      final overallRisk = PlagiarismRiskLevel.fromString(
        map['overallRiskLevel']?.toString(),
      );

      final rawSummary = map['summary'];
      final summary = rawSummary is Map
          ? _parseArchiveSummary(Map<String, dynamic>.from(rawSummary))
          : null;

      final rawFileResults = map['fileResults'];
      final fileResults = rawFileResults is List
          ? rawFileResults
                .whereType<Map>()
                .map((e) => _parseFileResult(Map<String, dynamic>.from(e)))
                .toList(growable: false)
          : const <PlagiarismFileResult>[];

      final rawMatches = map['matches'];
      final matches = rawMatches is List
          ? rawMatches
                .whereType<Map>()
                .map((e) => _parseMatch(Map<String, dynamic>.from(e)))
                .toList(growable: false)
          : const <PlagiarismMatch>[];

      return ParsedPlagiarismReport(
        submissionType: type,
        overallRiskLevel: overallRisk,
        archiveSummary: summary,
        fileResults: fileResults,
        matches: matches,
      );
    } catch (_) {
      return null;
    }
  }

  static ArchivePlagiarismSummary _parseArchiveSummary(
    Map<String, dynamic> map,
  ) {
    final rawNames = map['flaggedFileNames'];
    final names = rawNames is List
        ? rawNames
              .map((e) => e?.toString().trim() ?? '')
              .where((s) => s.isNotEmpty)
              .toList(growable: false)
        : const <String>[];
    return ArchivePlagiarismSummary(
      totalFilesAnalyzed: _asInt(map['totalFilesAnalyzed']),
      totalFilesFlagged: _asInt(map['totalFilesFlagged']),
      flaggedFileNames: names,
    );
  }

  static PlagiarismFileResult _parseFileResult(Map<String, dynamic> map) {
    final rawMatches = map['matches'];
    final matches = rawMatches is List
        ? rawMatches
              .whereType<Map>()
              .map((e) => _parseMatch(Map<String, dynamic>.from(e)))
              .toList(growable: false)
        : const <PlagiarismMatch>[];
    return PlagiarismFileResult(
      filePath: (map['filePath'] ?? '').toString().trim(),
      isFlagged: map['isFlagged'] == true,
      riskLevel: PlagiarismRiskLevel.fromString(map['riskLevel']?.toString()),
      matches: matches,
    );
  }

  static PlagiarismMatch _parseMatch(Map<String, dynamic> map) {
    final rawMatchedSubs = map['matchedSubmissions'];
    final matchedSubs = rawMatchedSubs is List
        ? rawMatchedSubs
              .whereType<Map>()
              .map((e) {
                final m = Map<String, dynamic>.from(e);
                final subId = m['submissionId']?.toString().trim();
                return PlagiarismMatchedSubmission(
                  submissionId: (subId == null || subId.isEmpty) ? null : subId,
                  fileName: (m['fileName'] ?? '').toString().trim(),
                );
              })
              .where((s) => s.fileName.isNotEmpty)
              .toList(growable: false)
        : const <PlagiarismMatchedSubmission>[];

    final rawDetectors = map['detectorScores'];
    final detectors = rawDetectors is List
        ? rawDetectors
              .whereType<Map>()
              .map((e) {
                final m = Map<String, dynamic>.from(e);
                return PlagiarismDetectorScore(
                  detector: (m['detector'] ?? '').toString().trim(),
                  normalizedPercent: normalizeRatioScore(_asDouble(m['score'])),
                );
              })
              .where((d) => d.detector.isNotEmpty)
              .toList(growable: false)
        : const <PlagiarismDetectorScore>[];

    final matchedFilePath = map['matchedFilePath']?.toString().trim();
    return PlagiarismMatch(
      riskLevel: PlagiarismRiskLevel.fromString(map['riskLevel']?.toString()),
      similarityPercent: normalizeRatioScore(_asDouble(map['compositeScore'])),
      verdict: PlagiarismVerdict.fromString(map['verdict']?.toString()),
      matchedFilePath: (matchedFilePath == null || matchedFilePath.isEmpty)
          ? null
          : matchedFilePath,
      matchedSubmissions: matchedSubs,
      detectorScores: detectors,
    );
  }

  static int _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim()) ?? 0;
    return 0;
  }

  static double _asDouble(dynamic v) {
    if (v is double) return v;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v.trim()) ?? 0.0;
    return 0.0;
  }
}
