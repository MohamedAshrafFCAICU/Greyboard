import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/features/courses/presentation/utils/cheating_report_parser.dart';

void main() {
  group('CheatingReportParser', () {
    test('parses JSON array suspiciousBehavior and fallback CSV strings', () {
      final jsonItems = CheatingReportParser.parseBehaviors(
        '[{"type":"GAZE_AWAY","count":4},{"behavior":"MOUTH_MOVING","count":2,"details":"Spoke"}]',
      );
      expect(jsonItems.length, 2);
      expect(jsonItems[0].label, 'Looking Away from Screen');
      expect(jsonItems[0].count, 4);
      expect(jsonItems[1].label, 'Mouth Moving / Speaking');
      expect(jsonItems[1].details, 'Spoke');

      final csvItems = CheatingReportParser.parseBehaviors(
        'NO_FACE, MULTIPLE_FACES',
      );
      expect(csvItems.map((e) => e.label).toList(), [
        'Student Face Missing',
        'Multiple Faces Detected',
      ]);
    });

    test(
      'parses detectedObjects with video_time, objects list, and image_path',
      () {
        final items = CheatingReportParser.parseDetectedObjects(
          '[{"video_time": 65.4, "image_path": "/tmp/sub_OBJECT_DETECTED_01.jpg", "objects": ["cell phone"]}]',
        );
        expect(items.length, 1);
        expect(items.single.label, 'Cell Phone');
        expect(items.single.formattedTime, '01:05');
        expect(items.single.imageFileName, 'sub_OBJECT_DETECTED_01.jpg');
      },
    );

    test('parses proctor.py reportJson summary and violations timeline', () {
      final parsed = CheatingReportParser.tryParseReportJson('''
      {
        "violations": [
          {
            "type": "FACE_DISAPPEARED",
            "timestamp": "00:00:18.500",
            "metadata": { "duration": "3.5 seconds", "video_time": 18.5 }
          },
          {
            "type": "OBJECT_DETECTED",
            "timestamp": "00:01:02.000",
            "metadata": { "objects": ["book"] }
          }
        ],
        "summary": {
          "total_violations": 2,
          "frames_processed": 150,
          "violation_counts": { "FACE_DISAPPEARED": 1, "OBJECT_DETECTED": 1 }
        }
      }
      ''');

      expect(parsed, isNotNull);
      expect(parsed!.summary?.totalViolations, 2);
      expect(parsed.summary?.framesProcessed, 150);
      expect(parsed.violations.length, 2);
      expect(parsed.violations[0].label, 'Student Face Missing');
      expect(parsed.violations[0].timestamp, '00:00:18.500');
      expect(parsed.violations[0].details, '3.5 seconds');
      expect(parsed.violations[1].label, 'Prohibited Object Detected');
      expect(parsed.violations[1].details, 'Book');
    });

    test(
      'prettyFormatJson safely formats valid JSON and returns raw on invalid',
      () {
        expect(
          CheatingReportParser.prettyFormatJson('{"a":1}'),
          contains('\n'),
        );
        expect(CheatingReportParser.prettyFormatJson('not json'), 'not json');
      },
    );
  });
}
