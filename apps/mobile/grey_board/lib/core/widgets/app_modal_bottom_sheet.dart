import 'package:material_ui/material_ui.dart';

import '../layout_manager/app_layout.dart';
import '../theme/theme.dart';

/// Opens a Greyboard modal bottom sheet with global barrier tap-to-dismiss,
/// drag-to-dismiss, safe-area awareness outside the sheet, and centered
/// `600dp` max width on tablet/desktop viewports.
///
/// Use this helper paired with [AppBottomSheetSurface] instead of calling raw
/// `showModalBottomSheet` directly so transparent padding or unconstrained
/// `Align` widgets never swallow [ModalBarrier] taps above the sheet.
Future<T?> showAppModalBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isDismissible = true,
  bool enableDrag = true,
  Color? barrierColor,
}) {
  final width = MediaQuery.sizeOf(context).width;
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    backgroundColor: Colors.transparent,
    barrierColor: barrierColor,
    constraints: BoxConstraints(maxWidth: width >= 600 ? 600 : double.infinity),
    builder: builder,
  );
}

/// Content-hugging bottom sheet surface anchored flush above the soft keyboard.
///
/// Places keyboard `viewInsets.bottom` padding inside the opaque [Material]
/// card and uses `mainAxisSize: MainAxisSize.min` so every dimmed pixel above
/// (and beside on wide screens) hits [ModalBarrier] cleanly.
class AppBottomSheetSurface extends StatelessWidget {
  final Widget child;
  final double maxHeightFactor;
  final EdgeInsetsGeometry? contentPadding;
  final bool showDragHandle;

  const AppBottomSheetSurface({
    super.key,
    required this.child,
    this.maxHeightFactor = 0.9,
    this.contentPadding,
    this.showDragHandle = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final topPadding = MediaQuery.viewPaddingOf(context).top;

    final bottomClearance = viewInsetsBottom > 0
        ? AppSpacing.md
        : AppLayout.bottomSafeClearance(context, base: AppSpacing.md);

    final maxSafeHeight =
        (size.height - topPadding - viewInsetsBottom - bottomClearance).clamp(
          0.0,
          size.height,
        );
    final minClamp = maxSafeHeight < 180.0 ? maxSafeHeight : 180.0;
    final maxContentHeight = (maxSafeHeight * maxHeightFactor).clamp(
      minClamp,
      maxSafeHeight,
    );

    return Material(
      color: theme.scaffoldBackgroundColor,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppSpacing.radiusGlass),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.only(bottom: viewInsetsBottom + bottomClearance),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxContentHeight),
          child: Padding(
            padding: contentPadding ?? EdgeInsets.zero,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showDragHandle)
                  Center(
                    child: Container(
                      margin: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white24 : Colors.black12,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                Flexible(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
