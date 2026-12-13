import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/app_action_button.dart';
import 'package:grey_board/core/widgets/app_editor_sheet.dart';
import 'package:grey_board/core/widgets/app_modal_bottom_sheet.dart';
import 'package:grey_board/core/widgets/app_selection_modal.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget buildSheetLauncher({
    required Size surfaceSize,
    required void Function(BuildContext) onLaunch,
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: surfaceSize,
        viewPadding: const EdgeInsets.only(top: 44, bottom: 34),
        padding: const EdgeInsets.only(top: 44, bottom: 34),
      ),
      child: MaterialApp(
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                key: const Key('launch_sheet_button'),
                onPressed: () => onLaunch(context),
                child: const Text('Open Sheet'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  group('Modal bottom sheet tap-outside & drag dismissal', () {
    testWidgets(
      'AppSelectionModal.show dismisses when tapping dimmed area above sheet',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          buildSheetLauncher(
            surfaceSize: const Size(390, 844),
            onLaunch: (context) {
              AppSelectionModal.show<String>(
                context: context,
                title: 'Dial Code',
                enableSearch: false,
                items: const [
                  SelectionItem(value: '+20', label: 'Egypt (+20)'),
                  SelectionItem(value: '+1', label: 'USA (+1)'),
                ],
              );
            },
          ),
        );

        await tester.tap(find.byKey(const Key('launch_sheet_button')));
        await tester.pumpAndSettle();
        expect(find.text('Dial Code'), findsOneWidget);

        await tester.tapAt(const Offset(200, 40));
        await tester.pumpAndSettle();
        expect(find.text('Dial Code'), findsNothing);
      },
    );

    testWidgets(
      'AppEditorSheet.show dismisses when tapping dimmed area above sheet',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          buildSheetLauncher(
            surfaceSize: const Size(390, 844),
            onLaunch: (context) {
              AppEditorSheet.show<void>(
                context: context,
                title: 'Edit Field',
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: AppActionButton(
                    label: 'Save',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              );
            },
          ),
        );

        await tester.tap(find.byKey(const Key('launch_sheet_button')));
        await tester.pumpAndSettle();
        expect(find.text('Edit Field'), findsOneWidget);

        await tester.tapAt(const Offset(200, 40));
        await tester.pumpAndSettle();
        expect(find.text('Edit Field'), findsNothing);
      },
    );

    testWidgets(
      'showAppModalBottomSheet + AppBottomSheetSurface dismisses on top & tablet side scrim taps and swipe down',
      (tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          buildSheetLauncher(
            surfaceSize: const Size(1024, 768),
            onLaunch: (context) {
              showAppModalBottomSheet<void>(
                context: context,
                builder: (_) => const AppBottomSheetSurface(
                  child: SizedBox(
                    height: 160,
                    child: Center(child: Text('Photo Actions')),
                  ),
                ),
              );
            },
          ),
        );

        // 1. Tap dimmed side scrim on tablet (>= 600px capped sheet width).
        await tester.tap(find.byKey(const Key('launch_sheet_button')));
        await tester.pumpAndSettle();
        expect(find.text('Photo Actions'), findsOneWidget);

        await tester.tapAt(const Offset(40, 680));
        await tester.pumpAndSettle();
        expect(find.text('Photo Actions'), findsNothing);

        // 2. Tap dimmed top scrim.
        await tester.tap(find.byKey(const Key('launch_sheet_button')));
        await tester.pumpAndSettle();
        expect(find.text('Photo Actions'), findsOneWidget);

        await tester.tapAt(const Offset(512, 40));
        await tester.pumpAndSettle();
        expect(find.text('Photo Actions'), findsNothing);

        // 3. Swipe downward on sheet surface.
        await tester.tap(find.byKey(const Key('launch_sheet_button')));
        await tester.pumpAndSettle();
        expect(find.text('Photo Actions'), findsOneWidget);

        await tester.fling(
          find.text('Photo Actions'),
          const Offset(0, 300),
          1200,
        );
        await tester.pumpAndSettle();
        expect(find.text('Photo Actions'), findsNothing);
      },
    );
  });
}
