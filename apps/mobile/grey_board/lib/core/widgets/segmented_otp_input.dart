import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/arabic_number_utils.dart';

/// Responsive, RTL-safe 6-digit segmented OTP input with `ArabicNumberUtils`
/// normalization, clipboard paste extraction, and error shake feedback.
class SegmentedOtpInput extends StatefulWidget {
  final int length;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;
  final String? Function(String raw)? pasteExtractor;
  final bool enabled;
  final bool hasError;
  final bool autofocus;

  const SegmentedOtpInput({
    super.key,
    this.length = 6,
    this.onChanged,
    this.onCompleted,
    this.pasteExtractor,
    this.enabled = true,
    this.hasError = false,
    this.autofocus = true,
  });

  @override
  State<SegmentedOtpInput> createState() => SegmentedOtpInputState();
}

class SegmentedOtpInputState extends State<SegmentedOtpInput>
    with SingleTickerProviderStateMixin {
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;
  late final AnimationController _shakeController;
  late final Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(widget.length, (_) => TextEditingController());
    _focusNodes = List.generate(widget.length, (index) {
      final node = FocusNode();
      node.onKeyEvent = (_, event) => _handleKeyEvent(index, event);
      return node;
    });
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _shakeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _shakeController, curve: Curves.easeOut));
  }

  @override
  void didUpdateWidget(covariant SegmentedOtpInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hasError && !oldWidget.hasError) {
      triggerErrorShake();
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  /// Triggers a subtle horizontal shake animation on invalid OTP entry.
  void triggerErrorShake() {
    if (!mounted) return;
    _shakeController.forward(from: 0.0);
  }

  /// Silently clears all cells without triggering [onChanged] or [onCompleted].
  void clear({bool requestFocus = true}) {
    for (final controller in _controllers) {
      controller.clear();
    }
    if (requestFocus && _focusNodes.isNotEmpty) {
      _focusNodes[0].requestFocus();
    } else {
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }

  /// Programmatically populates digits (normalized via [ArabicNumberUtils]).
  void setCode(String raw, {bool notify = true}) {
    final extracted = _extractDigits(raw);
    if (extracted.isEmpty) return;

    for (var i = 0; i < widget.length; i++) {
      _controllers[i].text = i < extracted.length ? extracted[i] : '';
    }

    if (extracted.length >= widget.length) {
      FocusManager.instance.primaryFocus?.unfocus();
    } else if (_focusNodes.isNotEmpty) {
      _focusNodes[extracted.length].requestFocus();
    }

    if (notify) {
      _notifyChanged();
    }
  }

  /// Retrieves the current concatenated OTP string.
  String get code => _controllers.map((c) => c.text).join();

  KeyEventResult _handleKeyEvent(int index, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _focusNodes[index - 1].requestFocus();
      _controllers[index - 1].clear();
      _notifyChanged();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  String _extractDigits(String raw) {
    final custom = widget.pasteExtractor?.call(raw);
    if (custom != null && custom.isNotEmpty) {
      return ArabicNumberUtils.normalizeDigits(custom)
          .replaceAll(RegExp(r'[^0-9]'), '');
    }
    return ArabicNumberUtils.normalizeDigits(raw)
        .replaceAll(RegExp(r'[^0-9]'), '');
  }

  void _onDigitChanged(int index, String value) {
    final normalizedDigits = _extractDigits(value);

    if (normalizedDigits.length >= widget.length) {
      // Full OTP pasted or autofilled
      for (var i = 0; i < widget.length; i++) {
        _controllers[i].text = normalizedDigits[i];
      }
      _focusNodes[widget.length - 1].unfocus();
      _notifyChanged();
      return;
    }

    if (value.length > 1) {
      // Check if replacing an existing digit inside an occupied cell
      if (normalizedDigits.length == 2) {
        final replaced = normalizedDigits.substring(
          normalizedDigits.length - 1,
        );
        _controllers[index].value = TextEditingValue(
          text: replaced,
          selection: const TextSelection.collapsed(offset: 1),
        );
        if (index < widget.length - 1) {
          _focusNodes[index + 1].requestFocus();
        } else {
          _focusNodes[index].unfocus();
        }
        _notifyChanged();
        return;
      }

      // Multi-digit snippet pasted starting at [index]
      if (normalizedDigits.isEmpty) {
        _controllers[index].clear();
        _notifyChanged();
        return;
      }

      for (
        var i = 0;
        i < normalizedDigits.length && (index + i) < widget.length;
        i++
      ) {
        _controllers[index + i].text = normalizedDigits[i];
      }
      if (index + normalizedDigits.length >= widget.length) {
        _focusNodes[widget.length - 1].unfocus();
      } else {
        _focusNodes[index + normalizedDigits.length].requestFocus();
      }
      _notifyChanged();
      return;
    }

    if (normalizedDigits.isNotEmpty) {
      final digit = normalizedDigits[0];
      if (_controllers[index].text != digit) {
        _controllers[index].value = TextEditingValue(
          text: digit,
          selection: const TextSelection.collapsed(offset: 1),
        );
      }
      if (index < widget.length - 1) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
      }
    } else {
      _controllers[index].clear();
    }

    _notifyChanged();
  }

  void _notifyChanged() {
    final current = code;
    widget.onChanged?.call(current);
    if (current.length == widget.length) {
      widget.onCompleted?.call(current);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isOled =
        isDark && theme.scaffoldBackgroundColor == AppColors.oledBackground;

    final Color fill;
    final Color defaultBorder;
    final Color textColor;

    if (isOled) {
      fill = AppColors.oledInputFill;
      defaultBorder = AppColors.oledBorder;
      textColor = AppColors.oledTextPrimary;
    } else if (isDark) {
      fill =
          theme.inputDecorationTheme.fillColor ??
          theme.colorScheme.surfaceContainer;
      defaultBorder = theme.colorScheme.outline;
      textColor = theme.colorScheme.onSurface;
    } else {
      fill = theme.inputDecorationTheme.fillColor ?? AppColors.lightInputFill;
      defaultBorder = AppColors.lightBorder;
      textColor = AppColors.lightTextPrimary;
    }

    final borderColor = widget.hasError
        ? theme.colorScheme.error
        : defaultBorder;
    final focusedBorderColor = widget.hasError
        ? theme.colorScheme.error
        : theme.colorScheme.primary;

    return AnimatedBuilder(
      animation: _shakeAnimation,
      builder: (context, child) {
        final offsetX =
            math.sin(_shakeAnimation.value * math.pi * 4) *
            6.0 *
            (1.0 - _shakeAnimation.value);
        return Transform.translate(offset: Offset(offsetX, 0), child: child);
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final availableWidth = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 320.0;
          final totalMinGaps = (widget.length - 1) * 6.0;
          final boxWidth = ((availableWidth - totalMinGaps) / widget.length)
              .clamp(36.0, 48.0);
          final boxHeight = (boxWidth * 1.15).clamp(48.0, 54.0);
          final gap = widget.length > 1
              ? ((availableWidth - (boxWidth * widget.length)) /
                        (widget.length - 1))
                    .clamp(4.0, 8.0)
              : 0.0;

          // Keep OTP digits strictly LTR even when app locale is Arabic RTL.
          return Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var index = 0; index < widget.length; index++) ...[
                  if (index > 0) SizedBox(width: gap),
                  SizedBox(
                    width: boxWidth,
                    height: boxHeight,
                    child: TextFormField(
                      scrollPadding: const EdgeInsets.only(
                        bottom: 80.0,
                        top: 20.0,
                      ),
                      controller: _controllers[index],
                      focusNode: _focusNodes[index],
                      enabled: widget.enabled,
                      autofocus: widget.autofocus && index == 0,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      textInputAction: index == widget.length - 1
                          ? TextInputAction.done
                          : TextInputAction.next,
                      inputFormatters: [_OtpInputFormatter()],
                      style: AppTypography.tabularFigures(
                        base: theme.textTheme.displayLarge?.copyWith(
                          fontSize: (boxWidth * 0.48).clamp(18.0, 22.0),
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                      ),
                      decoration: InputDecoration(
                        counterText: '',
                        contentPadding: EdgeInsets.zero,
                        filled: true,
                        fillColor: fill,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusMd,
                          ),
                          borderSide: BorderSide(
                            color: borderColor,
                            width: widget.hasError ? 1.5 : 1.0,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusMd,
                          ),
                          borderSide: BorderSide(
                            color: borderColor,
                            width: widget.hasError ? 1.5 : 1.0,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusMd,
                          ),
                          borderSide: BorderSide(
                            color: focusedBorderColor,
                            width: 1.5,
                          ),
                        ),
                      ),
                      onChanged: (val) => _onDigitChanged(index, val),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Normalizes Eastern Arabic (`٠-٩`) and Persian (`۰-۹`) numerals while
/// allowing multi-character clipboard pastes to pass through to [pasteExtractor].
class _OtpInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;

    if (text.length == 1) {
      final normalized = ArabicNumberUtils.normalizeDigits(text);
      if (RegExp(r'^[0-9]$').hasMatch(normalized)) {
        return TextEditingValue(
          text: normalized,
          selection: const TextSelection.collapsed(offset: 1),
        );
      }
      return oldValue;
    }

    if (oldValue.text.length == 1 && text.length == 2) {
      final normalized = ArabicNumberUtils.normalizeDigits(text);
      final digits = normalized.replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.length == 2) {
        return TextEditingValue(
          text: digits,
          selection: TextSelection.collapsed(offset: digits.length),
        );
      }
      return oldValue;
    }

    // Multi-character paste (e.g. 6 digits or `[DEV-OTP]` log line)
    return newValue;
  }
}
