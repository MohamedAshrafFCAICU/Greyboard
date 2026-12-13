import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Tight inline prompt + clickable action link rendered with [Text.rich] so
/// ambient [DefaultTextStyle], RTL directionality, and text scaling apply cleanly.
class AppInlineLink extends StatefulWidget {
  final String prompt;
  final String actionLabel;
  final VoidCallback? onTap;
  final TextAlign textAlign;

  const AppInlineLink({
    required this.prompt,
    required this.actionLabel,
    this.onTap,
    this.textAlign = TextAlign.center,
    super.key,
  });

  @override
  State<AppInlineLink> createState() => _AppInlineLinkState();
}

class _AppInlineLinkState extends State<AppInlineLink> {
  late final TapGestureRecognizer _tapRecognizer;

  @override
  void initState() {
    super.initState();
    _tapRecognizer = TapGestureRecognizer()..onTap = widget.onTap;
  }

  @override
  void didUpdateWidget(covariant AppInlineLink oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.onTap != widget.onTap) {
      _tapRecognizer.onTap = widget.onTap;
    }
  }

  @override
  void dispose() {
    _tapRecognizer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDisabled = widget.onTap == null;

    return Semantics(
      button: true,
      enabled: !isDisabled,
      label: widget.actionLabel,
      onTap: widget.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '${widget.prompt} ',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              TextSpan(
                text: widget.actionLabel,
                recognizer: isDisabled ? null : _tapRecognizer,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: isDisabled
                      ? theme.colorScheme.onSurfaceVariant
                      : theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          textAlign: widget.textAlign,
        ),
      ),
    );
  }
}
