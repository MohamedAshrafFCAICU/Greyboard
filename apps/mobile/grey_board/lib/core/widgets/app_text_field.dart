import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// Reusable text field with 52–54dp ergonomics, 80dp bottom scrollPadding
/// for IME clearance (Rule 3.4), and multiline expansion support.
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
  final ValueChanged<String>? onFieldSubmitted;
  final VoidCallback? onEditingComplete;
  final FormFieldValidator<String>? validator;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final int maxLines;
  final int? minLines;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final bool hideCounter;
  final bool readOnly;
  final bool enabled;
  final bool autofocus;
  final String? errorText;
  final Iterable<String>? autofillHints;
  final VoidCallback? onTap;
  final TextStyle? textStyle;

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
    this.onFieldSubmitted,
    this.onEditingComplete,
    this.validator,
    this.prefixIcon,
    this.suffixIcon,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.inputFormatters,
    this.hideCounter = false,
    this.readOnly = false,
    this.enabled = true,
    this.autofocus = false,
    this.errorText,
    this.autofillHints,
    this.onTap,
    this.textStyle,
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

    final radius = BorderRadius.circular(14.0);
    final effectiveStyle =
        textStyle ??
        theme.textTheme.bodyLarge?.copyWith(
          fontSize: 15.5,
          fontWeight: FontWeight.w500,
          color: theme.colorScheme.onSurface,
        );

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
              color: labelColor.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          style: effectiveStyle,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          onChanged: onChanged,
          onFieldSubmitted: onFieldSubmitted ?? onSubmitted,
          onEditingComplete: onEditingComplete,
          validator: validator,
          readOnly: readOnly,
          enabled: enabled,
          autofocus: autofocus,
          autofillHints: autofillHints,
          onTap: onTap,
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          maxLines: maxLines,
          minLines: minLines,
          maxLength: maxLength,
          inputFormatters: inputFormatters,
          buildCounter: hideCounter
              ? (
                  _, {
                  required currentLength,
                  required isFocused,
                  required maxLength,
                }) => null
              : null,
          textAlignVertical: maxLines == 1
              ? TextAlignVertical.center
              : TextAlignVertical.top,
          // Rule 3.4 Mandated IME bottom clearance
          scrollPadding: const EdgeInsets.only(bottom: 80.0, top: 20.0),
          decoration: InputDecoration(
            filled: true,
            fillColor: fill,
            hintText: hintText,
            errorText: errorText,
            errorMaxLines: 2,
            prefixIcon: prefixIcon,
            suffixIcon: suffixIcon,
            constraints: const BoxConstraints(minHeight: 52.0),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 44.0,
              minHeight: 52.0,
            ),
            suffixIconConstraints: const BoxConstraints(
              minWidth: 44.0,
              minHeight: 52.0,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 15.0,
            ),
            border: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: focusedBorderColor, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: theme.colorScheme.error),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(
                color: theme.colorScheme.error,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
