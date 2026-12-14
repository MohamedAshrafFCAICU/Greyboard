import 'package:material_ui/material_ui.dart';

/// Mobile (`< 600px`) layout for secondary auth flows (Forgot Password,
/// Confirm Email, Reset Password, Complete Profile).
class AuthSecondaryMobileLayout extends StatelessWidget {
  final Widget content;

  const AuthSecondaryMobileLayout({required this.content, super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: content,
      ),
    );
  }
}
