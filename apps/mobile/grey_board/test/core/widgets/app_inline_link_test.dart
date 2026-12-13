import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/app_inline_link.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('AppInlineLink', () {
    testWidgets(
      'renders via Text.rich, invokes updated onTap callback, and supports RTL Arabic',
      (tester) async {
        var taps = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Center(
                child: AppInlineLink(
                  prompt: "Don't have an account?",
                  actionLabel: 'Sign Up',
                  onTap: () => taps++,
                ),
              ),
            ),
          ),
        );

        expect(find.byType(RichText), findsOneWidget);

        final ltrFinder = find.textContaining('Sign Up');
        await tester.tapAt(
          tester.getBottomRight(ltrFinder) - const Offset(12, 12),
        );
        await tester.pump();
        expect(taps, equals(1));

        // Update widget in place (exercises didUpdateWidget) & test RTL layout
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.rtl,
            child: MaterialApp(
              theme: AppTheme.oledTheme,
              home: Scaffold(
                body: Center(
                  child: AppInlineLink(
                    prompt: 'ليس لديك حساب؟',
                    actionLabel: 'إنشاء حساب',
                    onTap: () => taps += 10,
                  ),
                ),
              ),
            ),
          ),
        );

        final rtlFinder = find.textContaining('إنشاء حساب');
        await tester.tapAt(
          tester.getBottomLeft(rtlFinder) + const Offset(12, -12),
        );
        await tester.pump();
        expect(taps, equals(11));
      },
    );
  });
}
