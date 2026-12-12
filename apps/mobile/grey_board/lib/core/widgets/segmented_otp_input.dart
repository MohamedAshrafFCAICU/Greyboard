import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// 6-digit segmented OTP input with tabular figures, responsive sizing, and 80dp scrollPadding.
class SegmentedOtpInput extends StatefulWidget {
  const SegmentedOtpInput({
    super.key,
    this.length = 6,
    this.onCompleted,
    this.onChanged,
  });

  final int length;
  final ValueChanged<String>? onCompleted;
  final ValueChanged<String>? onChanged;

  @override
  State<SegmentedOtpInput> createState() => _SegmentedOtpInputState();
}

class _SegmentedOtpInputState extends State<SegmentedOtpInput> {
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(widget.length, (_) => TextEditingController());
    _focusNodes = List.generate(widget.length, (index) {
      final node = FocusNode();
      node.onKeyEvent = (focusNode, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.backspace &&
            _controllers[index].text.isEmpty &&
            index > 0) {
          _focusNodes[index - 1].requestFocus();
          _controllers[index - 1].clear();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      };
      return node;
    });
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final focusNode in _focusNodes) {
      focusNode.dispose();
    }
    super.dispose();
  }

  String get _otp => _controllers.map((c) => c.text).join();

  void _onChanged(int index, String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');

    if (digits.length >= widget.length) {
      // Full 6-digit OTP pasted or autofilled across all boxes
      for (var i = 0; i < widget.length; i++) {
        _controllers[i].text = digits[i];
      }
      FocusScope.of(context).unfocus();
    } else if (digits.length > 1) {
      // Check if typing a replacement digit into an occupied box
      final previousVal = _controllers[index].text;
      if (digits.length == 2 &&
          previousVal.isNotEmpty &&
          digits.contains(previousVal)) {
        final newChar = digits.replaceFirst(previousVal, '');
        _controllers[index].text = newChar.isNotEmpty
            ? newChar[0]
            : digits[digits.length - 1];
        if (index < widget.length - 1) {
          _focusNodes[index + 1].requestFocus();
        } else {
          _focusNodes[index].unfocus();
        }
      } else {
        // Multi-digit snippet pasted starting at index
        for (var i = 0; i < digits.length && (index + i) < widget.length; i++) {
          _controllers[index + i].text = digits[i];
        }
        final nextIndex = (index + digits.length) < widget.length
            ? index + digits.length
            : widget.length - 1;
        if (index + digits.length >= widget.length) {
          FocusScope.of(context).unfocus();
        } else {
          _focusNodes[nextIndex].requestFocus();
        }
      }
    } else if (digits.isNotEmpty) {
      _controllers[index].text = digits;
      if (index < widget.length - 1) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
      }
    } else {
      _controllers[index].text = '';
    }

    final currentOtp = _otp;
    widget.onChanged?.call(currentOtp);
    if (currentOtp.length == widget.length) {
      widget.onCompleted?.call(currentOtp);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOled = theme.isOled;
    final isDark = theme.isDark;

    final Color fill;
    final Color border;
    final Color textColor;
    final Color focusedBorderColor;

    if (isOled) {
      fill = AppColors.oledInputFill;
      border = AppColors.oledBorder;
      textColor = AppColors.oledTextPrimary;
      focusedBorderColor = theme.colorScheme.primary;
    } else if (isDark) {
      fill = theme.colorScheme.surfaceContainer;
      border = theme.colorScheme.outline;
      textColor = theme.colorScheme.onSurface;
      focusedBorderColor = theme.colorScheme.primary;
    } else {
      fill = AppColors.lightInputFill;
      border = AppColors.lightBorder;
      textColor = AppColors.lightTextPrimary;
      focusedBorderColor = theme.colorScheme.primary;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final double totalHorizontalGaps = (widget.length - 1) * 6.0;
        const double maxBoxWidth = 46.0;
        final double boxWidth =
            ((availableWidth - totalHorizontalGaps) / widget.length).clamp(
              32.0,
              maxBoxWidth,
            );
        final double boxHeight = (boxWidth * 1.18).clamp(44.0, 54.0);
        final double gap = widget.length > 1
            ? ((availableWidth - (boxWidth * widget.length)) /
                      (widget.length - 1))
                  .clamp(2.0, 8.0)
            : 0.0;

        // Use LTR directionality for numeric OTP boxes to preserve index 0..5 order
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
                  child: TextField(
                    controller: _controllers[index],
                    focusNode: _focusNodes[index],
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    // Rule 3.4: 80dp bottom scrollPadding for IME clearance
                    scrollPadding: const EdgeInsets.only(
                      bottom: 80.0,
                      top: 20.0,
                    ),
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: TextStyle(
                      fontSize: (boxWidth * 0.48).clamp(18.0, 22.0),
                      fontWeight: FontWeight.bold,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: textColor,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      filled: true,
                      fillColor: fill,
                      contentPadding: EdgeInsets.zero,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
                        borderSide: BorderSide(color: border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
                        borderSide: BorderSide(color: border),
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
                    onChanged: (val) => _onChanged(index, val),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
