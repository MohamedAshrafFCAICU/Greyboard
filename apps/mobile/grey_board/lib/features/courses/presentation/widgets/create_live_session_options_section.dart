import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_date_picker_field.dart';
import '../../../../core/widgets/app_responsive_field_pair.dart';

/// Schedule & protection switches card extracted from [CreateLiveSessionSheet].
class CreateLiveSessionOptionsSection extends StatelessWidget {
  final bool enabled;
  final bool startImmediately;
  final DateTime scheduledLocal;
  final bool enableWatermark;
  final bool isStrictProtected;
  final ValueChanged<bool> onStartImmediatelyChanged;
  final ValueChanged<bool> onEnableWatermarkChanged;
  final ValueChanged<bool> onStrictProtectedChanged;
  final VoidCallback onPickDate;
  final VoidCallback onPickTime;

  const CreateLiveSessionOptionsSection({
    super.key,
    required this.enabled,
    required this.startImmediately,
    required this.scheduledLocal,
    required this.enableWatermark,
    required this.isStrictProtected,
    required this.onStartImmediatelyChanged,
    required this.onEnableWatermarkChanged,
    required this.onStrictProtectedChanged,
    required this.onPickDate,
    required this.onPickTime,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final localeTag = Localizations.localeOf(context).toLanguageTag();

    return AppContentCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      child: Column(
        children: [
          SwitchListTile.adaptive(
            key: const Key('live_session_start_immediately_switch'),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
            ),
            title: Text(
              l10n.liveSessionStartImmediatelyLabel,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              l10n.liveSessionStartImmediatelySubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            value: startImmediately,
            onChanged: enabled ? onStartImmediatelyChanged : null,
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: AlignmentDirectional.topCenter,
            child: ClipRect(
              child: !startImmediately
                  ? Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        AppSpacing.xs,
                        AppSpacing.xs,
                        AppSpacing.xs,
                        AppSpacing.sm,
                      ),
                      child: LayoutBuilder(
                        builder: (ctx, constraints) => AppResponsiveFieldPair(
                          sideBySide: constraints.maxWidth >= 320,
                          first: AppDatePickerField(
                            fieldKey: const Key(
                              'live_session_schedule_date_field',
                            ),
                            label: l10n.liveSessionScheduledDateLabel,
                            hint: l10n.classworkSelectDateHint,
                            selectedDate: scheduledLocal,
                            enabled: enabled,
                            onTap: onPickDate,
                          ),
                          second: _ScheduleTimeField(
                            label: l10n.liveSessionScheduledTimeLabel,
                            timeFormatted: DateFormat.jm(localeTag)
                                .format(scheduledLocal),
                            enabled: enabled,
                            onTap: onPickTime,
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
          const Divider(height: 1),
          SwitchListTile.adaptive(
            key: const Key('live_session_watermark_switch'),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
            ),
            title: Text(
              l10n.liveSessionEnableWatermarkLabel,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              l10n.liveSessionEnableWatermarkSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            value: enableWatermark,
            onChanged: enabled ? onEnableWatermarkChanged : null,
          ),
          const Divider(height: 1),
          SwitchListTile.adaptive(
            key: const Key('live_session_strict_switch'),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
            ),
            title: Text(
              l10n.liveSessionStrictProtectedLabel,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              l10n.liveSessionStrictProtectedSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            value: isStrictProtected,
            onChanged: enabled ? onStrictProtectedChanged : null,
          ),
        ],
      ),
    );
  }
}

class _ScheduleTimeField extends StatelessWidget {
  final String label;
  final String timeFormatted;
  final bool enabled;
  final VoidCallback onTap;

  const _ScheduleTimeField({
    required this.label,
    required this.timeFormatted,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOled = theme.isOled;
    final isDark = theme.isDark;
    final fill = isOled
        ? AppColors.oledInputFill
        : (isDark
              ? theme.colorScheme.surfaceContainer
              : AppColors.lightInputFill);
    final borderColor = isOled
        ? AppColors.oledBorder
        : (isDark ? theme.colorScheme.outline : AppColors.lightBorder);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.0,
            fontWeight: FontWeight.w500,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Opacity(
          opacity: enabled ? 1.0 : 0.6,
          child: InkWell(
            key: const Key('live_session_schedule_time_field'),
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(14.0),
            child: Container(
              constraints: const BoxConstraints(minHeight: 52.0),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.md,
                vertical: 14.0,
              ),
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(14.0),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  Icon(
                    AppIcons.clock,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      '\u2066$timeFormatted\u2069',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontSize: 15.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
