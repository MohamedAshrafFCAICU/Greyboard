import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/app_header_badge.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget wrap(Widget child, {ThemeData? theme}) {
    return MaterialApp(
      theme: theme ?? AppTheme.lightTheme,
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('AppHeaderBadge', () {
    testWidgets(
      'default constructor renders 52x52 monochrome bordered rounded square',
      (tester) async {
        await tester.pumpWidget(
          wrap(const AppHeaderBadge(icon: AppIcons.email)),
        );

        final container = tester.widget<Container>(
          find.descendant(
            of: find.byType(AppHeaderBadge),
            matching: find.byType(Container),
          ),
        );
        final box = tester.getSize(find.byWidget(container));
        expect(box, equals(const Size(52, 52)));

        final decoration = container.decoration as BoxDecoration;
        expect(decoration.shape, equals(BoxShape.rectangle));
        expect(decoration.border, isNotNull);
        expect(find.byIcon(AppIcons.email), findsOneWidget);
      },
    );

    testWidgets(
      'AppHeaderBadge.success renders 56x56 solid AppColors.success circle with white check icon',
      (tester) async {
        await tester.pumpWidget(
          wrap(const AppHeaderBadge.success(), theme: AppTheme.oledTheme),
        );

        final container = tester.widget<Container>(
          find.descendant(
            of: find.byType(AppHeaderBadge),
            matching: find.byType(Container),
          ),
        );
        final box = tester.getSize(find.byWidget(container));
        expect(box, equals(const Size(56, 56)));

        final decoration = container.decoration as BoxDecoration;
        expect(decoration.shape, equals(BoxShape.circle));
        expect(decoration.color, equals(AppColors.success));
        expect(decoration.border, isNull);

        final icon = tester.widget<Icon>(find.byIcon(AppIcons.check));
        expect(icon.color, equals(Colors.white));
        expect(icon.size, equals(28));
      },
    );
  });
}
