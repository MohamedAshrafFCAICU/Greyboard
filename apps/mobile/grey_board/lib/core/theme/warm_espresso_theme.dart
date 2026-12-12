import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_typography.dart';
import 'glass_theme.dart';

// TEMPLATE NOTE: Starter signature palette — replace or remove to match your app's brand.
/// Builds the Warm Espresso theme (Warm earthy coffee dark palette #211B1A / #382A28 / #E8D8CE).
ThemeData buildWarmEspressoTheme({String languageCode = 'en'}) {
  const colorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.warmEspressoStep6,
    onPrimary: AppColors.warmEspressoStep1,
    surface: AppColors.warmEspressoStep1,
    onSurface: AppColors.warmEspressoStep6,
    onSurfaceVariant: AppColors.warmEspressoStep5,
    secondary: AppColors.warmEspressoStep4,
    onSecondary: AppColors.warmEspressoStep1,
    error: AppColors.warmEspressoError,
    onError: Colors.white,
    outline: AppColors.warmEspressoStep4,
    outlineVariant: AppColors.warmEspressoStep3,
    surfaceContainer: AppColors.warmEspressoStep2,
    surfaceContainerHighest: AppColors.warmEspressoStep3,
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
    scaffoldBackgroundColor: AppColors.warmEspressoStep1,
    primaryColor: AppColors.warmEspressoStep6,
    dividerColor: AppColors.warmEspressoStep3,
    cardColor: AppColors.warmEspressoStep2,
    canvasColor: AppColors.warmEspressoStep1,
    highlightColor: Colors.transparent,

    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),

    cardTheme: CardThemeData(
      color: AppColors.warmEspressoStep2,
      elevation: 0,
      shadowColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),

    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.warmEspressoStep2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.warmEspressoStep3, width: 1.0),
      ),
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.35),
      surfaceTintColor: Colors.transparent,
      position: PopupMenuPosition.under,
      textStyle: textTheme.bodyMedium?.copyWith(
        color: AppColors.warmEspressoStep6,
      ),
    ),

    dropdownMenuTheme: DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: const WidgetStatePropertyAll(
          AppColors.warmEspressoStep2,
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
              color: AppColors.warmEspressoStep3,
              width: 1.0,
            ),
          ),
        ),
      ),
    ),

    iconTheme: const IconThemeData(
      color: AppColors.warmEspressoStep6,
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
        color: AppColors.warmEspressoStep6,
        size: 22,
        weight: 600,
      ),
      titleTextStyle: textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: AppColors.warmEspressoStep6,
      ),
    ),

    drawerTheme: const DrawerThemeData(
      backgroundColor: AppColors.warmEspressoStep1,
      elevation: 0,
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        shadowColor: Colors.transparent,
        backgroundColor: AppColors.warmEspressoStep6,
        foregroundColor: AppColors.warmEspressoStep1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        textStyle: textTheme.labelLarge?.copyWith(
          color: AppColors.warmEspressoStep1,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),

    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: 0,
        shadowColor: Colors.transparent,
        backgroundColor: AppColors.warmEspressoStep6,
        foregroundColor: AppColors.warmEspressoStep1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        textStyle: textTheme.labelLarge?.copyWith(
          color: AppColors.warmEspressoStep1,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        elevation: 0,
        shadowColor: Colors.transparent,
        foregroundColor: AppColors.warmEspressoStep6,
        side: const BorderSide(color: AppColors.warmEspressoStep3, width: 1.0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        elevation: 0,
        shadowColor: Colors.transparent,
        foregroundColor: AppColors.warmEspressoStep6,
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.warmEspressoStep3,
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      hintStyle: textTheme.bodyMedium?.copyWith(
        color: AppColors.warmEspressoStep5,
      ),
      prefixIconColor: AppColors.warmEspressoStep5,
      suffixIconColor: AppColors.warmEspressoStep5,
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
          color: AppColors.warmEspressoStep6.withValues(alpha: 0.35),
          width: 1.0,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: AppColors.warmEspressoError,
          width: 1.0,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: AppColors.warmEspressoError,
          width: 1.0,
        ),
      ),
    ),

    dividerTheme: const DividerThemeData(
      color: AppColors.warmEspressoStep3,
      thickness: 1,
      space: 1,
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.warmEspressoStep2,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: AppColors.warmEspressoStep6.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      titleTextStyle: textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: AppColors.warmEspressoStep6,
      ),
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: AppColors.warmEspressoStep5,
      ),
    ),

    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.warmEspressoStep2,
      modalBackgroundColor: AppColors.warmEspressoStep2,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),

    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.warmEspressoStep1;
        }
        return AppColors.warmEspressoStep5;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.warmEspressoStep6;
        }
        return AppColors.warmEspressoStep3;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return Colors.transparent;
        }
        return AppColors.warmEspressoStep4;
      }),
    ),

    cupertinoOverrideTheme: const CupertinoThemeData(
      brightness: Brightness.dark,
      primaryColor: AppColors.warmEspressoStep6,
      barBackgroundColor: AppColors.warmEspressoStep1,
      scaffoldBackgroundColor: AppColors.warmEspressoStep1,
    ),
  );
}
