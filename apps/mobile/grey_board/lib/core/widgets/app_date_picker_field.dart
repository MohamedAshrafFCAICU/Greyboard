import 'package:material_ui/material_ui.dart';

import '../constants/country_dial_constants.dart';
import '../theme/theme.dart';

/// Standardized `52dp` date-picker trigger field matching [AppTextField] and
/// [AppDropdown] ergonomics, Light/OLED contrast, and `\u2066YYYY-MM-DD\u2069`
/// LTR isolation.
class AppDatePickerField extends StatelessWidget {
  final String label;
  final String hint;
  final DateTime? selectedDate;
  final String? errorText;
  final bool enabled;
  final VoidCallback? onTap;
  final Key? fieldKey;

  const AppDatePickerField({
    super.key,
    required this.label,
    required this.hint,
    required this.selectedDate,
    this.errorText,
    this.enabled = true,
    this.onTap,
    this.fieldKey,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOled = theme.isOled;
    final isDark = theme.isDark;
    final hasError = errorText != null && errorText!.trim().isNotEmpty;

    final fill = isOled
        ? AppColors.oledInputFill
        : (isDark
              ? theme.colorScheme.surfaceContainer
              : AppColors.lightInputFill);
    final borderColor = hasError
        ? theme.colorScheme.error
        : (isOled
              ? AppColors.oledBorder
              : (isDark ? theme.colorScheme.outline : AppColors.lightBorder));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.0,
            fontWeight: FontWeight.w500,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Opacity(
          opacity: enabled ? 1.0 : 0.6,
          child: InkWell(
            key: fieldKey,
            onTap: enabled ? onTap : null,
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
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  Icon(
                    AppIcons.calendarFill,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      selectedDate != null
                          ? '\u2066${CountryDialConstants.formatIsoDate(selectedDate!)}\u2069'
                          : hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontSize: 15.5,
                        color: selectedDate != null
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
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
