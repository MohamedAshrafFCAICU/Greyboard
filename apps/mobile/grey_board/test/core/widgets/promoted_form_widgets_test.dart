import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/app_date_picker_field.dart';
import 'package:grey_board/core/widgets/app_dropdown.dart';
import 'package:grey_board/core/widgets/app_selection_modal.dart';
import 'package:grey_board/core/widgets/app_step_progress_bar.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('Promoted Core Form Widgets', () {
    testWidgets(
      'AppDatePickerField enforces >= 52dp trigger height, LTR date isolate, and error text in EN & AR',
      (tester) async {
        var tapped = false;
        await tester.pumpApp(
          Padding(
            padding: const EdgeInsets.all(16),
            child: AppDatePickerField(
              fieldKey: const ValueKey('dob_field'),
              label: 'Date of Birth',
              hint: 'Select date',
              selectedDate: DateTime(2001, 3, 9),
              errorText: 'Invalid date',
              onTap: () => tapped = true,
            ),
          ),
        );

        expect(
          tester.getSize(find.byKey(const ValueKey('dob_field'))).height,
          greaterThanOrEqualTo(52.0),
        );
        expect(find.text('\u20662001-03-09\u2069'), findsOneWidget);
        expect(find.text('Invalid date'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('dob_field')));
        expect(tapped, isTrue);

        // Arabic RTL + OLED theme check
        await tester.pumpApp(
          Padding(
            padding: const EdgeInsets.all(16),
            child: AppDatePickerField(
              fieldKey: const ValueKey('dob_field_ar'),
              label: 'تاريخ الميلاد',
              hint: 'اختر التاريخ',
              selectedDate: null,
              onTap: () {},
            ),
          ),
          locale: const Locale('ar'),
          theme: AppTheme.getThemeData(AppThemeMode.dark, languageCode: 'ar'),
        );
        expect(find.text('اختر التاريخ'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AppStepProgressBar renders step count, title, and segmented tracks in EN & AR',
      (tester) async {
        await tester.pumpApp(
          const Padding(
            padding: EdgeInsets.all(16),
            child: AppStepProgressBar(
              currentStep: 1,
              totalSteps: 2,
              stepText: 'Step 2 of 2',
              stepTitle: 'Profile Details',
            ),
          ),
        );

        expect(find.text('Step 2 of 2'), findsOneWidget);
        expect(find.text('Profile Details'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AppStepProgressBar),
            matching: find.byType(AnimatedContainer),
          ),
          findsNWidgets(2),
        );

        await tester.pumpApp(
          const Padding(
            padding: EdgeInsets.all(16),
            child: AppStepProgressBar(
              currentStep: 0,
              totalSteps: 2,
              stepText: 'الخطوة 1 من 2',
              stepTitle: 'بيانات الحساب',
            ),
          ),
          locale: const Locale('ar'),
        );
        expect(find.text('الخطوة 1 من 2'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AppDropdown supports errorText and >= 52dp trigger height in EN & AR',
      (tester) async {
        await tester.pumpApp(
          Padding(
            padding: const EdgeInsets.all(16),
            child: AppDropdown<String>(
              triggerKey: const ValueKey('country_dropdown'),
              label: 'Country',
              hintText: 'Select country',
              value: null,
              errorText: 'Country is required',
              items: const [SelectionItem(value: 'Egypt', label: 'Egypt')],
              onChanged: (_) {},
            ),
          ),
        );

        expect(
          tester.getSize(find.byKey(const ValueKey('country_dropdown'))).height,
          greaterThanOrEqualTo(52.0),
        );
        expect(find.text('Country is required'), findsOneWidget);

        await tester.pumpApp(
          Padding(
            padding: const EdgeInsets.all(16),
            child: AppDropdown<String>(
              triggerKey: const ValueKey('country_dropdown_ar'),
              label: 'الدولة',
              hintText: 'اختر الدولة',
              value: 'Egypt',
              errorText: 'الدولة مطلوبة',
              items: const [SelectionItem(value: 'Egypt', label: 'Egypt')],
              onChanged: (_) {},
            ),
          ),
          locale: const Locale('ar'),
        );
        expect(find.text('الدولة مطلوبة'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
