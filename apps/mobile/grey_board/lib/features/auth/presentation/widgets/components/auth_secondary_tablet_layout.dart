import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/theme.dart';
import '../../../../../core/widgets/glass_container.dart';

/// Tablet (`600px–1023px`) layout for secondary auth flows, framing content
/// in a centered [GlassContainer] card.
class AuthSecondaryTabletLayout extends StatelessWidget {
  final Widget content;

  const AuthSecondaryTabletLayout({required this.content, super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: GlassContainer(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: content,
        ),
      ),
    );
  }
}
