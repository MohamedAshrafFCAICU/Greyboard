import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import 'app_modal_bottom_sheet.dart';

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
    return showAppModalBottomSheet<T>(
      context: context,
      builder: (ctx) =>
          AppEditorSheet(title: title, trailing: trailing, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppBottomSheetSurface(
      maxHeightFactor: 0.9,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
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
    );
  }
}
