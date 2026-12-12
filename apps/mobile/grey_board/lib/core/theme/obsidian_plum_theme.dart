import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_typography.dart';
import 'glass_theme.dart';

// TEMPLATE NOTE: Starter signature palette — replace or remove to match your app's brand.
/// Builds the Obsidian Plum theme (Deep plum dark palette #17151C / #292531 / #E2DDE7).
ThemeData buildObsidianPlumTheme({String languageCode = 'en'}) {
  const colorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.obsidianPlumStep6,
    onPrimary: AppColors.obsidianPlumStep1,
    surface: AppColors.obsidianPlumStep1,
    onSurface: AppColors.obsidianPlumStep6,
    onSurfaceVariant: AppColors.obsidianPlumStep5,
    secondary: AppColors.obsidianPlumStep4,
    onSecondary: AppColors.obsidianPlumStep1,
    error: AppColors.obsidianPlumError,
    onError: Colors.white,
    outline: AppColors.obsidianPlumStep4,
    outlineVariant: AppColors.obsidianPlumStep3,
    surfaceContainer: AppColors.obsidianPlumStep2,
    surfaceContainerHighest: AppColors.obsidianPlumStep3,
  );

  final textTheme = getAppTextTheme(colorScheme, languageCode: languageCode);
  final base = ThemeData(
    brightness: Brightness.dark,
    colorScheme: colorScheme,
    fontFamily: AppTypography.fontFamilyFor(languageCode),
    textTheme: textTheme,
  );

  return base.copyWith(
    extensions: [GlassTheme.fromScheme(colorScheme)],
    scaffoldBackgroundColor: AppColors.obsidianPlumStep1,
    primaryColor: AppColors.obsidianPlumStep6,
    dividerColor: AppColors.obsidianPlumStep3,
    cardColor: AppColors.obsidianPlumStep2,
    canvasColor: AppColors.obsidianPlumStep1,
    highlightColor: Colors.transparent,

    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),

    cardTheme: CardThemeData(
      color: AppColors.obsidianPlumStep2,
      elevation: 0,
      shadowColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),

    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.obsidianPlumStep2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.obsidianPlumStep3, width: 1.0),
      ),
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.35),
      surfaceTintColor: Colors.transparent,
      position: PopupMenuPosition.under,
      textStyle: textTheme.bodyMedium?.copyWith(
        color: AppColors.obsidianPlumStep6,
      ),
    ),

    dropdownMenuTheme: DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: const WidgetStatePropertyAll(
          AppColors.obsidianPlumStep2,
        ),
        elevation: const WidgetStatePropertyAll(8),
        shadowColor: WidgetStatePropertyAll(
          Colors.black.withValues(alpha: 0.35),
        ),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(
              color: AppColors.obsidianPlumStep3,
              width: 1.0,
            ),
          ),
        ),
      ),
    ),

    iconTheme: const IconThemeData(
      color: AppColors.obsidianPlumStep6,
      size: 20,
      weight: 600,
      grade: 25,
      opticalSize: 20,
    ),

    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      iconTheme: const IconThemeData(
        color: AppColors.obsidianPlumStep6,
        size: 22,
        weight: 600,
      ),
      titleTextStyle: textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: AppColors.obsidianPlumStep6,
      ),
    ),

    drawerTheme: const DrawerThemeData(
      backgroundColor: AppColors.obsidianPlumStep1,
      elevation: 0,
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        shadowColor: Colors.transparent,
        backgroundColor: AppColors.obsidianPlumStep6,
        foregroundColor: AppColors.obsidianPlumStep1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        textStyle: textTheme.labelLarge?.copyWith(
          color: AppColors.obsidianPlumStep1,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),

    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: 0,
        shadowColor: Colors.transparent,
        backgroundColor: AppColors.obsidianPlumStep6,
        foregroundColor: AppColors.obsidianPlumStep1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        textStyle: textTheme.labelLarge?.copyWith(
          color: AppColors.obsidianPlumStep1,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        elevation: 0,
        shadowColor: Colors.transparent,
        foregroundColor: AppColors.obsidianPlumStep6,
        side: const BorderSide(color: AppColors.obsidianPlumStep3, width: 1.0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        elevation: 0,
        shadowColor: Colors.transparent,
        foregroundColor: AppColors.obsidianPlumStep6,
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.obsidianPlumStep3,
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      hintStyle: textTheme.bodyMedium?.copyWith(
        color: AppColors.obsidianPlumStep5,
      ),
      prefixIconColor: AppColors.obsidianPlumStep5,
      suffixIconColor: AppColors.obsidianPlumStep5,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: AppColors.obsidianPlumStep6.withValues(alpha: 0.35),
          width: 1.0,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: AppColors.obsidianPlumError,
          width: 1.0,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: AppColors.obsidianPlumError,
          width: 1.0,
        ),
      ),
    ),

    dividerTheme: const DividerThemeData(
      color: AppColors.obsidianPlumStep3,
      thickness: 1,
      space: 1,
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.obsidianPlumStep2,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: AppColors.obsidianPlumStep6.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      titleTextStyle: textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: AppColors.obsidianPlumStep6,
      ),
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: AppColors.obsidianPlumStep5,
      ),
    ),

    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.obsidianPlumStep2,
      modalBackgroundColor: AppColors.obsidianPlumStep2,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),

    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.obsidianPlumStep1;
        }
        return AppColors.obsidianPlumStep5;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.obsidianPlumStep6;
        }
        return AppColors.obsidianPlumStep3;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return Colors.transparent;
        }
        return AppColors.obsidianPlumStep4;
      }),
    ),

    cupertinoOverrideTheme: const CupertinoThemeData(
      brightness: Brightness.dark,
      primaryColor: AppColors.obsidianPlumStep6,
      barBackgroundColor: AppColors.obsidianPlumStep1,
      scaffoldBackgroundColor: AppColors.obsidianPlumStep1,
    ),
  );
}
