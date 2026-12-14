import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/app_status_badge.dart';
import 'package:material_ui/material_ui.dart';

double _relativeLuminance(Color c) {
  double linearize(double channel) {
    return channel <= 0.03928
        ? channel / 12.92
        : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  }

  final r = linearize(c.r);
  final g = linearize(c.g);
  final b = linearize(c.b);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

double _contrastRatio(Color foreground, Color background) {
  final l1 = _relativeLuminance(foreground);
  final l2 = _relativeLuminance(background);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('AppStatusBadge contrast audit', () {
    final badgeCases = <({String label, AppStatusBadgeVariant variant})>[
      (label: 'Creator', variant: AppStatusBadgeVariant.info),
      (label: 'Instructor', variant: AppStatusBadgeVariant.success),
      (label: 'Student', variant: AppStatusBadgeVariant.neutral),
      (label: 'Archived', variant: AppStatusBadgeVariant.neutral),
      (label: 'Waitlisted', variant: AppStatusBadgeVariant.warning),
      (label: 'Revoked', variant: AppStatusBadgeVariant.danger),
      (label: 'Featured', variant: AppStatusBadgeVariant.gold),
    ];

    for (final mode in [
      (
        name: 'Light',
        theme: AppTheme.getThemeData(AppThemeMode.light),
        cardSurface: AppColors.lightCard,
      ),
      (
        name: 'OLED',
        theme: AppTheme.getThemeData(AppThemeMode.dark),
        cardSurface: AppColors.oledCard,
      ),
    ]) {
      testWidgets(
        '${mode.name} badges achieve >= 4.5:1 alpha-blended contrast over card surface',
        (tester) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: mode.theme,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                backgroundColor: mode.cardSurface,
                body: Wrap(
                  spacing: 8,
                  children: [
                    for (final item in badgeCases)
                      AppStatusBadge(
                        key: ValueKey('badge_${item.label}'),
                        label: item.label,
                        variant: item.variant,
                        icon: AppIcons.courses,
                      ),
                  ],
                ),
              ),
            ),
          );

          for (final item in badgeCases) {
            final badgeFinder = find.byKey(ValueKey('badge_${item.label}'));
            expect(badgeFinder, findsOneWidget);

            final container = tester.widget<Container>(
              find.descendant(
                of: badgeFinder,
                matching: find.byType(Container),
              ),
            );
            final deco = container.decoration! as BoxDecoration;
            final blendedBg = Color.alphaBlend(
              deco.color ?? Colors.transparent,
              mode.cardSurface,
            );

            final textWidget = tester.widget<Text>(
              find.descendant(of: badgeFinder, matching: find.byType(Text)),
            );
            final fg = textWidget.style!.color!;
            final ratio = _contrastRatio(fg, blendedBg);

            expect(
              ratio,
              greaterThanOrEqualTo(4.5),
              reason:
                  '${mode.name} ${item.label} (${item.variant}) contrast ratio $ratio < 4.5',
            );

            final iconWidget = tester.widget<Icon>(
              find.descendant(of: badgeFinder, matching: find.byType(Icon)),
            );
            expect(iconWidget.color, equals(fg));
          }
        },
      );
    }
  });
}
