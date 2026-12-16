import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/app_header_badge.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../bloc/assignment_submissions_bloc.dart';
import '../bloc/assignment_submissions_event.dart';
import '../bloc/assignment_submissions_state.dart';
import '../utils/classwork_ui_helper.dart';
import '../utils/plagiarism_report_parser.dart';
import 'classwork_skeleton.dart';
import 'plagiarism_report_sections.dart';

/// Tier-1 memory-only modal bottom sheet displaying the plagiarism risk gauge,
/// instructor `isCheated` override, structured `reportJson` breakdown, and
/// collapsible `220ms` raw JSON viewer.
class PlagiarismReportSheet extends StatefulWidget {
  final AssignmentSubmissionsBloc bloc;
  final String submissionId;

  const PlagiarismReportSheet({
    super.key,
    required this.bloc,
    required this.submissionId,
  });

  static Future<void> show(
    BuildContext context, {
    required AssignmentSubmissionsBloc bloc,
    required String submissionId,
  }) async {
    final l10n = context.l10n;
    await AppEditorSheet.show<void>(
      context: context,
      title: l10n.classworkPlagiarismReportTitle,
      child: PlagiarismReportSheet(bloc: bloc, submissionId: submissionId),
    );
  }

  @override
  State<PlagiarismReportSheet> createState() => _PlagiarismReportSheetState();
}

class _PlagiarismReportSheetState extends State<PlagiarismReportSheet> {
  bool _rawExpanded = false;

  @override
  void initState() {
    super.initState();
    widget.bloc.add(AssignmentPlagiarismReportRequested(widget.submissionId));
  }

  @override
  void dispose() {
    if (!widget.bloc.isClosed) {
      widget.bloc.add(const AssignmentPlagiarismReportCleared());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return BlocProvider<AssignmentSubmissionsBloc>.value(
      value: widget.bloc,
      child: BlocConsumer<AssignmentSubmissionsBloc, AssignmentSubmissionsState>(
        listenWhen: (prev, curr) =>
            prev.actionTimestamp != curr.actionTimestamp ||
            prev.accessRevoked != curr.accessRevoked,
        listener: (context, state) {
          if (state.accessRevoked) {
            Navigator.of(context).pop();
            return;
          }
          if (state.plagiarismStatusUpdated) {
            SnackBarUtils.showSuccess(
              context,
              l10n.classworkPlagiarismStatusUpdatedToast,
            );
            if (!widget.bloc.isClosed) {
              widget.bloc.add(const AssignmentSubmissionsFeedbackCleared());
            }
            return;
          }
          if (state.actionError != null && state.actionError!.isNotEmpty) {
            SnackBarUtils.showError(
              context,
              ClassworkUiHelper.resolveError(
                state.actionErrorCode,
                state.actionError,
                l10n,
              ),
            );
            if (!widget.bloc.isClosed) {
              widget.bloc.add(const AssignmentSubmissionsFeedbackCleared());
            }
          }
        },
        builder: (context, state) {
          final report = state.plagiarismReport;
          final parsed = report != null
              ? PlagiarismReportParser.tryParse(report.reportJson)
              : null;

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: state.isLoadingReport && report == null
                      ? const PlagiarismReportSkeleton()
                      : state.reportNotReady
                      ? Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const AppHeaderBadge(icon: AppIcons.pendingSync),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                l10n.classworkReportNotReadyTitle,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs + 2),
                              Text(
                                l10n.classworkReportNotReadyMessage,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        )
                      : state.reportError != null && report == null
                      ? EmptyStateIndicator(
                          icon: AppIcons.statusError,
                          title: l10n.classworkSubmissionsLoadErrorTitle,
                          message: state.reportError!,
                          actionText: l10n.retry,
                          onAction: () => widget.bloc.add(
                            AssignmentPlagiarismReportRequested(
                              widget.submissionId,
                            ),
                          ),
                        )
                      : report == null
                      ? const SizedBox.shrink()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PlagiarismRiskGaugeCard(
                              rawRiskScore: report.riskScore,
                              category: report.category,
                              rawConfidence: report.confidence,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppContentCard(
                              padding: EdgeInsets.zero,
                              child: SwitchListTile.adaptive(
                                key: const Key('plagiarism_cheated_switch'),
                                title: Text(
                                  l10n.classworkInstructorOverrideLabel,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  report.isCheated
                                      ? l10n.classworkFlaggedAsCheatedStatus
                                      : l10n.classworkNotCheatedStatus,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: report.isCheated
                                        ? theme.colorScheme.error
                                        : theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                value: report.isCheated,
                                onChanged:
                                    (state.canMutate &&
                                        !state.isUpdatingPlagiarism)
                                    ? (v) => widget.bloc.add(
                                        AssignmentPlagiarismStatusToggled(
                                          submissionId: widget.submissionId,
                                          isCheated: v,
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                            if (parsed != null) ...[
                              const SizedBox(height: AppSpacing.md),
                              PlagiarismParsedAnalysisView(parsed: parsed),
                            ],
                            if (report.reportJson.trim().isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.md),
                              AppContentCard(
                                padding: EdgeInsets.zero,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    InkWell(
                                      key: const Key('plagiarism_raw_toggle'),
                                      onTap: () => setState(
                                        () => _rawExpanded = !_rawExpanded,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.all(
                                          AppSpacing.md,
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(AppIcons.code, size: 18),
                                            const SizedBox(
                                              width: AppSpacing.sm,
                                            ),
                                            Expanded(
                                              child: Text(
                                                l10n.classworkRawJsonToggleLabel,
                                                style: theme
                                                    .textTheme
                                                    .labelLarge
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                            ),
                                            AnimatedRotation(
                                              turns: _rawExpanded
                                                  ? (isRtl ? -0.25 : 0.25)
                                                  : 0.0,
                                              duration: const Duration(
                                                milliseconds: 220,
                                              ),
                                              curve: Curves.easeOutCubic,
                                              child: const Icon(
                                                AppIcons.chevronForward,
                                                size: 18,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    AnimatedSize(
                                      duration: const Duration(
                                        milliseconds: 220,
                                      ),
                                      curve: Curves.easeOutCubic,
                                      alignment: AlignmentDirectional.topCenter,
                                      child: ClipRect(
                                        child: _rawExpanded
                                            ? Padding(
                                                padding:
                                                    const EdgeInsets.fromLTRB(
                                                      AppSpacing.md,
                                                      0,
                                                      AppSpacing.md,
                                                      AppSpacing.md,
                                                    ),
                                                child: Container(
                                                  padding: const EdgeInsets.all(
                                                    AppSpacing.sm + 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: theme
                                                        .colorScheme
                                                        .surfaceContainerHighest
                                                        .withValues(alpha: 0.5),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          AppSpacing.radiusSm,
                                                        ),
                                                  ),
                                                  child: SelectableText(
                                                    PlagiarismReportParser.prettyFormatJson(
                                                      report.reportJson,
                                                    ),
                                                    style: theme
                                                        .textTheme
                                                        .bodySmall
                                                        ?.copyWith(
                                                          fontFamily:
                                                              'monospace',
                                                        ),
                                                  ),
                                                ),
                                              )
                                            : const SizedBox.shrink(),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: AppActionButton(
                  key: const Key('plagiarism_close_button'),
                  label: l10n.close,
                  variant: AppButtonVariant.outline,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
