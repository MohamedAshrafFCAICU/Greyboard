import 'package:material_ui/material_ui.dart';

/// Mobile (`< 600px`) layout for account security flows (`/change-email`,
/// `/change-password`).
class SecurityFormMobileLayout extends StatelessWidget {
  final Widget content;

  const SecurityFormMobileLayout({super.key, required this.content});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: content,
    );
  }
}
