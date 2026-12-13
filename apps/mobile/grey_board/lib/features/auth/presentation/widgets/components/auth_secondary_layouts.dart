import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/theme.dart';

class AuthSecondaryMobileLayout extends StatelessWidget {
  final Widget content;

  const AuthSecondaryMobileLayout({required this.content, super.key});

  @override
  Widget build(BuildContext context) {
    return content;
  }
}

class AuthSecondaryTabletLayout extends StatelessWidget {
  final Widget content;

  const AuthSecondaryTabletLayout({required this.content, super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: content,
      ),
    );
  }
}

class AuthSecondaryDesktopLayout extends StatelessWidget {
  final Widget heroPanel;
  final Widget content;

  const AuthSecondaryDesktopLayout({
    required this.heroPanel,
    required this.content,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1020),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 5, child: heroPanel),
            const SizedBox(width: AppSpacing.xl),
            Expanded(flex: 6, child: content),
          ],
        ),
      ),
    );
  }
}
