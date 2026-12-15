import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../constants/app_assets.dart';

/// Official Greyboard brand emblem adapting cleanly across Light, OLED Dark,
/// and Signature themes using layered vector SVGs.
class AppBrandLogo extends StatelessWidget {
  final double size;
  final Color? colorOverride;
  final bool monochromeSingleColor;

  const AppBrandLogo({
    this.size = 52,
    this.colorOverride,
    this.monochromeSingleColor = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resolvedColor = colorOverride ?? theme.colorScheme.onSurface;

    if (size <= 24 || monochromeSingleColor) {
      return SvgPicture.asset(
        AppAssets.greyboardSingleColorLogo,
        width: size,
        height: size,
        fit: BoxFit.contain,
        theme: SvgTheme(currentColor: resolvedColor),
      );
    }

    if (theme.brightness == Brightness.light && colorOverride == null) {
      return SvgPicture.asset(
        AppAssets.greyboardLogo,
        width: size,
        height: size,
        fit: BoxFit.contain,
      );
    }

    return SvgPicture.asset(
      AppAssets.greyboardMonochromeHierarchyLogo,
      width: size,
      height: size,
      fit: BoxFit.contain,
      theme: SvgTheme(currentColor: resolvedColor),
    );
  }
}
