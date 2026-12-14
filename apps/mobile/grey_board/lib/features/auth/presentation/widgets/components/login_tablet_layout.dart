import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/theme.dart';
import '../../../../../core/widgets/glass_container.dart';

/// Tablet (`600px–1023px`) layout for the login screen, framing the form in a
/// centered [GlassContainer] card.
class LoginTabletLayout extends StatelessWidget {
  final Widget formContent;

  const LoginTabletLayout({required this.formContent, super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: GlassContainer(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: formContent,
          ),
        ),
      ),
    );
  }
}
