import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../l10n/l10n_extension.dart';
import '../layout_manager/app_layout.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../widgets/glass_container.dart';
import '../widgets/swap_theme_icon.dart';

/// Clean authentication container with transparent AppBar chrome and soft keyboard clearance.
class AuthAppShell extends StatelessWidget {
  const AuthAppShell({
    required this.child,
    super.key,
    this.title,
    this.showBackButton = true,
    this.onBack,
    this.maxWidth = 480,
    this.useGlassCard = true,
    this.centerOnMobile = false,
    this.scrollController,
  });

  final Widget child;
  final String? title;
  final bool showBackButton;
  final VoidCallback? onBack;
  final double maxWidth;
  final bool useGlassCard;
  final bool centerOnMobile;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final showCard = useGlassCard && !isMobile;
    final topPad = isMobile ? AppSpacing.sm : AppSpacing.md;
    final bottomPad = AppLayout.bottomSafeClearance(context);
    final canNavigateBack =
        onBack != null ||
        (GoRouter.maybeOf(context)?.canPop() ?? Navigator.of(context).canPop());

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: showBackButton && canNavigateBack
            ? IconButton(
                icon: const Icon(AppIcons.arrowBack, size: 22),
                color: theme.colorScheme.onSurface,
                tooltip: context.l10n.backButtonTooltip,
                onPressed: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  if (onBack != null) {
                    onBack!();
                    return;
                  }
                  final router = GoRouter.maybeOf(context);
                  if (router != null && router.canPop()) {
                    router.pop();
                  } else if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  }
                },
              )
            : null,
        title: !isMobile && title != null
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
        top: true,
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final minInnerHeight = (constraints.maxHeight - topPad - bottomPad)
                .clamp(0.0, double.infinity);

            return SingleChildScrollView(
              controller: scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsetsDirectional.only(
                start: AppSpacing.lg,
                end: AppSpacing.lg,
                top: topPad,
                bottom: bottomPad,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: minInnerHeight),
                child: Align(
                  alignment: (!isMobile || centerOnMobile)
                      ? AppLayout.opticalCenterAlignment
                      : Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxWidth),
                    child: showCard
                        ? GlassContainer(
                            padding: const EdgeInsets.all(AppSpacing.xl),
                            child: child,
                          )
                        : child,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
