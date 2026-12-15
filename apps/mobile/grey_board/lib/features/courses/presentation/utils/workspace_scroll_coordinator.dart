import 'package:material_ui/material_ui.dart';

import '../../domain/entities/course_workspace_tab.dart';

/// Coordinates per-tab vertical scroll restoration and persistent horizontal
/// [CourseWorkspaceTabBar] scroll position inside [CourseWorkspaceScreen].
class WorkspaceScrollCoordinator {
  final ScrollController verticalController = ScrollController();
  final ScrollController tabBarController = ScrollController();
  final Map<CourseWorkspaceTab, double> _verticalOffsets =
      <CourseWorkspaceTab, double>{};

  double offsetFor(CourseWorkspaceTab tab) => _verticalOffsets[tab] ?? 0.0;

  void saveOffsetFor(CourseWorkspaceTab tab) {
    if (!verticalController.hasClients) return;
    _verticalOffsets[tab] = verticalController.offset;
  }

  void restoreOffsetFor(CourseWorkspaceTab tab) {
    if (!verticalController.hasClients) return;
    final target = (_verticalOffsets[tab] ?? 0.0).clamp(
      0.0,
      verticalController.position.maxScrollExtent,
    );
    if ((verticalController.offset - target).abs() > 0.5) {
      verticalController.jumpTo(target);
    }
  }

  void dispose() {
    verticalController.dispose();
    tabBarController.dispose();
  }
}
