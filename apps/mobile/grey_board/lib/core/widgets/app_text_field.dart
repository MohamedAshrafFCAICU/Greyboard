import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// Reusable text field with 80dp bottom scrollPadding for IME clearance (Rule 3.4).
class AppTextField extends StatelessWidget {
  final String? label;
  final String? hintText;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FormFieldValidator<String>? validator;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final int maxLines;
  final bool readOnly;
  final VoidCallback? onTap;

  const AppTextField({
    super.key,
    this.label,
    this.hintText,
    this.controller,
    this.focusNode,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.validator,
    this.prefixIcon,
    this.suffixIcon,
    this.maxLines = 1,
    this.readOnly = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOled = theme.isOled;
    final isDark = theme.isDark;

    final Color fill;
    final Color border;
    final Color labelColor;
    final Color focusedBorderColor;

    if (isOled) {
      fill = AppColors.oledInputFill;
      border = AppColors.oledBorder;
      labelColor = AppColors.oledTextPrimary;
      focusedBorderColor = theme.colorScheme.primary;
    } else if (isDark) {
      fill = theme.colorScheme.surfaceContainer;
      border = theme.colorScheme.outline;
      labelColor = theme.colorScheme.onSurface;
      focusedBorderColor = theme.colorScheme.primary;
    } else {
      fill = AppColors.lightInputFill;
      border = AppColors.lightBorder;
      labelColor = AppColors.lightTextPrimary;
      focusedBorderColor = theme.colorScheme.primary;
    }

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
              fontWeight: FontWeight.w600,
              color: labelColor,
            ),
          ),
          const SizedBox(height: AppSpacing.xs + 2),
        ],
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          onChanged: onChanged,
          onFieldSubmitted: onSubmitted,
          validator: validator,
          readOnly: readOnly,
          onTap: onTap,
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          maxLines: maxLines,
          // Rule 3.4 Mandated IME bottom clearance
          scrollPadding: const EdgeInsets.only(bottom: 80.0, top: 20.0),
          decoration: InputDecoration(
            filled: true,
            fillColor: fill,
            hintText: hintText,
            prefixIcon: prefixIcon,
            suffixIcon: suffixIcon,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 4,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              borderSide: BorderSide(color: border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              borderSide: BorderSide(color: border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              borderSide: BorderSide(color: focusedBorderColor, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
