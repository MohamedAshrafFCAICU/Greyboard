import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_popup_menu.dart';
import '../../domain/entities/course_material.dart';
import '../utils/content_ui_helper.dart';

enum _MaterialAction {
  view,
  saveToDevice,
  editRestrictions,
  moveUp,
  moveDown,
  delete,
}

/// Atomic material item row inside an expanded [MaterialModuleCard].
class MaterialItemRow extends StatelessWidget {
  final CourseMaterial material;
  final int index;
  final int totalCount;
  final bool canManage;
  final bool canDownloadToDevice;
  final bool isBusy;
  final bool isReordering;
  final VoidCallback onView;
  final VoidCallback? onSaveToDevice;
  final VoidCallback? onEditRestrictions;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final VoidCallback? onDelete;

  const MaterialItemRow({
    super.key,
    required this.material,
    required this.index,
    required this.totalCount,
    required this.canManage,
    this.canDownloadToDevice = false,
    this.isBusy = false,
    this.isReordering = false,
    required this.onView,
    this.onSaveToDevice,
    this.onEditRestrictions,
    this.onMoveUp,
    this.onMoveDown,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final isOled = theme.isOled;
    final ext = material.normalizedExtension.toUpperCase();
    final sizeLabel = ContentUiHelper.formatFileSize(material.fileSize);
    final subtitle = ext.isNotEmpty
        ? '$sizeLabel  \u2022  \u2066$ext\u2069'
        : sizeLabel;

    final iconBg = isOled
        ? AppColors.oledSurface
        : theme.colorScheme.surfaceContainerHighest.withValues(
            alpha: theme.isDark ? 0.6 : 0.75,
          );

    final showReorder = canManage && totalCount > 1 && !isReordering;

    final menuItems = <AppPopupMenuItem<_MaterialAction>>[
      AppPopupMenuItem<_MaterialAction>(
        itemKey: Key('material_menu_view_${material.id}'),
        value: _MaterialAction.view,
        label: l10n.contentViewMaterialAction,
        icon: AppIcons.preview,
      ),
      if (canDownloadToDevice && onSaveToDevice != null)
        AppPopupMenuItem<_MaterialAction>(
          itemKey: Key('material_menu_save_${material.id}'),
          value: _MaterialAction.saveToDevice,
          label: l10n.contentSaveToDeviceAction,
          icon: AppIcons.downloadFile,
        ),
      if (canManage && onEditRestrictions != null)
        AppPopupMenuItem<_MaterialAction>(
          itemKey: Key('material_menu_restrictions_${material.id}'),
          value: _MaterialAction.editRestrictions,
          label: l10n.contentEditRestrictionsAction,
          icon: AppIcons.shield,
        ),
      if (showReorder && index > 0 && onMoveUp != null)
        AppPopupMenuItem<_MaterialAction>(
          itemKey: Key('material_menu_move_up_${material.id}'),
          value: _MaterialAction.moveUp,
          label: l10n.contentMoveUpAction,
          icon: AppIcons.moveUp,
        ),
      if (showReorder && index < totalCount - 1 && onMoveDown != null)
        AppPopupMenuItem<_MaterialAction>(
          itemKey: Key('material_menu_move_down_${material.id}'),
          value: _MaterialAction.moveDown,
          label: l10n.contentMoveDownAction,
          icon: AppIcons.moveDown,
        ),
      if (canManage && onDelete != null)
        AppPopupMenuItem<_MaterialAction>(
          itemKey: Key('material_menu_delete_${material.id}'),
          value: _MaterialAction.delete,
          label: l10n.contentDeleteMaterialAction,
          icon: AppIcons.trash,
          isDestructive: true,
        ),
    ];

    final showBadges = material.isScreenProtected || !material.isDownloadable;

    return AnimatedOpacity(
      opacity: isBusy ? 0.55 : 1.0,
      duration: const Duration(milliseconds: 180),
      child: IgnorePointer(
        ignoring: isBusy,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: Key('material_tap_${material.id}'),
            onTap: onView,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.xs,
                  AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    if (showReorder) ...[
                      ReorderableDragStartListener(
                        index: index,
                        child: Tooltip(
                          message: l10n.contentDragReorderTooltip,
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(
                              end: AppSpacing.xs,
                              top: AppSpacing.xs,
                              bottom: AppSpacing.xs,
                            ),
                            child: Icon(
                              AppIcons.dragHandle,
                              size: 20,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ],
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: iconBg,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusSm,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        ContentUiHelper.iconForExtension(
                          material.normalizedExtension,
                        ),
                        size: 18,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm + 2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '\u2066${material.fileName}\u2069',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          if (showBadges) ...[
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: 4,
                              children: [
                                if (material.isScreenProtected)
                                  _RestrictionPill(
                                    key: Key(
                                      'material_protected_badge_${material.id}',
                                    ),
                                    icon: AppIcons.shield,
                                    label: l10n.contentScreenProtectedBadge,
                                  ),
                                if (!material.isDownloadable)
                                  _RestrictionPill(
                                    key: Key(
                                      'material_view_only_badge_${material.id}',
                                    ),
                                    icon: AppIcons.lock,
                                    label: l10n.contentDownloadDisabledBadge,
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (canManage)
                      AppPopupMenu<_MaterialAction>(
                        key: Key('material_actions_${material.id}'),
                        tooltip: l10n.contentMaterialOptionsTooltip,
                        showTriggerBackground: false,
                        items: menuItems,
                        onSelected: (action) {
                          switch (action) {
                            case _MaterialAction.view:
                              onView();
                            case _MaterialAction.saveToDevice:
                              onSaveToDevice?.call();
                            case _MaterialAction.editRestrictions:
                              onEditRestrictions?.call();
                            case _MaterialAction.moveUp:
                              onMoveUp?.call();
                            case _MaterialAction.moveDown:
                              onMoveDown?.call();
                            case _MaterialAction.delete:
                              onDelete?.call();
                          }
                        },
                      )
                    else ...[
                      if (canDownloadToDevice && onSaveToDevice != null)
                        IconButton(
                          key: Key('material_save_btn_${material.id}'),
                          tooltip: l10n.contentSaveToDeviceAction,
                          icon: Icon(
                            AppIcons.downloadFile,
                            size: 20,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          onPressed: onSaveToDevice,
                        ),
                      IconButton(
                        key: Key('material_view_btn_${material.id}'),
                        tooltip: l10n.contentViewMaterialAction,
                        icon: Icon(
                          AppIcons.preview,
                          size: 20,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        onPressed: onView,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RestrictionPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _RestrictionPill({super.key, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final bg = theme.isOled
        ? AppColors.oledSurface
        : cs.surfaceContainerHighest.withValues(
            alpha: theme.isDark ? 0.55 : 0.7,
          );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        border: Border.all(color: theme.dividerColor, width: 0.75),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: cs.onSurfaceVariant),
          const SizedBox(width: 3),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
