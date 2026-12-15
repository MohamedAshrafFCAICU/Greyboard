import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/app_assets.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/app_brand_logo.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  SvgPicture extractSvg(WidgetTester tester) =>
      tester.widget<SvgPicture>(find.byType(SvgPicture));

  SvgAssetLoader extractLoader(WidgetTester tester) =>
      extractSvg(tester).bytesLoader as SvgAssetLoader;

  Widget wrapLogo(ThemeData theme, Widget child) {
    return MaterialApp(
      theme: theme,
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('AppBrandLogo', () {
    testWidgets('uses full-color SVG on Light theme without colorFilter', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapLogo(AppTheme.lightTheme, const AppBrandLogo(size: 52)),
      );
      await tester.pumpAndSettle();

      final svg = extractSvg(tester);
      final loader = extractLoader(tester);
      expect(loader.assetName, equals(AppAssets.greyboardLogo));
      expect(svg.colorFilter, isNull);
    });

    testWidgets(
      'uses monochrome hierarchy SVG tinted via SvgTheme across dark & signature themes',
      (tester) async {
        final cases = <(String, ThemeData, Color)>[
          ('OLED Dark', AppTheme.oledTheme, AppColors.oledTextPrimary),
          (
            'Midnight Nordic',
            AppTheme.midnightNordicTheme,
            AppColors.midnightNordicStep6,
          ),
          (
            'Obsidian Plum',
            AppTheme.obsidianPlumTheme,
            AppColors.obsidianPlumStep6,
          ),
          (
            'Warm Espresso',
            AppTheme.warmEspressoTheme,
            AppColors.warmEspressoStep6,
          ),
        ];

        for (final (_, themeData, expectedColor) in cases) {
          await tester.pumpWidget(
            wrapLogo(themeData, const AppBrandLogo(size: 52)),
          );
          await tester.pumpAndSettle();

          final svg = extractSvg(tester);
          final loader = extractLoader(tester);
          expect(
            loader.assetName,
            equals(AppAssets.greyboardMonochromeHierarchyLogo),
          );
          expect(loader.theme?.currentColor, equals(expectedColor));
          expect(svg.colorFilter, isNull);
        }
      },
    );

    testWidgets(
      'uses monochrome hierarchy SVG with colorOverride even on Light theme',
      (tester) async {
        await tester.pumpWidget(
          wrapLogo(
            AppTheme.lightTheme,
            const AppBrandLogo(size: 32, colorOverride: Colors.white),
          ),
        );
        await tester.pumpAndSettle();

        final svg = extractSvg(tester);
        final loader = extractLoader(tester);
        expect(
          loader.assetName,
          equals(AppAssets.greyboardMonochromeHierarchyLogo),
        );
        expect(loader.theme?.currentColor, equals(Colors.white));
        expect(svg.colorFilter, isNull);
      },
    );

    testWidgets(
      'uses single-color SVG for micro sizes (<= 24) and monochromeSingleColor',
      (tester) async {
        await tester.pumpWidget(
          wrapLogo(AppTheme.lightTheme, const AppBrandLogo(size: 20)),
        );
        await tester.pumpAndSettle();

        var svg = extractSvg(tester);
        var loader = extractLoader(tester);
        expect(loader.assetName, equals(AppAssets.greyboardSingleColorLogo));
        expect(loader.theme?.currentColor, equals(AppColors.lightTextPrimary));
        expect(svg.colorFilter, isNull);

        await tester.pumpWidget(
          wrapLogo(
            AppTheme.oledTheme,
            const AppBrandLogo(
              size: 40,
              monochromeSingleColor: true,
              colorOverride: Colors.amber,
            ),
          ),
        );
        await tester.pumpAndSettle();

        svg = extractSvg(tester);
        loader = extractLoader(tester);
        expect(loader.assetName, equals(AppAssets.greyboardSingleColorLogo));
        expect(loader.theme?.currentColor, equals(Colors.amber));
        expect(svg.colorFilter, isNull);
      },
    );
  });
}
