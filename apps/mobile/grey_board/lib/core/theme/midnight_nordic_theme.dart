import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_typography.dart';
import 'glass_theme.dart';

// TEMPLATE NOTE: Starter signature palette — replace or remove to match your app's brand.
/// Builds the Midnight Nordic theme (Cool arctic navy dark palette #111522 / #1E263B / #DCE3EF).
ThemeData buildMidnightNordicTheme({String languageCode = 'en'}) {
  const colorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.midnightNordicStep6,
    onPrimary: AppColors.midnightNordicStep1,
    surface: AppColors.midnightNordicStep1,
    onSurface: AppColors.midnightNordicStep6,
    onSurfaceVariant: AppColors.midnightNordicStep5,
    secondary: AppColors.midnightNordicStep4,
    onSecondary: AppColors.midnightNordicStep1,
    error: AppColors.midnightNordicError,
    onError: Colors.white,
    outline: AppColors.midnightNordicStep4,
    outlineVariant: AppColors.midnightNordicStep3,
    surfaceContainer: AppColors.midnightNordicStep2,
    surfaceContainerHighest: AppColors.midnightNordicStep3,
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
    scaffoldBackgroundColor: AppColors.midnightNordicStep1,
    primaryColor: AppColors.midnightNordicStep6,
    dividerColor: AppColors.midnightNordicStep3,
    cardColor: AppColors.midnightNordicStep2,
    canvasColor: AppColors.midnightNordicStep1,
    highlightColor: Colors.transparent,

    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),

    cardTheme: CardThemeData(
      color: AppColors.midnightNordicStep2,
      elevation: 0,
      shadowColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),

    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.midnightNordicStep2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(
          color: AppColors.midnightNordicStep3,
          width: 1.0,
        ),
      ),
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.35),
      surfaceTintColor: Colors.transparent,
      position: PopupMenuPosition.under,
      textStyle: textTheme.bodyMedium?.copyWith(
        color: AppColors.midnightNordicStep6,
      ),
    ),

    dropdownMenuTheme: DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: const WidgetStatePropertyAll(
          AppColors.midnightNordicStep2,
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
              color: AppColors.midnightNordicStep3,
              width: 1.0,
            ),
          ),
        ),
      ),
    ),

    iconTheme: const IconThemeData(
      color: AppColors.midnightNordicStep6,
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
        color: AppColors.midnightNordicStep6,
        size: 22,
        weight: 600,
      ),
      titleTextStyle: textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: AppColors.midnightNordicStep6,
      ),
    ),

    drawerTheme: const DrawerThemeData(
      backgroundColor: AppColors.midnightNordicStep1,
      elevation: 0,
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        shadowColor: Colors.transparent,
        backgroundColor: AppColors.midnightNordicStep6,
        foregroundColor: AppColors.midnightNordicStep1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        textStyle: textTheme.labelLarge?.copyWith(
          color: AppColors.midnightNordicStep1,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),

    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: 0,
        shadowColor: Colors.transparent,
        backgroundColor: AppColors.midnightNordicStep6,
        foregroundColor: AppColors.midnightNordicStep1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        textStyle: textTheme.labelLarge?.copyWith(
          color: AppColors.midnightNordicStep1,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        elevation: 0,
        shadowColor: Colors.transparent,
        foregroundColor: AppColors.midnightNordicStep6,
        side: const BorderSide(
          color: AppColors.midnightNordicStep3,
          width: 1.0,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        elevation: 0,
        shadowColor: Colors.transparent,
        foregroundColor: AppColors.midnightNordicStep6,
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.midnightNordicStep3,
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      hintStyle: textTheme.bodyMedium?.copyWith(
        color: AppColors.midnightNordicStep5,
      ),
      prefixIconColor: AppColors.midnightNordicStep5,
      suffixIconColor: AppColors.midnightNordicStep5,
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
          color: AppColors.midnightNordicStep6.withValues(alpha: 0.35),
          width: 1.0,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: AppColors.midnightNordicError,
          width: 1.0,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: AppColors.midnightNordicError,
          width: 1.0,
        ),
      ),
    ),

    dividerTheme: const DividerThemeData(
      color: AppColors.midnightNordicStep3,
      thickness: 1,
      space: 1,
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.midnightNordicStep2,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: AppColors.midnightNordicStep6.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      titleTextStyle: textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: AppColors.midnightNordicStep6,
      ),
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: AppColors.midnightNordicStep5,
      ),
    ),

    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.midnightNordicStep2,
      modalBackgroundColor: AppColors.midnightNordicStep2,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),

    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.midnightNordicStep1;
        }
        return AppColors.midnightNordicStep5;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.midnightNordicStep6;
        }
        return AppColors.midnightNordicStep3;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return Colors.transparent;
        }
        return AppColors.midnightNordicStep4;
      }),
    ),

    cupertinoOverrideTheme: const CupertinoThemeData(
      brightness: Brightness.dark,
      primaryColor: AppColors.midnightNordicStep6,
      barBackgroundColor: AppColors.midnightNordicStep1,
      scaffoldBackgroundColor: AppColors.midnightNordicStep1,
    ),
  );
}
