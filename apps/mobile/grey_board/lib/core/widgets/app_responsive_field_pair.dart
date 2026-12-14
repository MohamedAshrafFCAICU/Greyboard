import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

/// Renders two form fields either side-by-side in a [Row] or stacked in a
/// [Column] with uniform spacing.
class AppResponsiveFieldPair extends StatelessWidget {
  final bool sideBySide;
  final Widget first;
  final Widget second;
  final double spacing;

  const AppResponsiveFieldPair({
    super.key,
    required this.sideBySide,
    required this.first,
    required this.second,
    this.spacing = AppSpacing.md,
  });

  @override
  Widget build(BuildContext context) {
    if (!sideBySide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          first,
          SizedBox(height: spacing),
          second,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        SizedBox(width: spacing),
        Expanded(child: second),
      ],
    );
  }
}
