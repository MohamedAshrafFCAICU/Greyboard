import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../l10n/l10n_extension.dart';
import '../layout_manager/app_layout.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../widgets/glass_container.dart';
import '../widgets/swap_theme_icon.dart';

/// Clean authentication container with Liquid Glass styling and soft keyboard clearance.
class AuthAppShell extends StatelessWidget {
  const AuthAppShell({
    required this.child,
    super.key,
    this.title,
    this.showBackButton = true,
  });

  final Widget child;
  final String? title;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leadingWidth: 56,
        leading: showBackButton && context.canPop()
            ? Center(
                child: Tooltip(
                  message: context.l10n.backButtonTooltip,
                  child: Material(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(
                      AppSpacing.radiusSm + 2,
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusSm + 2,
                      ),
                      onTap: () => context.pop(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusSm + 2,
                          ),
                          border: Border.all(
                            color: theme.dividerColor,
                            width: 1.0,
                          ),
                        ),
                        child: const Icon(AppIcons.arrowBack, size: 20),
                      ),
                    ),
                  ),
                ),
              )
            : null,
        title: title != null
            ? Text(
                title!,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              )
            : null,
        actions: const [
          SwapThemeIcon(),
          SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                left: AppSpacing.lg,
                right: AppSpacing.lg,
                top: AppSpacing.md,
                bottom: AppLayout.bottomSafeClearance(context),
              ),
              child: GlassContainer(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
