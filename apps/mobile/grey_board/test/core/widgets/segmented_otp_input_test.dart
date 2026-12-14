import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/segmented_otp_input.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget wrap(
    Widget child, {
    TextDirection direction = TextDirection.ltr,
    ThemeData? theme,
  }) {
    return MaterialApp(
      theme: theme ?? AppTheme.lightTheme,
      home: Directionality(
        textDirection: direction,
        child: Scaffold(body: Center(child: child)),
      ),
    );
  }

  group('SegmentedOtpInput', () {
    testWidgets(
      'keeps LTR box ordering inside Arabic RTL context and normalizes Arabic numerals',
      (tester) async {
        String? completed;
        await tester.pumpWidget(
          wrap(
            SegmentedOtpInput(onCompleted: (code) => completed = code),
            direction: TextDirection.rtl,
          ),
        );

        final fields = find.byType(TextFormField);
        expect(fields, findsNWidgets(6));

        final firstDx = tester.getCenter(fields.at(0)).dx;
        final lastDx = tester.getCenter(fields.at(5)).dx;
        expect(firstDx, lessThan(lastDx));

        // Enter Eastern Arabic & Persian numerals one cell at a time.
        const digits = ['٠', '١', '٢', '۳', '۴', '٥'];
        for (var i = 0; i < digits.length; i++) {
          await tester.enterText(fields.at(i), digits[i]);
          await tester.pump();
        }

        expect(completed, equals('012345'));
      },
    );

    testWidgets(
      'uses custom pasteExtractor and supports silent clear without firing callbacks',
      (tester) async {
        final key = GlobalKey<SegmentedOtpInputState>();
        final changedEvents = <String>[];
        final completedEvents = <String>[];

        await tester.pumpWidget(
          wrap(
            SegmentedOtpInput(
              key: key,
              pasteExtractor: (raw) {
                final m = RegExp(
                  r'(?:code|otp)\s*[=:]\s*(\d{6})(?!\d)',
                  caseSensitive: false,
                ).firstMatch(raw);
                return m?.group(1);
              },
              onChanged: changedEvents.add,
              onCompleted: completedEvents.add,
            ),
          ),
        );

        await tester.enterText(
          find.byType(TextFormField).at(0),
          '[DEV-OTP] Type=EmailConfirmation | To=u@test.com | Code=482910 | Link=http://localhost:5112/confirm-email?code=11223344',
        );
        await tester.pump();

        expect(key.currentState!.code, equals('482910'));
        expect(completedEvents, equals(['482910']));

        final changedCountBeforeClear = changedEvents.length;
        final completedCountBeforeClear = completedEvents.length;

        key.currentState!.clear(requestFocus: false);
        await tester.pump();

        expect(key.currentState!.code, isEmpty);
        expect(changedEvents.length, equals(changedCountBeforeClear));
        expect(completedEvents.length, equals(completedCountBeforeClear));
      },
    );

    testWidgets('renders error border styling when hasError is true', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const SegmentedOtpInput(hasError: true),
          theme: AppTheme.oledTheme,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      final textField = tester.widget<TextField>(find.byType(TextField).first);
      final enabledBorder =
          textField.decoration?.enabledBorder as OutlineInputBorder?;
      expect(
        enabledBorder?.borderSide.color,
        equals(AppTheme.oledTheme.colorScheme.error),
      );
      expect(enabledBorder?.borderSide.width, equals(1.5));
    });
  });
}
