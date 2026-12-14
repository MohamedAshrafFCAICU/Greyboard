import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/theme.dart';
import '../../../../../core/widgets/app_content_card.dart';

/// Desktop / landscape-tablet (`>= 1024px`) centered card layout capped at
/// `maxWidth: 1200` for account security flows.
class SecurityFormDesktopLayout extends StatelessWidget {
  final Widget content;

  const SecurityFormDesktopLayout({super.key, required this.content});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1200),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: AppContentCard(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: content,
          ),
        ),
      ),
    );
  }
}
