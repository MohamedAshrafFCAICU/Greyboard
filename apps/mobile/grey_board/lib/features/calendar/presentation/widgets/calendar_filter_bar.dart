import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../domain/entities/calendar_filter.dart';

/// Collapsible monochrome top filter & create controls bar for Global Calendar.
///
/// Starts collapsed to a single compact row (`Filter` toggle pill on the left
/// + primary `+` button on the right) and smoothly expands (`220ms`
/// `Curves.easeOutCubic`) to reveal `All` / `Personal` / `Courses` pills and
/// per-course filter chips.
class CalendarFilterBar extends StatefulWidget {
  final CalendarSourceFilter sourceFilter;
  final String? selectedCourseId;
  final List<CalendarCourseOption> courseOptions;
  final ValueChanged<CalendarSourceFilter> onSourceFilterChanged;
  final ValueChanged<String?> onCourseFilterSelected;
  final VoidCallback onAddPersonalEvent;

  const CalendarFilterBar({
    super.key,
    required this.sourceFilter,
    required this.selectedCourseId,
    required this.courseOptions,
    required this.onSourceFilterChanged,
    required this.onCourseFilterSelected,
    required this.onAddPersonalEvent,
  });

  @override
  State<CalendarFilterBar> createState() => _CalendarFilterBarState();
}

class _CalendarFilterBarState extends State<CalendarFilterBar> {
  bool _isExpanded = false;

  bool get _hasActiveFilter =>
      widget.sourceFilter != CalendarSourceFilter.all ||
      (widget.selectedCourseId != null &&
          widget.selectedCourseId!.trim().isNotEmpty);

  String _activeFilterSummary(BuildContext context) {
    final l10n = context.l10n;
    final courseId = widget.selectedCourseId?.trim();
    if (courseId != null && courseId.isNotEmpty) {
      for (final option in widget.courseOptions) {
        if (option.courseId == courseId) {
          return option.courseName;
        }
      }
    }
    return switch (widget.sourceFilter) {
      CalendarSourceFilter.all => l10n.calendarFilterLabel,
      CalendarSourceFilter.personal => l10n.calendarFilterPersonal,
      CalendarSourceFilter.courses => l10n.calendarFilterCourses,
    };
  }

  void _clearFilters() {
    widget.onSourceFilterChanged(CalendarSourceFilter.all);
    widget.onCourseFilterSelected(null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final showCourseStrip =
        widget.sourceFilter != CalendarSourceFilter.personal &&
        widget.courseOptions.isNotEmpty;
    final toggleHighlighted = _isExpanded || _hasActiveFilter;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: _FilterTogglePill(
                      pillKey: const Key('calendar_filter_toggle_button'),
                      label: _activeFilterSummary(context),
                      highlighted: toggleHighlighted,
                      isExpanded: _isExpanded,
                      onTap: () => setState(() => _isExpanded = !_isExpanded),
                    ),
                  ),
                  if (_hasActiveFilter && !_isExpanded) ...[
                    const SizedBox(width: AppSpacing.xs),
                    _ClearFilterChip(
                      chipKey: const Key('calendar_filter_clear_chip'),
                      label: l10n.calendarClearFilters,
                      onTap: _clearFilters,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Tooltip(
              message: l10n.calendarAddPersonalTooltip,
              child: SizedBox(
                width: 44,
                height: 44,
                child: Material(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(14.0),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: const Key('calendar_add_event_button'),
                    onTap: widget.onAddPersonalEvent,
                    child: Center(
                      child: Icon(
                        AppIcons.add,
                        size: 22,
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: AlignmentDirectional.topCenter,
          child: ClipRect(
            child: _isExpanded
                ? Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _FilterPill(
                                pillKey: const Key('calendar_filter_all'),
                                label: l10n.calendarFilterAll,
                                selected:
                                    widget.sourceFilter ==
                                    CalendarSourceFilter.all,
                                onTap: () => widget.onSourceFilterChanged(
                                  CalendarSourceFilter.all,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              _FilterPill(
                                pillKey: const Key('calendar_filter_personal'),
                                label: l10n.calendarFilterPersonal,
                                selected:
                                    widget.sourceFilter ==
                                    CalendarSourceFilter.personal,
                                onTap: () => widget.onSourceFilterChanged(
                                  CalendarSourceFilter.personal,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              _FilterPill(
                                pillKey: const Key('calendar_filter_courses'),
                                label: l10n.calendarFilterCourses,
                                selected:
                                    widget.sourceFilter ==
                                    CalendarSourceFilter.courses,
                                onTap: () => widget.onSourceFilterChanged(
                                  CalendarSourceFilter.courses,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (showCourseStrip)
                          Padding(
                            padding: const EdgeInsets.only(
                              top: AppSpacing.xs + 2,
                            ),
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _FilterPill(
                                    pillKey: const Key(
                                      'calendar_course_filter_all',
                                    ),
                                    label: l10n.calendarFilterAllCourses,
                                    compact: true,
                                    selected:
                                        widget.selectedCourseId == null ||
                                        widget.selectedCourseId!.isEmpty,
                                    onTap: () =>
                                        widget.onCourseFilterSelected(null),
                                  ),
                                  ...widget.courseOptions.map(
                                    (option) => Padding(
                                      padding: const EdgeInsetsDirectional.only(
                                        start: AppSpacing.xs,
                                      ),
                                      child: _FilterPill(
                                        pillKey: Key(
                                          'calendar_course_filter_${option.courseId}',
                                        ),
                                        label: option.courseName,
                                        compact: true,
                                        selected:
                                            widget.selectedCourseId ==
                                            option.courseId,
                                        onTap: () =>
                                            widget.onCourseFilterSelected(
                                              widget.selectedCourseId ==
                                                      option.courseId
                                                  ? null
                                                  : option.courseId,
                                            ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}

class _FilterTogglePill extends StatelessWidget {
  final Key? pillKey;
  final String label;
  final bool highlighted;
  final bool isExpanded;
  final VoidCallback onTap;

  const _FilterTogglePill({
    this.pillKey,
    required this.label,
    required this.highlighted,
    required this.isExpanded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedBg = Color.alphaBlend(
      theme.colorScheme.primary.withValues(alpha: 0.05),
      theme.colorScheme.surfaceContainerLowest,
    );

    return Material(
      key: pillKey,
      color: highlighted ? selectedBg : theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        side: BorderSide(
          color: highlighted
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant,
          width: highlighted ? 1.5 : 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.md,
            vertical: 8.0,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                AppIcons.filterList,
                size: 16,
                color: highlighted
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: highlighted ? FontWeight.w700 : FontWeight.w600,
                    color: highlighted
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              AnimatedRotation(
                turns: isExpanded ? 0.5 : 0.0,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: Icon(
                  AppIcons.chevronDown,
                  size: 16,
                  color: highlighted
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClearFilterChip extends StatelessWidget {
  final Key? chipKey;
  final String label;
  final VoidCallback onTap;

  const _ClearFilterChip({
    this.chipKey,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      key: chipKey,
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.sm + 2,
            vertical: 7.0,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                AppIcons.clear,
                size: 14,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                maxLines: 1,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final Key? pillKey;
  final String label;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  const _FilterPill({
    this.pillKey,
    required this.label,
    required this.selected,
    this.compact = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedBg = Color.alphaBlend(
      theme.colorScheme.primary.withValues(alpha: 0.05),
      theme.colorScheme.surfaceContainerLowest,
    );

    return Material(
      key: pillKey,
      color: selected ? selectedBg : theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        side: BorderSide(
          color: selected
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant,
          width: selected ? 1.5 : 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsetsDirectional.symmetric(
            horizontal: compact ? AppSpacing.sm + 2 : AppSpacing.md,
            vertical: compact ? 6.0 : 8.0,
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
