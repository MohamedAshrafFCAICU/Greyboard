import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/app_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget buildTestHost(Widget child, {Locale locale = const Locale('ar')}) {
    return MaterialApp(
      theme: AppTheme.getThemeData(
        AppThemeMode.light,
        languageCode: locale.languageCode,
      ),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('AppDialog.confirm', () {
    testWidgets(
      'renders title, message, cancel, and confirm buttons in Arabic RTL',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildTestHost(
            Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () {
                    AppDialog.confirm(
                      context,
                      title: 'تأكيد الحذف',
                      message: 'هل أنت متأكد من حذف هذا العنصر؟',
                      isDestructive: true,
                    );
                  },
                  child: const Text('Open Dialog'),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Open Dialog
        await tester.tap(find.text('Open Dialog'));
        await tester.pumpAndSettle();

        // Verify content
        expect(find.text('تأكيد الحذف'), findsOneWidget);
        expect(find.text('هل أنت متأكد من حذف هذا العنصر؟'), findsOneWidget);
        expect(find.text('إلغاء'), findsOneWidget);
        expect(find.text('حذف'), findsOneWidget);
        expect(find.byIcon(AppIcons.trash), findsOneWidget);
      },
    );

    testWidgets('tapping confirm button returns true', (
      WidgetTester tester,
    ) async {
      bool? result;

      await tester.pumpWidget(
        buildTestHost(
          Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () async {
                  result = await AppDialog.confirm(
                    context,
                    title: 'تأكيد الحفظ',
                    message: 'هل تريد المتابعة؟',
                  );
                },
                child: const Text('Open Dialog'),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();

      // Tap confirm button
      await tester.tap(find.text('تأكيد'));
      await tester.pumpAndSettle();

      expect(result, isTrue);
      expect(find.text('تأكيد الحفظ'), findsNothing);
    });

    testWidgets('tapping cancel button returns false', (
      WidgetTester tester,
    ) async {
      bool? result;

      await tester.pumpWidget(
        buildTestHost(
          Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () async {
                  result = await AppDialog.confirm(
                    context,
                    title: 'تأكيد',
                    message: 'رسالة تجريبية',
                  );
                },
                child: const Text('Open Dialog'),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();

      // Tap cancel button
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();

      expect(result, isFalse);
      expect(find.text('تأكيد'), findsNothing);
    });
  });

  group('AppDialog.threeChoice', () {
    testWidgets(
      'renders primary, secondary, and cancel actions and returns selection',
      (WidgetTester tester) async {
        String? choice;

        await tester.pumpWidget(
          buildTestHost(
            Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () async {
                    choice = await AppDialog.threeChoice<String>(
                      context,
                      title: 'تغييرات غير محفوظة',
                      message: 'لديك تعديلات لم يتم حفظها بعد.',
                      primaryValue: 'save',
                      secondaryValue: 'discard',
                      isSecondaryDestructive: true,
                      cancelValue: 'cancel',
                    );
                  },
                  child: const Text('Open 3-Choice'),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open 3-Choice'));
        await tester.pumpAndSettle();

        expect(find.text('حفظ'), findsOneWidget);
        expect(find.text('تجاهل'), findsOneWidget);
        expect(find.text('إلغاء'), findsOneWidget);

        // Tap discard
        await tester.tap(find.text('تجاهل'));
        await tester.pumpAndSettle();

        expect(choice, equals('discard'));
      },
    );
  });

  group('AppDialog action loading and custom content', () {
    testWidgets(
      'renders loading spinner and prevents taps while action is loading',
      (WidgetTester tester) async {
        var callbackCalled = false;

        await tester.pumpWidget(
          buildTestHost(
            Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () {
                    AppDialog.show<void>(
                      context,
                      title: 'جار المعالجة',
                      content: const Text('محتوى إضافي مخصص'),
                      actions: [
                        AppDialogAction(
                          label: 'تحميل',
                          isLoading: true,
                          onPressed: () {
                            callbackCalled = true;
                          },
                        ),
                      ],
                    );
                  },
                  child: const Text('Open Custom'),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open Custom'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.text('محتوى إضافي مخصص'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        // Tap the loading button - callback should not be invoked
        await tester.tap(find.text('تحميل'));
        await tester.pump();

        expect(callbackCalled, isFalse);
      },
    );
  });
}
