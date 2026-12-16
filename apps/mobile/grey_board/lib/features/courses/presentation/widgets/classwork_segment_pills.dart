import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../bloc/classwork_event.dart';

/// Compact left-aligned monochrome pill switcher (`Assignments` | `Quizzes`)
/// replacing any boxed outer segment container beneath the workspace tab bar.
class ClassworkSegmentPills extends StatelessWidget {
  final ClassworkSegment activeSegment;
  final ValueChanged<ClassworkSegment> onChanged;

  const ClassworkSegmentPills({
    super.key,
    required this.activeSegment,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Wrap(
        spacing: AppSpacing.xs + 2,
        runSpacing: AppSpacing.xs,
        children: [
          _ClassworkPillButton(
            buttonKey: const Key('classwork_segment_assignments'),
            label: l10n.classworkAssignmentsSegment,
            icon: AppIcons.classwork,
            selected: activeSegment == ClassworkSegment.assignments,
            onTap: () => onChanged(ClassworkSegment.assignments),
          ),
          _ClassworkPillButton(
            buttonKey: const Key('classwork_segment_quizzes'),
            label: l10n.classworkQuizzesSegment,
            icon: AppIcons.quiz,
            selected: activeSegment == ClassworkSegment.quizzes,
            onTap: () => onChanged(ClassworkSegment.quizzes),
          ),
        ],
      ),
    );
  }
}

class _ClassworkPillButton extends StatelessWidget {
  final Key buttonKey;
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ClassworkPillButton({
    required this.buttonKey,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOled = theme.isOled;
    final unselectedBg = isOled
        ? AppColors.oledCard
        : theme.colorScheme.surfaceContainerLow;
    final bg = selected ? theme.colorScheme.primary : unselectedBg;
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
          constraints: const BoxConstraints(minHeight: 36.0),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs + 2,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: fg),
              const SizedBox(width: AppSpacing.xs + 2),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: fg,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
