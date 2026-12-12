import 'package:material_ui/material_ui.dart';

/// Responsive layout dispatcher allocating Mobile, Tablet, and Desktop widget trees.
///
/// Breakpoints:
/// - Mobile: < 600px
/// - Tablet: 600px - 1023px
/// - Desktop: >= 1024px
class AdaptiveLayoutManager extends StatelessWidget {
  const AdaptiveLayoutManager({
    super.key,
    required this.mobileLayout,
    required this.tabletLayout,
    required this.desktopLayout,
  });

  /// WidgetBuilder callbacks used to prevent eager instantiation of inactive viewport trees.
  final WidgetBuilder mobileLayout;
  final WidgetBuilder tabletLayout;
  final WidgetBuilder desktopLayout;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 600) {
          return mobileLayout(context);
        } else if (constraints.maxWidth < 1024) {
          return tabletLayout(context);
        } else {
          return desktopLayout(context);
        }
      },
    );
  }
}
