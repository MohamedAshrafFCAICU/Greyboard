import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/widgets/app_floating_action_button.dart';
import '../bloc/course_content_bloc.dart';
import '../bloc/course_content_state.dart';
import 'material_upload_sheet.dart';
import 'module_editor_sheet.dart';

/// Compact global FAB speed-dial for the Course Content tab (`Creator` /
/// active `Instructor` only), exposing `Add Module` and `Add Content`
/// (locked until at least one module exists).
class ContentFabMenu extends StatelessWidget {
  final CourseContentBloc contentBloc;
  final bool initialIsDownloadable;
  final ContentFilePickerCallback? pickMaterialFile;

  const ContentFabMenu({
    super.key,
    required this.contentBloc,
    this.initialIsDownloadable = false,
    this.pickMaterialFile,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocBuilder<CourseContentBloc, CourseContentState>(
      bloc: contentBloc,
      buildWhen: (prev, curr) =>
          prev.modules.isEmpty != curr.modules.isEmpty ||
          prev.modules != curr.modules,
      builder: (context, state) {
        final hasModules = state.modules.isNotEmpty;

        return AppFloatingActionButton.menu(
          key: const Key('content_workspace_fab'),
          heroTag: 'course_content_fab',
          tooltip: l10n.contentFabTooltip,
          icon: AppIcons.add,
          actions: [
            AppFabAction(
              key: const Key('content_fab_add_module'),
              label: l10n.contentAddModuleAction,
              icon: AppIcons.moduleFolder,
              onTap: () => ModuleEditorSheet.show(context, bloc: contentBloc),
            ),
            AppFabAction(
              key: const Key('content_fab_add_content'),
              label: l10n.contentAddContentAction,
              icon: AppIcons.upload,
              enabled: hasModules,
              disabledHint: l10n.contentAddContentRequiresModuleHint,
              onTap: hasModules
                  ? () => MaterialUploadSheet.show(
                      context,
                      bloc: contentBloc,
                      modules: state.modules,
                      initialIsDownloadable: initialIsDownloadable,
                      pickFile: pickMaterialFile,
                    )
                  : null,
            ),
          ],
        );
      },
    );
  }
}
