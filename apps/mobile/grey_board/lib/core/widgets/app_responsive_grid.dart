import 'package:material_ui/material_ui.dart';

class AppResponsiveGridBuilder extends StatelessWidget {
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double? maxCrossAxisExtent;
  final int? crossAxisCount;
  final double crossAxisSpacing;
  final double mainAxisSpacing;
  final EdgeInsetsGeometry padding;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  const AppResponsiveGridBuilder({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.maxCrossAxisExtent,
    this.crossAxisCount,
    this.crossAxisSpacing = 16,
    this.mainAxisSpacing = 16,
    this.padding = EdgeInsets.zero,
    this.shrinkWrap = false,
    this.physics,
  }) : assert(
         maxCrossAxisExtent != null || crossAxisCount != null,
         'Must provide either maxCrossAxisExtent or crossAxisCount',
       );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        int cols;
        if (crossAxisCount != null) {
          cols = crossAxisCount!;
        } else {
          cols =
              ((width + crossAxisSpacing) /
                      (maxCrossAxisExtent! + crossAxisSpacing))
                  .floor()
                  .clamp(1, 10);
        }

        final rowCount = (itemCount / cols).ceil();

        return ListView.separated(
          shrinkWrap: shrinkWrap,
          physics: physics ?? const AlwaysScrollableScrollPhysics(),
          padding: padding,
          itemCount: rowCount,
          separatorBuilder: (_, _) => SizedBox(height: mainAxisSpacing),
          itemBuilder: (context, rowIndex) {
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int i = 0; i < cols; i++) ...[
                    if (i > 0) SizedBox(width: crossAxisSpacing),
                    Expanded(
                      child: (rowIndex * cols + i) < itemCount
                          ? itemBuilder(context, rowIndex * cols + i)
                          : const SizedBox(),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class AppResponsiveGrid extends StatelessWidget {
  final List<Widget> children;
  final double? maxCrossAxisExtent;
  final int? crossAxisCount;
  final double crossAxisSpacing;
  final double mainAxisSpacing;
  final EdgeInsetsGeometry padding;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  const AppResponsiveGrid({
    super.key,
    required this.children,
    this.maxCrossAxisExtent,
    this.crossAxisCount,
    this.crossAxisSpacing = 16,
    this.mainAxisSpacing = 16,
    this.padding = EdgeInsets.zero,
    this.shrinkWrap = false,
    this.physics,
  }) : assert(
         maxCrossAxisExtent != null || crossAxisCount != null,
         'Must provide either maxCrossAxisExtent or crossAxisCount',
       );

  @override
  Widget build(BuildContext context) {
    return AppResponsiveGridBuilder(
      itemCount: children.length,
      itemBuilder: (context, index) => children[index],
      maxCrossAxisExtent: maxCrossAxisExtent,
      crossAxisCount: crossAxisCount,
      crossAxisSpacing: crossAxisSpacing,
      mainAxisSpacing: mainAxisSpacing,
      padding: padding,
      shrinkWrap: shrinkWrap,
      physics: physics,
    );
  }
}
