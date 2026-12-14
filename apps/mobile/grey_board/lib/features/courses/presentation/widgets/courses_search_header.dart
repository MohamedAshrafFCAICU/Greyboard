import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_search_bar.dart';

/// Responsive search bar header (plus optional trailing CTA) capped at
/// `maxWidth: 1200` on desktop without using `MediaQuery.sizeOf` in screens.
class CoursesSearchHeader extends StatelessWidget {
  final Key searchBarKey;
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onSearch;
  final Widget? trailing;

  const CoursesSearchHeader({
    super.key,
    required this.searchBarKey,
    required this.controller,
    required this.hintText,
    required this.onSearch,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isDesktop = width >= 1024;
        final horizontalPad = width < 600 ? AppSpacing.md : AppSpacing.lg;

        final searchBar = AppSearchBar(
          key: searchBarKey,
          controller: controller,
          hintText: hintText,
          onSearch: onSearch,
        );

        final row = Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            horizontalPad,
            AppSpacing.sm,
            horizontalPad,
            AppSpacing.sm,
          ),
          child: trailing == null
              ? searchBar
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: searchBar),
                    const SizedBox(width: AppSpacing.sm),
                    trailing!,
                  ],
                ),
        );

        if (!isDesktop) return row;

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: row,
          ),
        );
      },
    );
  }
}
