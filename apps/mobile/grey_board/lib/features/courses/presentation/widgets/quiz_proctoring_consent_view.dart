import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_header_badge.dart';
import '../../domain/entities/course_quiz.dart';
import '../utils/quiz_ui_helper.dart';

/// Single authoritative pre-quiz anti-cheat camera recording consent view.
class QuizProctoringConsentView extends StatelessWidget {
  final CourseQuiz? summary;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const QuizProctoringConsentView({
    super.key,
    required this.summary,
    required this.onCancel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final bullets = <({IconData icon, String text})>[
      (icon: AppIcons.videocam, text: l10n.classworkQuizConsentBulletVideoOnly),
      (icon: AppIcons.upload, text: l10n.classworkQuizConsentBulletUpload),
      (
        icon: AppIcons.statusWarning,
        text: l10n.classworkQuizConsentBulletLeaveScreen,
      ),
    ];

    return Align(
      alignment: AppLayout.opticalCenterAlignment,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppLayout.subScreenBottomClearance(context),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: AppContentCard(
            key: const Key('quiz_proctoring_consent_card'),
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Center(
                  child: AppHeaderBadge.solidCircle(icon: AppIcons.videocam),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.classworkQuizProctoringConsentTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (summary != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${summary!.title} · ${l10n.classworkQuizDurationMinutes(summary!.durationMinutes)}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.classworkQuizProctoringConsentSubtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm + 2),
                for (var i = 0; i < bullets.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.sm),
                  _ConsentBulletRow(
                    icon: bullets[i].icon,
                    text: bullets[i].text,
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                AppActionButton(
                  key: const Key('quiz_consent_confirm_button'),
                  label: l10n.classworkQuizConsentConfirmAction,
                  icon: AppIcons.videocam,
                  onPressed: onConfirm,
                ),
                const SizedBox(height: AppSpacing.sm),
                AppActionButton(
                  key: const Key('quiz_consent_cancel_button'),
                  label: l10n.cancel,
                  variant: AppButtonVariant.outline,
                  onPressed: onCancel,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ConsentBulletRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _ConsentBulletRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm + 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 18, color: theme.colorScheme.primary),
          ),
          const SizedBox(width: AppSpacing.sm + 2),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

/// Keeps `QuizUiHelper` import referenced cleanly for future metadata extensions.
String formatQuizConsentEndPreview(DateTime utc, String locale) =>
    QuizUiHelper.formatEndTime(utc, locale);
