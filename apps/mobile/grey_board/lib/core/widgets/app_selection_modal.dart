import 'package:material_ui/material_ui.dart';

import '../l10n/l10n_extension.dart';
import '../layout_manager/app_layout.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import 'app_search_bar.dart';

class SelectionItem<T> {
  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;

  const SelectionItem({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
  });
}

/// Generic selection sheet with search filtering and 0ms instantaneous selection.
class AppSelectionModal<T> extends StatefulWidget {
  final String title;
  final List<SelectionItem<T>> items;
  final T? selectedValue;
  final ValueChanged<T> onSelected;
  final bool enableSearch;

  const AppSelectionModal({
    super.key,
    required this.title,
    required this.items,
    this.selectedValue,
    required this.onSelected,
    this.enableSearch = true,
  });

  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    required List<SelectionItem<T>> items,
    T? selectedValue,
    bool enableSearch = true,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AppSelectionModal<T>(
        title: title,
        items: items,
        selectedValue: selectedValue,
        enableSearch: enableSearch,
        onSelected: (val) {
          Navigator.of(ctx).pop(val);
        },
      ),
    );
  }

  @override
  State<AppSelectionModal<T>> createState() => _AppSelectionModalState<T>();
}

class _AppSelectionModalState<T> extends State<AppSelectionModal<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final topPadding = MediaQuery.viewPaddingOf(context).top;
    final availableHeight = size.height - viewInsetsBottom - topPadding;
    final rawMaxHeight = availableHeight * 0.88;
    final maxHeight = rawMaxHeight < 180.0 ? 180.0 : rawMaxHeight;

    final filteredItems = _query.isEmpty
        ? widget.items
        : widget.items.where((i) {
            final l = i.label.toLowerCase();
            final s = i.subtitle?.toLowerCase() ?? '';
            final q = _query.toLowerCase();
            return l.contains(q) || s.contains(q);
          }).toList();

    return Padding(
      padding: EdgeInsets.only(top: topPadding, bottom: viewInsetsBottom),
      child: Material(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusGlass),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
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
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(AppIcons.clear, size: 20),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              if (widget.enableSearch)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: AppSearchBar(
                    hintText: context.l10n.searchHint,
                    onSearch: (q) => setState(() => _query = q),
                  ),
                ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: EdgeInsets.only(
                    bottom: viewInsetsBottom > 0
                        ? AppSpacing.md
                        : AppLayout.bottomSafeClearance(context),
                  ),
                  itemCount: filteredItems.length,
                  itemBuilder: (ctx, index) {
                    final item = filteredItems[index];
                    final isSelected = item.value == widget.selectedValue;

                    return ListTile(
                      leading: item.icon != null ? Icon(item.icon) : null,
                      title: Text(
                        item.label,
                        style: TextStyle(
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                      ),
                      subtitle: item.subtitle != null
                          ? Text(item.subtitle!)
                          : null,
                      trailing: isSelected
                          ? Icon(
                              AppIcons.check,
                              color: Theme.of(context).colorScheme.primary,
                            )
                          : null,
                      onTap: () => widget.onSelected(item.value),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
