import 'package:material_ui/material_ui.dart';

/// A polished, non-dismissible modal dialog that displays a descriptive loading
/// state with an animated spinner, primary title, and optional status message.
class ProcessingDialog extends StatelessWidget {
  final String title;
  final String? message;

  const ProcessingDialog({super.key, required this.title, this.message});

  /// Displays a non-dismissible [ProcessingDialog] while executing [task],
  /// then automatically dismisses the dialog and returns the task's result.
  static Future<T> run<T>(
    BuildContext context, {
    required String title,
    String? message,
    required Future<T> Function() task,
  }) async {
    if (!context.mounted) {
      return await task();
    }

    BuildContext? dialogContext;
    bool isComplete = false;

    // Show non-dismissible modal dialog
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (ctx) {
        dialogContext = ctx;
        if (isComplete) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (ctx.mounted) {
              Navigator.of(ctx, rootNavigator: true).pop();
            }
          });
        }
        return PopScope(
          canPop: false,
          child: ProcessingDialog(title: title, message: message),
        );
      },
    );

    try {
      return await task();
    } finally {
      isComplete = true;
      if (dialogContext != null && dialogContext!.mounted) {
        Navigator.of(dialogContext!, rootNavigator: true).pop();
      }
    }
  }

  /// Manually shows the non-dismissible [ProcessingDialog].
  static Future<void> show(
    BuildContext context, {
    required String title,
    String? message,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (ctx) => PopScope(
        canPop: false,
        child: ProcessingDialog(title: title, message: message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Dialog(
      backgroundColor: theme.scaffoldBackgroundColor,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: theme.colorScheme.primary.withValues(alpha: 0.2),
          width: 1.2,
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      theme.colorScheme.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    if (message != null && message!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        message!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.textTheme.bodySmall?.color?.withValues(
                            alpha: 0.75,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
