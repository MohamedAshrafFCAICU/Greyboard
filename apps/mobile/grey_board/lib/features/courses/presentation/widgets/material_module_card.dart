import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_popup_menu.dart';
import '../../domain/entities/course_material.dart';
import '../../domain/entities/material_module.dart';
import '../utils/content_ui_helper.dart';
import 'material_item_row.dart';

enum _ModuleAction { addContent, edit, moveUp, moveDown, delete }

/// Monochrome collapsible module card matching `AppCollapsibleSection` aesthetics
/// with optional instructor drag handle, action menu, and material rows.
class MaterialModuleCard extends StatelessWidget {
  final MaterialModule module;
  final int index;
  final int totalModules;
  final bool isExpanded;
  final bool canManage;
  final bool isBusy;
  final bool isReorderingModules;
  final bool isReorderingMaterials;
  final Set<String> busyMaterialIds;
  final VoidCallback onToggleExpand;
  final VoidCallback? onAddContent;
  final VoidCallback? onEdit;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final VoidCallback? onDelete;
  final ValueChanged<CourseMaterial> onViewMaterial;
  final bool Function(CourseMaterial material)? canDownloadMaterial;
  final ValueChanged<CourseMaterial>? onSaveMaterial;
  final ValueChanged<CourseMaterial>? onEditMaterialRestrictions;
  final ValueChanged<CourseMaterial>? onDeleteMaterial;
  final void Function(int oldIndex, int newIndex)? onReorderMaterials;
  final ValueChanged<List<String>>? onSwapMaterials;

  const MaterialModuleCard({
    super.key,
    required this.module,
    required this.index,
    required this.totalModules,
    required this.isExpanded,
    required this.canManage,
    this.isBusy = false,
    this.isReorderingModules = false,
    this.isReorderingMaterials = false,
    this.busyMaterialIds = const <String>{},
    required this.onToggleExpand,
    this.onAddContent,
    this.onEdit,
    this.onMoveUp,
    this.onMoveDown,
    this.onDelete,
    required this.onViewMaterial,
    this.canDownloadMaterial,
    this.onSaveMaterial,
    this.onEditMaterialRestrictions,
    this.onDeleteMaterial,
    this.onReorderMaterials,
    this.onSwapMaterials,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final isOled = theme.isOled;
    final materials = module.materials;
    final showModuleDrag =
        canManage && totalModules > 1 && !isReorderingModules;

    final badgeBg = isOled
        ? AppColors.oledSurface
        : theme.colorScheme.surfaceContainerHighest.withValues(
            alpha: theme.isDark ? 0.6 : 0.75,
          );

    return AnimatedOpacity(
      opacity: isBusy ? 0.55 : 1.0,
      duration: const Duration(milliseconds: 180),
      child: IgnorePointer(
        ignoring: isBusy,
        child: AppContentCard(
          key: Key('module_card_${module.moduleId}'),
          padding: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(
                context,
                theme: theme,
                l10n: l10n,
                badgeBg: badgeBg,
                showModuleDrag: showModuleDrag,
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: AlignmentDirectional.topCenter,
                child: ClipRect(
                  child: isExpanded
                      ? _buildBody(
                          context,
                          theme: theme,
                          l10n: l10n,
                          materials: materials,
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context, {
    required ThemeData theme,
    required AppLocalizations l10n,
    required Color badgeBg,
    required bool showModuleDrag,
  }) {
    final menuItems = <AppPopupMenuItem<_ModuleAction>>[
      if (onAddContent != null)
        AppPopupMenuItem<_ModuleAction>(
          itemKey: Key('module_menu_add_${module.moduleId}'),
          value: _ModuleAction.addContent,
          label: l10n.contentAddContentAction,
          icon: AppIcons.add,
        ),
      if (onEdit != null)
        AppPopupMenuItem<_ModuleAction>(
          itemKey: Key('module_menu_edit_${module.moduleId}'),
          value: _ModuleAction.edit,
          label: l10n.contentEditModuleAction,
          icon: AppIcons.edit,
        ),
      if (showModuleDrag && index > 0 && onMoveUp != null)
        AppPopupMenuItem<_ModuleAction>(
          itemKey: Key('module_menu_move_up_${module.moduleId}'),
          value: _ModuleAction.moveUp,
          label: l10n.contentMoveUpAction,
          icon: AppIcons.moveUp,
        ),
      if (showModuleDrag && index < totalModules - 1 && onMoveDown != null)
        AppPopupMenuItem<_ModuleAction>(
          itemKey: Key('module_menu_move_down_${module.moduleId}'),
          value: _ModuleAction.moveDown,
          label: l10n.contentMoveDownAction,
          icon: AppIcons.moveDown,
        ),
      if (onDelete != null)
        AppPopupMenuItem<_ModuleAction>(
          itemKey: Key('module_menu_delete_${module.moduleId}'),
          value: _ModuleAction.delete,
          label: l10n.contentDeleteModuleAction,
          icon: AppIcons.trash,
          isDestructive: true,
        ),
    ];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('module_header_${module.moduleId}'),
        onTap: onToggleExpand,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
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
                if (showModuleDrag) ...[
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
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    AppIcons.moduleFolder,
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
                        module.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.contentMaterialsCount(module.materials.length),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                if (canManage && menuItems.isNotEmpty)
                  AppPopupMenu<_ModuleAction>(
                    key: Key('module_actions_${module.moduleId}'),
                    tooltip: l10n.contentModuleOptionsTooltip,
                    showTriggerBackground: false,
                    items: menuItems,
                    onSelected: (action) {
                      switch (action) {
                        case _ModuleAction.addContent:
                          onAddContent?.call();
                        case _ModuleAction.edit:
                          onEdit?.call();
                        case _ModuleAction.moveUp:
                          onMoveUp?.call();
                        case _ModuleAction.moveDown:
                          onMoveDown?.call();
                        case _ModuleAction.delete:
                          onDelete?.call();
                      }
                    },
                  ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
                  child: AnimatedRotation(
                    turns: isExpanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: Icon(
                      AppIcons.chevronDown,
                      size: 22,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required ThemeData theme,
    required AppLocalizations l10n,
    required List<CourseMaterial> materials,
  }) {
    final desc = module.description?.trim() ?? '';
    final ids = materials.map((m) => m.id).toList(growable: false);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(color: theme.dividerColor, height: 1),
        if (desc.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.md,
              AppSpacing.sm + 2,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: Text(
              desc,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ),
        if (materials.isEmpty)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(
              canManage
                  ? l10n.contentModuleEmptyInstructor
                  : l10n.contentModuleEmptyStudent,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            ),
          )
        else if (canManage &&
            materials.length > 1 &&
            onReorderMaterials != null)
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: materials.length,
            onReorderItem: onReorderMaterials!,
            proxyDecorator: (child, index, animation) => Material(
              elevation: 4,
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              child: child,
            ),
            itemBuilder: (ctx, idx) =>
                _buildMaterialItem(materials[idx], idx, materials.length, ids),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: materials.length,
            separatorBuilder: (_, _) =>
                Divider(color: theme.dividerColor, height: 1),
            itemBuilder: (ctx, idx) =>
                _buildMaterialItem(materials[idx], idx, materials.length, ids),
          ),
      ],
    );
  }

  Widget _buildMaterialItem(
    CourseMaterial material,
    int idx,
    int total,
    List<String> ids,
  ) {
    final canDownload = canDownloadMaterial?.call(material) ?? false;
    return KeyedSubtree(
      key: ValueKey<String>('material_item_${material.id}'),
      child: MaterialItemRow(
        material: material,
        index: idx,
        totalCount: total,
        canManage: canManage,
        canDownloadToDevice: canDownload,
        isBusy: busyMaterialIds.contains(material.id),
        isReordering: isReorderingMaterials,
        onView: () => onViewMaterial(material),
        onSaveToDevice: canDownload && onSaveMaterial != null
            ? () => onSaveMaterial!(material)
            : null,
        onEditRestrictions: onEditMaterialRestrictions != null
            ? () => onEditMaterialRestrictions!(material)
            : null,
        onMoveUp: idx > 0 && onSwapMaterials != null
            ? () {
                final swapped = ContentUiHelper.swapIds(ids, idx, -1);
                if (swapped != null) onSwapMaterials!(swapped);
              }
            : null,
        onMoveDown: idx < total - 1 && onSwapMaterials != null
            ? () {
                final swapped = ContentUiHelper.swapIds(ids, idx, 1);
                if (swapped != null) onSwapMaterials!(swapped);
              }
            : null,
        onDelete: onDeleteMaterial != null
            ? () => onDeleteMaterial!(material)
            : null,
      ),
    );
  }
}
