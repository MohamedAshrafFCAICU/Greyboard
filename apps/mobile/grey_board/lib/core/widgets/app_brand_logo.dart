import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../constants/app_assets.dart';

/// Official Greyboard brand emblem rendered bare from SVG so its built-in
/// inset rounded badge sits crisply on both Light and OLED surfaces.
class AppBrandLogo extends StatelessWidget {
  final double size;

  const AppBrandLogo({this.size = 52, super.key});

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      AppAssets.greyboardLogo,
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }
}
