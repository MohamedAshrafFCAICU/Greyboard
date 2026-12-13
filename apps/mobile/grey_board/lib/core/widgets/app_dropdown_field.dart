import 'package:material_ui/material_ui.dart';

/// A standardized, responsive dropdown field that matches [AppTextField] in
/// layout, external label hierarchy, and border styling.
///
/// Ensures single-line ellipsis truncation (`isExpanded: true`) and guards
/// against unmatched dropdown values to prevent Flutter framework assertions.
class AppDropdownField<T> extends StatelessWidget {
  final String? label;
  final String? labelText;
  final String? hint;
  final String? hintText;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? Function(T?)? validator;
  final Widget? prefixIcon;
  final IconData? prefixIconData;
  final double borderRadius;
  final double width;
  final EdgeInsetsGeometry padding;
  final bool enabled;
  final bool isExpanded;
  final DropdownButtonBuilder? selectedItemBuilder;
  final String? helperText;
  final TextStyle? helperStyle;

  const AppDropdownField({
    super.key,
    this.label,
    this.labelText,
    this.hint,
    this.hintText,
    this.value,
    required this.items,
    this.onChanged,
    this.validator,
    this.prefixIcon,
    this.prefixIconData,
    this.borderRadius = 14.0,
    this.width = double.infinity,
    this.padding = const EdgeInsets.symmetric(vertical: 8),
    this.enabled = true,
    this.isExpanded = true,
    this.selectedItemBuilder,
    this.helperText,
    this.helperStyle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Safeguard: if value is non-null but not present in items, fallback to null
    // to prevent Flutter's DropdownButton assertion:
    // 'There should be exactly one item with [DropdownButton]'s value: ...'
    final safeValue =
        (value != null && items.any((item) => item.value == value))
        ? value
        : null;

    final effectivePrefix =
        prefixIcon ??
        (prefixIconData != null ? Icon(prefixIconData, size: 20) : null);

    final effectiveLabel = label ?? labelText;
    final effectiveHint = hint ?? hintText;

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(borderRadius),
      borderSide: BorderSide(color: theme.dividerColor),
    );

    final errorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(borderRadius),
      borderSide: BorderSide(color: theme.colorScheme.error),
    );

    final focusedErrorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(borderRadius),
      borderSide: BorderSide(color: theme.colorScheme.error, width: 1.5),
    );

    return Padding(
      padding: padding,
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (effectiveLabel != null) ...[
              Text(
                effectiveLabel,
                style: TextStyle(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
            ],
            DropdownButtonFormField<T>(
              key: ValueKey(safeValue),
              initialValue: safeValue,
              borderRadius: BorderRadius.circular(borderRadius),
              dropdownColor: theme.cardColor,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontSize: 15.5,
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w500,
              ),
              iconEnabledColor: theme.colorScheme.onSurfaceVariant,
              items: items.map((item) {
                // Ensure the child text inside items has maxLines: 1, TextOverflow.ellipsis, and theme-reactive color
                final child = item.child;
                return DropdownMenuItem<T>(
                  key: item.key,
                  value: item.value,
                  enabled: item.enabled,
                  alignment: item.alignment,
                  child: DefaultTextStyle.merge(
                    style: TextStyle(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                    child: child is Text
                        ? Text(
                            child.data ?? '',
                            style: (child.style ?? const TextStyle()).copyWith(
                              color: theme.colorScheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          )
                        : child,
                  ),
                );
              }).toList(),
              onChanged: enabled ? onChanged : null,
              validator: validator,
              isExpanded: isExpanded,
              selectedItemBuilder:
                  selectedItemBuilder ??
                  (context) {
                    return items.map((item) {
                      final child = item.child;
                      return Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: DefaultTextStyle.merge(
                          style: TextStyle(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                          child: child is Text
                              ? Text(
                                  child.data ?? '',
                                  style:
                                      (child.style ??
                                              theme.textTheme.bodyMedium)
                                          ?.copyWith(
                                            color: theme.colorScheme.onSurface,
                                          ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                )
                              : child,
                        ),
                      );
                    }).toList();
                  },
              hint: effectiveHint != null
                  ? Text(
                      effectiveHint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.inputDecorationTheme.hintStyle,
                    )
                  : null,
              decoration: InputDecoration(
                helperText: helperText,
                helperStyle: helperStyle,
                prefixIcon: effectivePrefix,
                border: border,
                enabledBorder: border,
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                  borderSide: BorderSide(
                    color: theme.colorScheme.primary,
                    width: 1.5,
                  ),
                ),
                errorBorder: errorBorder,
                focusedErrorBorder: focusedErrorBorder,
                constraints: const BoxConstraints(minHeight: 52),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
