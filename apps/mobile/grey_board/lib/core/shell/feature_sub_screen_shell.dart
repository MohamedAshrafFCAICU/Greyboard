import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/layout_manager/app_layout.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/swap_theme_icon.dart';

/// Shared page shell for secondary / sub-screens inside `lib/features/`.
///
/// Centralizes [Scaffold] and [AppBar] chrome (back navigation with mandatory
/// focus dismissal, title/icon/widget slot, leading action slot, and global
/// language/theme toggles) so feature screens stay purely declarative.
class FeatureSubScreenShell extends StatelessWidget {
  const FeatureSubScreenShell({
    super.key,
    required this.body,
    this.title,
    this.titleIcon,
    this.titleAccentColor,
    this.titleWidget,
    this.leadingActions = const [],
    this.showUtilityActions = true,
    this.showBackButton = true,
    this.onBack,
    this.isStandalone = true,
    this.centerContent = false,
    this.enableScroll = true,
    this.hideMobileTitle = false,
    this.showAppBar = true,
    this.elevation,
    this.resizeToAvoidBottomInset,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
  });

  final Widget body;
  final String? title;
  final IconData? titleIcon;
  final Color? titleAccentColor;
  final Widget? titleWidget;
  final List<Widget> leadingActions;
  final bool showUtilityActions;
  final bool showBackButton;
  final VoidCallback? onBack;
  final bool isStandalone;
  final bool centerContent;
  final bool enableScroll;
  final bool hideMobileTitle;
  final bool showAppBar;
  final double? elevation;
  final bool? resizeToAvoidBottomInset;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;

  /// Builds the unified AppBar rounded tinted icon badge + 8px gap + title text.
  static Widget buildAccentTitle({
    required BuildContext context,
    required IconData icon,
    Color? accentColor,
    required String title,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final iconColor = accentColor ?? theme.colorScheme.primary;
    final iconFill = iconColor.withValues(alpha: isDark ? 0.18 : 0.12);
    final titleStyle = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.bold,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final showIcon =
            !constraints.hasBoundedWidth || constraints.maxWidth >= 56.0;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showIcon) ...[
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: iconFill,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
            Flexible(
              child: Text(
                title,
                style: titleStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        );
      },
    );
  }

  void _handleBack(BuildContext context) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (onBack != null) {
      onBack!();
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    if (GoRouter.maybeOf(context) != null) {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!isStandalone) {
      return body;
    }

    final titleStyle = Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.bold);
    final Widget? resolvedTitle =
        titleWidget ??
        (title != null
            ? (titleIcon != null
                  ? buildAccentTitle(
                      context: context,
                      icon: titleIcon!,
                      accentColor: titleAccentColor,
                      title: title!,
                    )
                  : Text(
                      title!,
                      style: titleStyle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ))
            : null);

    final List<Widget> resolvedActions = [
      ...leadingActions,
      if (showUtilityActions) ...const [
        SwapThemeIcon(),
        SizedBox(width: AppSpacing.xs),
      ],
    ];

    final isNarrowMultiAction =
        MediaQuery.sizeOf(context).width < 360 && resolvedActions.length >= 4;
    final List<Widget> effectiveActions = isNarrowMultiAction
        ? resolvedActions
              .map(
                (w) => IconButtonTheme(
                  data: IconButtonThemeData(
                    style: IconButton.styleFrom(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      minimumSize: const Size(36, 36),
                      padding: const EdgeInsets.all(6),
                    ),
                  ),
                  child: w,
                ),
              )
              .toList(growable: false)
        : resolvedActions;

    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final effectiveTitle = (hideMobileTitle && isMobile) ? null : resolvedTitle;
    final topPad = isMobile ? AppSpacing.md : AppSpacing.xl;

    final Widget resolvedBody = (centerContent && enableScroll)
        ? LayoutBuilder(
            builder: (ctx, constraints) {
              final bottomPad = AppLayout.subScreenBottomClearance(ctx);
              final minInnerHeight =
                  (constraints.maxHeight - topPad - bottomPad).clamp(
                    0.0,
                    double.infinity,
                  );
              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.lg,
                  topPad,
                  AppSpacing.lg,
                  bottomPad,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: minInnerHeight),
                  child: Align(
                    alignment: AppLayout.opticalCenterAlignment,
                    child: body,
                  ),
                ),
              );
            },
          )
        : body;

    return Scaffold(
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
      appBar: showAppBar
          ? AppBar(
              elevation: elevation,
              automaticallyImplyLeading: false,
              leadingWidth: isNarrowMultiAction ? 44.0 : null,
              titleSpacing: isNarrowMultiAction ? 4.0 : null,
              actionsPadding: isNarrowMultiAction
                  ? const EdgeInsetsDirectional.only(end: 2.0)
                  : null,
              leading: showBackButton
                  ? IconButton(
                      icon: const Icon(AppIcons.arrowBack),
                      tooltip: context.l10n.backButtonTooltip,
                      onPressed: () => _handleBack(context),
                    )
                  : null,
              title: effectiveTitle,
              actions: effectiveActions.isEmpty ? null : effectiveActions,
            )
          : null,
      body: SafeArea(top: showAppBar, bottom: false, child: resolvedBody),
    );
  }
}
