import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_search_bar.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../bloc/quiz_submissions_event.dart';
import '../bloc/quiz_submissions_state.dart';

/// Monochrome overview header for [QuizSubmissionsScreen]:
/// 3-metric stat strip, Publish Grades action/badge, compact search bar,
/// and status filter pills (`All` / `Graded` / `Pending`).
class QuizSubmissionsHeader extends StatelessWidget {
  final QuizSubmissionsState state;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<QuizSubmissionFilter> onFilterChanged;
  final VoidCallback onPublishPressed;

  const QuizSubmissionsHeader({
    super.key,
    required this.state,
    required this.searchController,
    required this.onSearchChanged,
    required this.onFilterChanged,
    required this.onPublishPressed,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final quiz = state.quiz;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppContentCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _StatMetric(
                      label: l10n.classworkSubmissionsSubmittedStat,
                      value: state.submittedCount,
                    ),
                  ),
                  const _StatDivider(),
                  Expanded(
                    child: _StatMetric(
                      label: l10n.classworkSubmissionsGradedStat,
                      value: state.gradedCount,
                    ),
                  ),
                  const _StatDivider(),
                  Expanded(
                    child: _StatMetric(
                      label: l10n.classworkSubmissionsPendingStat,
                      value: state.pendingCount,
                    ),
                  ),
                ],
              ),
              if (quiz != null && state.course != null) ...[
                const SizedBox(height: AppSpacing.md),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.md),
                if (state.isPublished)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: AppStatusBadge(
                      key: const Key('quiz_submissions_published_badge'),
                      label: l10n.classworkPublishedBadge,
                      icon: AppIcons.checkmarkCircle,
                      variant: AppStatusBadgeVariant.success,
                    ),
                  )
                else
                  AppActionButton(
                    key: const Key('quiz_submissions_publish_button'),
                    label: l10n.classworkPublishGradesAction,
                    loadingLabel: l10n.classworkPublishingGradesAction,
                    icon: AppIcons.publish,
                    isLoading: state.isPublishing,
                    onPressed: state.canPublish && !state.isPublishing
                        ? onPublishPressed
                        : null,
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppSearchBar(
          key: const Key('quiz_submissions_search_bar'),
          controller: searchController,
          hintText: l10n.classworkSubmissionsSearchHint,
          debounceDuration: const Duration(milliseconds: 160),
          minLength: 1,
          minHeight: 44.0,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 10.0,
          ),
          onSearch: onSearchChanged,
        ),
        const SizedBox(height: AppSpacing.sm + 2),
        Wrap(
          spacing: AppSpacing.xs + 2,
          runSpacing: AppSpacing.xs,
          children: [
            _FilterPill(
              buttonKey: const Key('quiz_submissions_filter_all'),
              label: l10n.classworkSubmissionsFilterAll,
              selected: state.filter == QuizSubmissionFilter.all,
              onTap: () => onFilterChanged(QuizSubmissionFilter.all),
            ),
            _FilterPill(
              buttonKey: const Key('quiz_submissions_filter_graded'),
              label: l10n.classworkSubmissionsFilterGraded,
              selected: state.filter == QuizSubmissionFilter.graded,
              onTap: () => onFilterChanged(QuizSubmissionFilter.graded),
            ),
            _FilterPill(
              buttonKey: const Key('quiz_submissions_filter_pending'),
              label: l10n.classworkSubmissionsFilterPending,
              selected: state.filter == QuizSubmissionFilter.pending,
              onTap: () => onFilterChanged(QuizSubmissionFilter.pending),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatMetric extends StatelessWidget {
  final String label;
  final int value;

  const _StatMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '\u2066$value\u2069',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 28,
      color: Theme.of(context).dividerColor,
    );
  }
}

class _FilterPill extends StatelessWidget {
  final Key buttonKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.buttonKey,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOled = theme.isOled;
    final bg = selected
        ? theme.colorScheme.primary
        : (isOled ? AppColors.oledCard : theme.colorScheme.surfaceContainerLow);
    final fg = selected
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.onSurfaceVariant;
    final borderColor = selected
        ? theme.colorScheme.primary
        : (isOled ? AppColors.oledBorder : theme.dividerColor);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: buttonKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(20.0),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 34.0),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(color: borderColor),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: fg,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
