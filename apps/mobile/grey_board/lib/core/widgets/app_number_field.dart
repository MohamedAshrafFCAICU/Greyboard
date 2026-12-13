import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n_extension.dart';
import '../utils/arabic_number_utils.dart';

/// [TextInputFormatter] that converts Eastern Arabic (`٠-٩`), Persian
/// (`۰-۹`), and Arabic decimal (`٫`) characters into canonical ASCII digits
/// (`0-9`, `.`) on input while enforcing numeric structure and cursor safety.
class ArabicNumberInputFormatter extends TextInputFormatter {
  const ArabicNumberInputFormatter({
    this.allowDecimal = true,
    this.allowNegative = false,
    this.maxDecimalPlaces,
    this.maxLength,
  });

  final bool allowDecimal;
  final bool allowNegative;
  final int? maxDecimalPlaces;
  final int? maxLength;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text;
    if (raw.isEmpty) {
      return newValue;
    }

    final rawExtent = newValue.selection.isValid
        ? newValue.selection.extentOffset.clamp(0, raw.length)
        : raw.length;

    final buffer = StringBuffer();
    var hasSign = false;
    var hasDecimal = false;
    var decimalDigits = 0;
    var mappedCursor = 0;
    final decimalAllowed = allowDecimal && (maxDecimalPlaces ?? 1) > 0;

    for (var i = 0; i < raw.length; i++) {
      if (maxLength != null && buffer.length >= maxLength!) {
        break;
      }

      final codeUnit = raw.codeUnitAt(i);
      final mappedDigit = ArabicNumberUtils.mapNonAsciiDigitCodeUnit(codeUnit);

      if (mappedDigit != null) {
        if (hasDecimal) {
          if (maxDecimalPlaces != null && decimalDigits >= maxDecimalPlaces!) {
            continue;
          }
          decimalDigits++;
        }
        buffer.writeCharCode(mappedDigit);
      } else if (codeUnit >= 0x30 && codeUnit <= 0x39) {
        if (hasDecimal) {
          if (maxDecimalPlaces != null && decimalDigits >= maxDecimalPlaces!) {
            continue;
          }
          decimalDigits++;
        }
        buffer.writeCharCode(codeUnit);
      } else if (codeUnit == 0x2D &&
          allowNegative &&
          !hasSign &&
          buffer.isEmpty) {
        // Minus sign '-' only permitted at index 0.
        buffer.write('-');
        hasSign = true;
      } else if ((codeUnit == 0x2E || codeUnit == 0x066B) &&
          decimalAllowed &&
          !hasDecimal) {
        // '.' or Arabic decimal separator '٫'.
        buffer.write('.');
        hasDecimal = true;
      } else {
        // Skip letters, extra separators, spaces, and thousands markers.
        continue;
      }

      if (i < rawExtent) {
        mappedCursor = buffer.length;
      }
    }

    final resultText = buffer.toString();
    final safeCursor = rawExtent <= 0
        ? 0
        : (rawExtent >= raw.length
              ? resultText.length
              : mappedCursor.clamp(0, resultText.length));

    return TextEditingValue(
      text: resultText,
      selection: TextSelection.collapsed(offset: safeCursor),
      composing: TextRange.empty,
    );
  }
}

/// Standardized numeric input field matching [AppTextField]'s visual contract
/// with built-in Arabic/Persian digit normalization, per-field numeric locks,
/// localized validation messages, and optional localized unit badges.
class AppNumberField extends StatelessWidget {
  const AppNumberField({
    super.key,
    this.controller,
    this.initialValue,
    this.label,
    this.hint,
    this.helperText,
    this.unit,
    this.prefixIcon,
    this.allowDecimal = true,
    this.allowNegative = false,
    this.maxDecimalPlaces,
    this.min,
    this.max,
    this.exclusiveMin = false,
    this.exclusiveMax = false,
    this.isRequired = true,
    this.maxLength,
    this.width = double.infinity,
    this.borderRadius = 14,
    this.padding = const EdgeInsets.symmetric(vertical: 8),
    this.compact = false,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.focusNode,
    this.autovalidateMode,
    this.textInputAction,
    this.onFieldSubmitted,
    this.onChanged,
    this.onNumberChanged,
    this.validator,
    this.requiredErrorMessage,
    this.invalidErrorMessage,
    this.minErrorMessage,
    this.maxErrorMessage,
  });

  final TextEditingController? controller;
  final String? initialValue;
  final String? label;
  final String? hint;
  final String? helperText;
  final String? unit;
  final IconData? prefixIcon;
  final bool allowDecimal;
  final bool allowNegative;
  final int? maxDecimalPlaces;
  final num? min;
  final num? max;
  final bool exclusiveMin;
  final bool exclusiveMax;
  final bool isRequired;
  final int? maxLength;
  final double width;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final bool compact;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final FocusNode? focusNode;
  final AutovalidateMode? autovalidateMode;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;
  final ValueChanged<String>? onChanged;
  final ValueChanged<num?>? onNumberChanged;
  final String? Function(num? parsedValue, String rawText)? validator;
  final String? requiredErrorMessage;
  final String? invalidErrorMessage;
  final String? minErrorMessage;
  final String? maxErrorMessage;

  num? _parseValue(String? raw) {
    if (allowDecimal) {
      return ArabicNumberUtils.tryParseDouble(raw);
    }
    return ArabicNumberUtils.tryParseInt(raw);
  }

  String _formatBound(num bound) {
    if (bound is int || bound == bound.roundToDouble()) {
      return bound.toInt().toString();
    }
    return bound.toString();
  }

  String? _validate(BuildContext context, String? raw) {
    final l10n = AppLocalizations.of(context);
    final trimmed = (raw ?? '').trim();

    if (trimmed.isEmpty) {
      if (isRequired) {
        return requiredErrorMessage ??
            l10n?.validationNumberRequired ??
            'This number is required';
      }
      if (validator != null) {
        return validator!(null, trimmed);
      }
      return null;
    }

    final parsed = _parseValue(trimmed);
    if (parsed == null) {
      return invalidErrorMessage ??
          l10n?.validationInvalidNumber ??
          'Please enter a valid number';
    }

    if (min != null) {
      if (exclusiveMin && parsed <= min!) {
        final formatted = _formatBound(min!);
        return minErrorMessage ??
            l10n?.validationGreaterThanValue(formatted) ??
            'Must be greater than $formatted';
      }
      if (!exclusiveMin && parsed < min!) {
        final formatted = _formatBound(min!);
        return minErrorMessage ??
            l10n?.validationMinValue(formatted) ??
            'Must be at least $formatted';
      }
    }

    if (max != null) {
      if (exclusiveMax && parsed >= max!) {
        final formatted = _formatBound(max!);
        return maxErrorMessage ??
            l10n?.validationLessThanValue(formatted) ??
            'Must be less than $formatted';
      }
      if (!exclusiveMax && parsed > max!) {
        final formatted = _formatBound(max!);
        return maxErrorMessage ??
            l10n?.validationMaxValue(formatted) ??
            'Cannot exceed $formatted';
      }
    }

    if (validator != null) {
      return validator!(parsed, trimmed);
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectivePadding = compact ? EdgeInsets.zero : padding;
    final effectiveRadius = compact && borderRadius == 14 ? 12.0 : borderRadius;

    final baseBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(effectiveRadius),
      borderSide: BorderSide(color: theme.dividerColor),
    );
    final focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(effectiveRadius),
      borderSide: BorderSide(color: theme.colorScheme.primary, width: 1.5),
    );
    final errorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(effectiveRadius),
      borderSide: BorderSide(color: theme.colorScheme.error),
    );
    final focusedErrorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(effectiveRadius),
      borderSide: BorderSide(color: theme.colorScheme.error, width: 1.5),
    );

    final effectiveUnit = unit?.trim();
    final hasUnit = effectiveUnit != null && effectiveUnit.isNotEmpty;

    return Padding(
      padding: effectivePadding,
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (label != null) ...[
              Text(
                label!,
                style: TextStyle(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: compact ? 6 : 8),
            ],
            TextFormField(
              controller: controller,
              initialValue: controller == null ? initialValue : null,
              focusNode: focusNode,
              autofocus: autofocus,
              enabled: enabled,
              readOnly: readOnly,
              showCursor: !readOnly,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontSize: compact ? 14.0 : 15.5,
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface,
              ),
              autovalidateMode: autovalidateMode,
              textInputAction: textInputAction,
              onFieldSubmitted: onFieldSubmitted,
              textDirection: TextDirection.ltr,
              keyboardType: TextInputType.numberWithOptions(
                decimal: allowDecimal && (maxDecimalPlaces ?? 1) > 0,
                signed: allowNegative,
              ),
              inputFormatters: [
                ArabicNumberInputFormatter(
                  allowDecimal: allowDecimal,
                  allowNegative: allowNegative,
                  maxDecimalPlaces: maxDecimalPlaces,
                  maxLength: maxLength,
                ),
              ],
              validator: (val) => _validate(context, val),
              onChanged: (val) {
                onChanged?.call(val);
                onNumberChanged?.call(_parseValue(val));
              },
              decoration: InputDecoration(
                hintText: hint,
                helperText: helperText,
                isDense: compact,
                constraints: compact
                    ? null
                    : const BoxConstraints(minHeight: 52),
                contentPadding: compact
                    ? const EdgeInsets.symmetric(horizontal: 12, vertical: 12)
                    : const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                prefixIcon: prefixIcon != null
                    ? Icon(prefixIcon, size: compact ? 18 : 20)
                    : null,
                suffixIcon: hasUnit
                    ? Padding(
                        padding: const EdgeInsetsDirectional.only(end: 10),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: compact ? 6 : 8,
                                vertical: compact ? 2 : 4,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary.withValues(
                                  alpha: 0.1,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                effectiveUnit,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : null,
                suffixIconConstraints: hasUnit
                    ? const BoxConstraints(minHeight: 0, minWidth: 0)
                    : null,
                border: baseBorder,
                enabledBorder: baseBorder,
                focusedBorder: focusedBorder,
                errorBorder: errorBorder,
                focusedErrorBorder: focusedErrorBorder,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
