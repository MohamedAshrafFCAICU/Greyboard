import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/theme.dart';
import '../../../../../core/widgets/app_content_card.dart';

/// Tablet (`600px–1023px`) card layout for account security flows.
class SecurityFormTabletLayout extends StatelessWidget {
  final Widget content;

  const SecurityFormTabletLayout({super.key, required this.content});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 540),
      child: AppContentCard(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: content,
      ),
    );
  }
}
