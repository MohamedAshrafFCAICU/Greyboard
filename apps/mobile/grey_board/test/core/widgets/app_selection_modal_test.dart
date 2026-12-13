import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/app_selection_modal.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final items = List.generate(
    20,
    (index) =>
        SelectionItem<String>(value: 'Country $index', label: 'Country $index'),
  );

  Widget buildHarness({
    required Size size,
    required EdgeInsets viewInsets,
    required EdgeInsets viewPadding,
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: size,
        viewInsets: viewInsets,
        viewPadding: viewPadding,
        padding: EdgeInsets.only(
          top: viewPadding.top,
          bottom: (viewPadding.bottom - viewInsets.bottom).clamp(
            0.0,
            double.infinity,
          ),
        ),
      ),
      child: MaterialApp(
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: AppSelectionModal<String>(
              title: 'Select Country',
              items: items,
              onSelected: (_) {},
            ),
          ),
        ),
      ),
    );
  }

  group('AppSelectionModal keyboard & safe-area layout', () {
    testWidgets(
      'respects soft keyboard viewInsets without overflow and filters items cleanly',
      (tester) async {
        await tester.pumpWidget(
          buildHarness(
            size: const Size(390, 844),
            viewInsets: const EdgeInsets.only(bottom: 300),
            viewPadding: const EdgeInsets.only(top: 44, bottom: 34),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Select Country'), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'Country 19');
        await tester.pumpAndSettle();

        expect(find.text('Country 19'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'clamps maxHeight safely in tight landscape viewports with open IME',
      (tester) async {
        await tester.pumpWidget(
          buildHarness(
            size: const Size(640, 320),
            viewInsets: const EdgeInsets.only(bottom: 180),
            viewPadding: const EdgeInsets.only(top: 24, bottom: 0),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Select Country'), findsOneWidget);
      },
    );
  });
}
