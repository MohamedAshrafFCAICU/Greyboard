import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../utils/quiz_proctoring_recorder.dart';

/// Compact collapsible active video-only recording indicator + camera preview pill.
class QuizTakeCameraPill extends StatefulWidget {
  final IQuizProctoringRecorder recorder;

  const QuizTakeCameraPill({super.key, required this.recorder});

  @override
  State<QuizTakeCameraPill> createState() => _QuizTakeCameraPillState();
}

class _QuizTakeCameraPillState extends State<QuizTakeCameraPill> {
  bool _showPreview = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Container(
      key: const Key('quiz_take_recording_pill'),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            key: const Key('quiz_take_recording_toggle'),
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            onTap: () => setState(() => _showPreview = !_showPreview),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  const Icon(
                    AppIcons.recordDot,
                    size: 12,
                    color: AppColors.danger,
                  ),
                  const SizedBox(width: AppSpacing.xs + 2),
                  Expanded(
                    child: Text(
                      l10n.classworkQuizRecordingPillLabel,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _showPreview ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: Icon(
                      AppIcons.chevronDown,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          ClipRect(
            child: AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _showPreview
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        0,
                        AppSpacing.md,
                        AppSpacing.md,
                      ),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusMd,
                          ),
                          child: SizedBox(
                            key: const Key('quiz_take_camera_preview_box'),
                            width: 112,
                            height: 148,
                            child: widget.recorder.buildPreview(context),
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}
