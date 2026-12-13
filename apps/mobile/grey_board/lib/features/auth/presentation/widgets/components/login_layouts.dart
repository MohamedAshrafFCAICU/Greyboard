import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/theme.dart';

class LoginMobileLayout extends StatelessWidget {
  final Widget formContent;

  const LoginMobileLayout({required this.formContent, super.key});

  @override
  Widget build(BuildContext context) {
    return formContent;
  }
}

class LoginTabletLayout extends StatelessWidget {
  final Widget formContent;

  const LoginTabletLayout({required this.formContent, super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: formContent,
        ),
      ),
    );
  }
}

class LoginDesktopLayout extends StatelessWidget {
  final Widget heroPanel;
  final Widget formContent;

  const LoginDesktopLayout({
    required this.heroPanel,
    required this.formContent,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1000),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 5, child: heroPanel),
            const SizedBox(width: AppSpacing.xl),
            Expanded(flex: 6, child: formContent),
          ],
        ),
      ),
    );
  }
}
