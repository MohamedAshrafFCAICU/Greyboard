import 'package:material_ui/material_ui.dart';

import '../l10n/l10n_extension.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import 'app_modal_bottom_sheet.dart';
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
    return showAppModalBottomSheet<T>(
      context: context,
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

    final filteredItems = _query.isEmpty
        ? widget.items
        : widget.items.where((i) {
            final l = i.label.toLowerCase();
            final s = i.subtitle?.toLowerCase() ?? '';
            final q = _query.toLowerCase();
            return l.contains(q) || s.contains(q);
          }).toList();

    return AppBottomSheetSurface(
      maxHeightFactor: 0.88,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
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
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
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
                  subtitle: item.subtitle != null ? Text(item.subtitle!) : null,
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
    );
  }
}
