import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/theme.dart';

/// Mobile (`< 600px`) layout for the multi-step registration screen.
class SignupMobileLayout extends StatelessWidget {
  final Widget formContent;

  const SignupMobileLayout({required this.formContent, super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: formContent,
        ),
      ),
    );
  }
}
