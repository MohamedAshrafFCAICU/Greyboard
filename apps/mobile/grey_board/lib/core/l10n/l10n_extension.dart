import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;

import 'generated/app_localizations.dart';
import 'generated/app_localizations_en.dart';

export 'generated/app_localizations.dart';

/// Shared localization delegates using Flutter 3.50's decoupled `material_ui`
/// and `cupertino_ui` packages instead of deprecated delegates.
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

extension AppLocalizationsX on BuildContext {
  /// Returns the current [AppLocalizations] instance.
  /// Falls back to [AppLocalizationsEn] if localizations are not available
  /// (e.g. inside unit/widget tests wrapping widgets in a bare MaterialApp).
  AppLocalizations get l10n =>
      AppLocalizations.of(this) ?? AppLocalizationsEn();
}
