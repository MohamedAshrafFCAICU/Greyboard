import 'package:material_ui/material_ui.dart';

import 'snackbar_utils.dart';

export 'snackbar_utils.dart';

class AppSnackBar {
  static void show(
    BuildContext context,
    String message, {
    bool isError = false,
    Duration duration = const Duration(seconds: 4),
  }) {
    if (isError) {
      SnackBarUtils.showError(context, message, duration: duration);
    } else {
      SnackBarUtils.showSuccess(context, message, duration: duration);
    }
  }

  static void showError(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 4),
  }) {
    SnackBarUtils.showError(context, message, duration: duration);
  }

  static void showWarning(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 4),
  }) {
    SnackBarUtils.showWarning(context, message, duration: duration);
  }

  static void showInfo(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 4),
  }) {
    SnackBarUtils.showInfo(context, message, duration: duration);
  }

  static void hide() {
    SnackBarUtils.hide();
  }
}
