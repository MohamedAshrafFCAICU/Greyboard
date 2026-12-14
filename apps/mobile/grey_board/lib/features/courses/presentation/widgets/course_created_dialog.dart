import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../domain/entities/create_course_result.dart';

/// Centered celebration dialog displaying the generated Join Code with one-tap
/// copy + haptic feedback and a "Go to Course" primary CTA.
///
/// Returns `true` when the user taps "Go to Course", or `false`/`null` when dismissed.
class CourseCreatedDialog {
  const CourseCreatedDialog._();

  static Future<bool> show(
    BuildContext context, {
    required CreateCourseResult result,
  }) async {
    final l10n = context.l10n;
    final goToCourse = await AppDialog.show<bool>(
      context,
      title: l10n.courseCreatedTitle,
      message: l10n.courseCreatedSubtitle(result.courseName),
      icon: AppIcons.check,
      iconColor: Colors.white,
      iconBackgroundColor: AppColors.success,
      solidIconBackground: true,
      content: _JoinCodeCopyBox(joinCode: result.generatedCode),
      actions: [
        AppDialogAction<bool>.cancel(label: l10n.close, value: false),
        AppDialogAction<bool>.primary(
          label: l10n.goToCourseAction,
          value: true,
        ),
      ],
    );
    return goToCourse ?? false;
  }
}

class _JoinCodeCopyBox extends StatelessWidget {
  final String joinCode;

  const _JoinCodeCopyBox({required this.joinCode});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final isOled = theme.isOled;

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: isOled
            ? AppColors.oledInputFill
            : (theme.isDark
                  ? theme.colorScheme.surfaceContainer
                  : AppColors.lightInputFill),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.joinCodeLabel,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: SelectableText(
                  '\u2066$joinCode\u2069',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontFamily: 'JetBrainsMono',
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.8,
                  ),
                ),
              ),
              AppActionButton(
                key: const Key('course_created_copy_code_button'),
                label: l10n.copyCodeAction,
                icon: AppIcons.copy,
                variant: AppButtonVariant.secondary,
                isFullWidth: false,
                height: 38,
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: joinCode));
                  await HapticFeedback.lightImpact();
                  if (context.mounted) {
                    SnackBarUtils.showSuccess(context, l10n.copiedToast);
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
