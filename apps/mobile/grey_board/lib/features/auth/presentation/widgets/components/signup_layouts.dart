import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/theme.dart';

class SignupMobileLayout extends StatelessWidget {
  final Widget formContent;

  const SignupMobileLayout({required this.formContent, super.key});

  @override
  Widget build(BuildContext context) {
    return formContent;
  }
}

class SignupTabletLayout extends StatelessWidget {
  final Widget formContent;

  const SignupTabletLayout({required this.formContent, super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: formContent,
      ),
    );
  }
}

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
          Expanded(flex: 7, child: formContent),
        ],
      ),
    );
  }
}
