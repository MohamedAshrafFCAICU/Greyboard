import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import 'app_selection_modal.dart';

/// Reusable dropdown trigger that opens AppSelectionModal.
class AppDropdown<T> extends StatelessWidget {
  final String? label;
  final String hintText;
  final T? value;
  final List<SelectionItem<T>> items;
  final ValueChanged<T> onChanged;
  final bool enableSearch;
  final bool enabled;
  final String? errorText;
  final Key? triggerKey;

  const AppDropdown({
    super.key,
    this.label,
    required this.hintText,
    required this.value,
    required this.items,
    required this.onChanged,
    this.enableSearch = true,
    this.enabled = true,
    this.errorText,
    this.triggerKey,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isOled = theme.scaffoldBackgroundColor == AppColors.oledBackground;

    final selectedItem = items.where((i) => i.value == value).firstOrNull;

    final hasError = errorText != null && errorText!.trim().isNotEmpty;
    final fill = isOled
        ? AppColors.oledSurface
        : (isDark
              ? theme.colorScheme.surfaceContainer
              : AppColors.lightInputFill);
    final border = hasError
        ? theme.colorScheme.error
        : (isOled
              ? AppColors.oledBorder
              : (isDark ? theme.colorScheme.outline : AppColors.lightBorder));
    final primaryText = isOled
        ? AppColors.oledTextPrimary
        : (isDark ? theme.colorScheme.onSurface : AppColors.lightTextPrimary);
    final secondaryText = isOled
        ? AppColors.oledTextSecondary
        : (isDark
              ? theme.colorScheme.onSurfaceVariant
              : AppColors.lightTextSecondary);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(
            label!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.0,
              fontWeight: FontWeight.w500,
              color: primaryText.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Opacity(
          opacity: enabled ? 1.0 : 0.6,
          child: InkWell(
            key: triggerKey,
            onTap: !enabled
                ? null
                : () async {
                    FocusScope.of(context).unfocus();
                    final result = await AppSelectionModal.show<T>(
                      context: context,
                      title: label ?? hintText,
                      items: items,
                      selectedValue: value,
                      enableSearch: enableSearch,
                    );
                    if (result != null) {
                      onChanged(result);
                    }
                  },
            borderRadius: BorderRadius.circular(14.0),
            child: Container(
              constraints: const BoxConstraints(minHeight: 52.0),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.md,
                vertical: 14.0,
              ),
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(14.0),
                border: Border.all(color: border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      selectedItem?.label ?? hintText,
                      style: TextStyle(
                        fontSize: 15.5,
                        color: selectedItem != null
                            ? primaryText
                            : secondaryText,
                        fontWeight: selectedItem != null
                            ? FontWeight.w500
                            : FontWeight.normal,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(AppIcons.chevronDown, size: 18.0, color: secondaryText),
                ],
              ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Text(
            errorText!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }
}
