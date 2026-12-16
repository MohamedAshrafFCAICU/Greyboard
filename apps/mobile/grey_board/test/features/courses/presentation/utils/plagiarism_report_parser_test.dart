import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/features/courses/presentation/utils/plagiarism_report_parser.dart';

void main() {
  group('PlagiarismReportParser', () {
    test('normalizes ratio and percent values safely into 0..100', () {
      expect(PlagiarismReportParser.normalizeRatioScore(0.82), 82.0);
      expect(PlagiarismReportParser.normalizeRatioScore(1.0), 100.0);
      expect(PlagiarismReportParser.normalizeRatioScore(74.5), 74.5);
      expect(PlagiarismReportParser.normalizeRatioScore(-5), 0.0);
      expect(PlagiarismReportParser.normalizeRatioScore(140), 100.0);
      expect(PlagiarismReportParser.normalizeRatioScore(double.nan), 0.0);
    });

    test('parses single-file reportJson with matches, matchedSubmissions, and detectors', () {
      const json = '''
      {
        "submissionType": "single",
        "overallRiskLevel": "high",
        "matches": [
          {
            "riskLevel": "high",
            "compositeScore": 0.87,
            "verdict": "FLAGGED",
            "matchedSubmissions": [
              {"submissionId": "sub-2", "fileName": "peer_lab.py"}
            ],
            "detectorScores": [
              {"detector": "syntax", "score": 0.91},
              {"detector": "structural", "score": 0.78}
            ]
          }
        ]
      }
      ''';

      final parsed = PlagiarismReportParser.tryParse(json);
      expect(parsed, isNotNull);
      expect(parsed!.isArchive, isFalse);
      expect(parsed.overallRiskLevel, PlagiarismRiskLevel.high);
      expect(parsed.matches, hasLength(1));
      final match = parsed.matches.single;
      expect(match.verdict, PlagiarismVerdict.flagged);
      expect(match.similarityPercent, 87.0);
      expect(match.matchedSubmissions.single.fileName, 'peer_lab.py');
      expect(match.detectorScores, hasLength(2));
      expect(match.detectorScores.first.detector, 'syntax');
      expect(match.detectorScores.first.normalizedPercent, 91.0);
    });

    test('parses archive reportJson with summary and fileResults', () {
      const json = '''
      {
        "submissionType": "archive",
        "overallRiskLevel": "critical",
        "summary": {
          "totalFilesAnalyzed": 4,
          "totalFilesFlagged": 1,
          "flaggedFileNames": ["src/graph.cpp"]
        },
        "fileResults": [
          {
            "filePath": "src/graph.cpp",
            "isFlagged": true,
            "riskLevel": "critical",
            "matches": [
              {
                "compositeScore": 0.95,
                "verdict": "SUSPICIOUS",
                "matchedFilePath": "other/graph.cpp"
              }
            ]
          }
        ]
      }
      ''';

      final parsed = PlagiarismReportParser.tryParse(json);
      expect(parsed, isNotNull);
      expect(parsed!.isArchive, isTrue);
      expect(parsed.overallRiskLevel, PlagiarismRiskLevel.critical);
      expect(parsed.archiveSummary?.totalFilesAnalyzed, 4);
      expect(parsed.archiveSummary?.totalFilesFlagged, 1);
      expect(parsed.archiveSummary?.flaggedFileNames, ['src/graph.cpp']);
      expect(parsed.fileResults.single.filePath, 'src/graph.cpp');
      expect(parsed.fileResults.single.isFlagged, isTrue);
      expect(
        parsed.fileResults.single.matches.single.matchedFilePath,
        'other/graph.cpp',
      );
    });

    test('returns null cleanly on empty or invalid JSON and prettyFormatJson falls back', () {
      expect(PlagiarismReportParser.tryParse(''), isNull);
      expect(PlagiarismReportParser.tryParse('{not json'), isNull);
      expect(PlagiarismReportParser.prettyFormatJson('{bad'), '{bad');
      expect(
        PlagiarismReportParser.prettyFormatJson('{"a":1}'),
        '{\n  "a": 1\n}',
      );
    });
  });
}
