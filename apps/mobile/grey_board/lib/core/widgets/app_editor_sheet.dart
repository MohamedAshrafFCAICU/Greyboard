import 'package:material_ui/material_ui.dart';

import '../layout_manager/app_layout.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';

/// Modal bottom sheet container for create/edit forms (Rule 3.5).
///
/// Enforces:
/// - Maximum height constrained to 90% of viewport.
/// - useRootNavigator: true so it floats above floating navigation docks.
/// - Never nests an internal SingleChildScrollView; allows flexible body layout.
class AppEditorSheet extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;

  const AppEditorSheet({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
  });

  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    required Widget child,
    Widget? trailing,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) =>
          AppEditorSheet(title: title, trailing: trailing, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final topPadding = MediaQuery.viewPaddingOf(context).top;
    final rawMaxHeight = (size.height - viewInsetsBottom - topPadding) * 0.9;
    final maxHeight = rawMaxHeight < 180.0 ? 180.0 : rawMaxHeight;
    final isTablet = size.width >= 600;
    final bottomClearance = viewInsetsBottom > 0
        ? AppSpacing.md
        : AppLayout.bottomSafeClearance(context, base: AppSpacing.md);

    return Padding(
      padding: EdgeInsets.only(top: topPadding, bottom: viewInsetsBottom),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          constraints: BoxConstraints(
            maxHeight: maxHeight,
            maxWidth: isTablet ? 600 : double.infinity,
          ),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppSpacing.radiusGlass),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.only(bottom: bottomClearance),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle
                Container(
                  margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.black12,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(AppIcons.clear, size: 20),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      ?trailing,
                    ],
                  ),
                ),
                const Divider(height: 1),
                Flexible(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
