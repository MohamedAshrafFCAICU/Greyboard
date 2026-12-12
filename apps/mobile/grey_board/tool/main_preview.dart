import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:grey_board/app.dart';
import 'package:grey_board/main.dart';

/// Developer preview entry point using `device_preview 3.0.0` (engine-level
/// device simulation controlled via Flutter DevTools).
///
/// Run with:
/// `flutter run -t tool/main_preview.dart`
Future<void> main() async {
  DevicePreview.enable(enabled: !kReleaseMode);
  await bootstrapApp(rootBuilder: () => const GreyboardApp());
}
