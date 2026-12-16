import 'dart:typed_data';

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
import '../bloc/quiz_submissions_bloc.dart';
import '../bloc/quiz_submissions_event.dart';
import '../bloc/quiz_submissions_state.dart';
import '../utils/cheating_report_parser.dart';
import '../utils/quiz_ui_helper.dart';
import 'cheating_report_sections.dart';
import 'cheating_violation_captures_section.dart';

/// Tier-1 RAM-only modal bottom sheet displaying the AI proctoring risk gauge,
/// suspicious behaviors, detected objects, `reportJson` breakdown, and
/// auth-gated Violation Captures gallery with tap-to-zoom preview.
class CheatingReportSheet extends StatefulWidget {
  final QuizSubmissionsBloc bloc;
  final String submissionId;

  const CheatingReportSheet({
    super.key,
    required this.bloc,
    required this.submissionId,
  });

  static Future<void> show(
    BuildContext context, {
    required QuizSubmissionsBloc bloc,
    required String submissionId,
  }) async {
    final l10n = context.l10n;
    await AppEditorSheet.show<void>(
      context: context,
      title: l10n.classworkQuizCheatingReportTitle,
      child: CheatingReportSheet(bloc: bloc, submissionId: submissionId),
    );
  }

  @override
  State<CheatingReportSheet> createState() => _CheatingReportSheetState();
}

class _CheatingReportSheetState extends State<CheatingReportSheet> {
  bool _rawExpanded = false;

  @override
  void initState() {
    super.initState();
    widget.bloc.add(QuizCheatingReportRequested(widget.submissionId));
  }

  @override
  void dispose() {
    if (!widget.bloc.isClosed) {
      widget.bloc.add(const QuizCheatingReportCleared());
    }
    super.dispose();
  }

  Future<void> _showCaptureZoomDialog(String title, Uint8List bytes) async {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(AppSpacing.md),
        backgroundColor: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.xs,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.close,
                    icon: const Icon(AppIcons.close),
                    onPressed: () => Navigator.of(dialogContext).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 440),
              child: InteractiveViewer(
                minScale: 1.0,
                maxScale: 4.0,
                child: Image.memory(bytes, fit: BoxFit.contain),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return BlocProvider<QuizSubmissionsBloc>.value(
      value: widget.bloc,
      child: BlocConsumer<QuizSubmissionsBloc, QuizSubmissionsState>(
        listenWhen: (prev, curr) =>
            prev.actionTimestamp != curr.actionTimestamp ||
            prev.accessRevoked != curr.accessRevoked,
        listener: (context, state) {
          if (state.accessRevoked) {
            Navigator.of(context).pop();
            return;
          }
          if (state.actionError != null && state.actionError!.isNotEmpty) {
            SnackBarUtils.showError(
              context,
              QuizUiHelper.resolveError(
                state.actionErrorCode,
                state.actionError,
                l10n,
              ),
            );
            if (!widget.bloc.isClosed) {
              widget.bloc.add(const QuizSubmissionsFeedbackCleared());
            }
          }
        },
        builder: (context, state) {
          final report = state.cheatingReport;
          final behaviors = report != null
              ? CheatingReportParser.parseBehaviors(report.suspiciousBehavior)
              : const <CheatingBehaviorItem>[];
          final objects = report != null
              ? CheatingReportParser.parseDetectedObjects(
                  report.detectedObjects,
                )
              : const <CheatingDetectedObjectItem>[];
          final parsedReport = report != null
              ? CheatingReportParser.tryParseReportJson(report.reportJson)
              : null;

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: state.isLoadingReport && report == null
                      ? const CheatingReportSkeleton()
                      : state.reportNotReady
                      ? Padding(
                          key: const Key('cheating_report_not_ready'),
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
                                l10n.classworkQuizReportNotReadyMessage,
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
                            QuizCheatingReportRequested(widget.submissionId),
                          ),
                        )
                      : report == null
                      ? const SizedBox.shrink()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CheatingRiskGaugeCard(riskScore: report.riskScore),
                            const SizedBox(height: AppSpacing.md),
                            CheatingSignalsCard(
                              behaviors: behaviors,
                              detectedObjects: objects,
                              parsedReport: parsedReport,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            CheatingViolationCapturesSection(
                              captures: state.violationCaptures,
                              isLoadingCaptures: state.isLoadingCaptures,
                              captureBytesByFileName:
                                  state.captureBytesByFileName,
                              loadingCaptureFiles: state.loadingCaptureFiles,
                              failedCaptureFiles: state.failedCaptureFiles,
                              onPreviewCapture: _showCaptureZoomDialog,
                            ),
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
                                      key: const Key('cheating_raw_toggle'),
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
                                                    CheatingReportParser.prettyFormatJson(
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
                  key: const Key('cheating_report_close_button'),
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
