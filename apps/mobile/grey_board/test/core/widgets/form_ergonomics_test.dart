import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/shell/auth_app_shell.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/app_dropdown.dart';
import 'package:grey_board/core/widgets/app_number_field.dart';
import 'package:grey_board/core/widgets/app_selection_modal.dart';
import 'package:grey_board/core/widgets/app_text_field.dart';
import 'package:grey_board/features/auth/presentation/widgets/social_auth_buttons.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      theme: AppTheme.lightTheme,
      home: child,
    );
  }

  group('Global Form Ergonomics & Transparent Chrome', () {
    testWidgets(
      'AppTextField, AppNumberField, and AppDropdown meet >= 52dp ergonomics and multiline expands',
      (tester) async {
        String? submitted;

        await tester.pumpWidget(
          wrap(
            Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    AppTextField(
                      key: const ValueKey('single_field'),
                      hintText: 'Email',
                      onFieldSubmitted: (v) => submitted = v,
                    ),
                    const SizedBox(height: 12),
                    const AppTextField(
                      key: ValueKey('multi_field'),
                      hintText: 'Notes',
                      maxLines: 3,
                    ),
                    const SizedBox(height: 12),
                    const AppNumberField(
                      key: ValueKey('number_field'),
                      hint: '100',
                    ),
                    const SizedBox(height: 12),
                    AppDropdown<String>(
                      triggerKey: const ValueKey('dropdown_trigger'),
                      hintText: 'Select country',
                      value: null,
                      items: const [
                        SelectionItem(value: 'Egypt', label: 'Egypt'),
                      ],
                      onChanged: (_) {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester
              .getSize(
                find.descendant(
                  of: find.byKey(const ValueKey('single_field')),
                  matching: find.byType(TextFormField),
                ),
              )
              .height,
          greaterThanOrEqualTo(52.0),
        );
        expect(
          tester
              .getSize(
                find.descendant(
                  of: find.byKey(const ValueKey('multi_field')),
                  matching: find.byType(TextFormField),
                ),
              )
              .height,
          greaterThan(72.0),
        );
        expect(
          tester
              .getSize(
                find.descendant(
                  of: find.byKey(const ValueKey('number_field')),
                  matching: find.byType(TextFormField),
                ),
              )
              .height,
          greaterThanOrEqualTo(52.0),
        );
        expect(
          tester.getSize(find.byKey(const ValueKey('dropdown_trigger'))).height,
          greaterThanOrEqualTo(52.0),
        );

        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey('single_field')),
            matching: find.byType(TextFormField),
          ),
          'user@greyboard.edu',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        expect(submitted, equals('user@greyboard.edu'));
      },
    );

    testWidgets(
      'AuthAppShell renders transparent IconButton back trigger without boxed Container and invokes onBack',
      (tester) async {
        var backCalls = 0;

        await tester.pumpWidget(
          wrap(
            AuthAppShell(
              onBack: () => backCalls++,
              child: const SizedBox(height: 100),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final backBtn = find.descendant(
          of: find.byType(AppBar),
          matching: find.byIcon(AppIcons.arrowBack),
        );
        expect(backBtn, findsOneWidget);
        expect(
          find.ancestor(of: backBtn, matching: find.byType(IconButton)),
          findsOneWidget,
        );

        await tester.tap(backBtn);
        expect(backCalls, equals(1));
      },
    );

    testWidgets(
      'SocialAuthButtons aligns side-by-side at >= 300dp and stacks vertically below 300dp',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            Scaffold(
              body: Center(
                child: SizedBox(
                  width: 360,
                  child: SocialAuthButtons(
                    isDisabled: false,
                    loadingProvider: null,
                    onProviderSelected: (_) {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final googlePos = tester.getCenter(find.text('Google'));
        final msPos = tester.getCenter(find.text('Microsoft'));
        expect((googlePos.dy - msPos.dy).abs(), lessThan(2.0));
        expect(msPos.dx, isNot(equals(googlePos.dx)));

        await tester.pumpWidget(
          wrap(
            Scaffold(
              body: Center(
                child: SizedBox(
                  width: 280,
                  child: SocialAuthButtons(
                    isDisabled: false,
                    loadingProvider: null,
                    onProviderSelected: (_) {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final narrowGoogle = tester.getCenter(find.text('Google'));
        final narrowMs = tester.getCenter(find.text('Microsoft'));
        expect(narrowMs.dy, greaterThan(narrowGoogle.dy + 20.0));
      },
    );
  });
}
