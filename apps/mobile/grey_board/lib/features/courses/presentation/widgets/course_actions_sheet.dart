import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_modal_bottom_sheet.dart';

enum CourseChooserAction { create, join }

/// Opens the Courses `+` action sheet allowing the user to create or join a
/// course.
Future<CourseChooserAction?> showCourseActionsSheet(
  BuildContext context,
) async {
  FocusManager.instance.primaryFocus?.unfocus();
  unawaited(HapticFeedback.lightImpact());
  if (!context.mounted) return null;

  return showAppModalBottomSheet<CourseChooserAction>(
    context: context,
    builder: (sheetCtx) {
      final theme = Theme.of(sheetCtx);
      final l10n = sheetCtx.l10n;
      return AppBottomSheetSurface(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xs,
              ),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  l10n.courseActionsSheetTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            _ChooserActionTile(
              key: const Key('courses_action_create'),
              icon: AppIcons.add,
              title: l10n.createCourseAction,
              subtitle: l10n.createCourseSubtitle,
              onTap: () =>
                  Navigator.of(sheetCtx).pop(CourseChooserAction.create),
            ),
            const Divider(height: 1, indent: 68),
            _ChooserActionTile(
              key: const Key('courses_action_join'),
              icon: AppIcons.joinByCode,
              title: l10n.joinCourseAction,
              subtitle: l10n.joinCourseSubtitle,
              onTap: () => Navigator.of(sheetCtx).pop(CourseChooserAction.join),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      );
    },
  );
}

class _ChooserActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ChooserActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: isDark ? 0.55 : 0.75,
                ),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 19, color: theme.colorScheme.onSurface),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(
              AppIcons.chevronForward,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
