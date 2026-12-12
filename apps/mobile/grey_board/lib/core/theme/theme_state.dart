import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

class ThemeState extends Equatable {
  final AppThemeMode themeType;
  final ThemeData themeData;

  const ThemeState({required this.themeType, required this.themeData});

  factory ThemeState.initial(AppThemeMode type, {String languageCode = 'en'}) {
    return ThemeState(
      themeType: type,
      themeData: AppTheme.getThemeData(type, languageCode: languageCode),
    );
  }

  factory ThemeState.fromType(
    AppThemeMode type, {
    String languageCode = 'en',
  }) => ThemeState.initial(type, languageCode: languageCode);

  ThemeState copyWith({AppThemeMode? themeType, ThemeData? themeData}) {
    return ThemeState(
      themeType: themeType ?? this.themeType,
      themeData: themeData ?? this.themeData,
    );
  }

  @override
  List<Object?> get props => [themeType, themeData];
}
