import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/theme.dart';
import '../../../../../core/widgets/glass_container.dart';

/// Desktop / landscape-tablet (`>= 1024px`) split hero + glass card layout
/// for the registration screen.
class SignupDesktopLayout extends StatelessWidget {
  final Widget heroPanel;
  final Widget formContent;

  const SignupDesktopLayout({
    required this.heroPanel,
    required this.formContent,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1120),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 4, child: heroPanel),
          const SizedBox(width: AppSpacing.xl),
          Expanded(
            flex: 7,
            child: GlassContainer(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: formContent,
            ),
          ),
        ],
      ),
    );
  }
}
