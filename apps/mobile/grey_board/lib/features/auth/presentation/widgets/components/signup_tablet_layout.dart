import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/theme.dart';
import '../../../../../core/widgets/glass_container.dart';

/// Tablet (`600px–1023px`) layout for the registration screen, framing the
/// multi-step form inside a centered [GlassContainer] card.
class SignupTabletLayout extends StatelessWidget {
  final Widget formContent;

  const SignupTabletLayout({required this.formContent, super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: GlassContainer(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: formContent,
        ),
      ),
    );
  }
}
