import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_typography.dart';
import 'glass_theme.dart';

/// Builds Greyboard's monochrome OLED pure `#000000` theme derived directly
/// from Light (`#0d0d0f`/`#141417` cards/surfaces, `#27272a` hairline borders,
/// `#fafafa` high-contrast primary CTA with `#09090b` ink).
ThemeData buildOledTheme({String languageCode = 'en'}) {
  const colorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.oledFilledButton,
    onPrimary: AppColors.oledOnPrimary,
    secondary: AppColors.oledSecondary,
    onSecondary: AppColors.oledOnPrimary,
    secondaryContainer: AppColors.oledSurfaceElevated,
    onSecondaryContainer: AppColors.oledTextPrimary,
    surface: AppColors.oledSurface,
    onSurface: AppColors.oledTextPrimary,
    surfaceContainerLowest: AppColors.oledCard,
    surfaceContainerLow: AppColors.oledCard,
    surfaceContainer: AppColors.oledCard,
    surfaceContainerHigh: AppColors.oledSurfaceElevated,
    surfaceContainerHighest: AppColors.oledSurface,
    onSurfaceVariant: AppColors.oledTextSecondary,
    outline: AppColors.oledBorder,
    outlineVariant: AppColors.oledDivider,
    error: AppColors.danger,
    onError: Colors.white,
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
    scaffoldBackgroundColor: AppColors.oledBackground,
    primaryColor: AppColors.oledFilledButton,
    dividerColor: AppColors.oledDivider,
    cardColor: AppColors.oledCard,
    canvasColor: AppColors.oledBackground,
    highlightColor: Colors.transparent,

    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),

    cardTheme: CardThemeData(
      color: AppColors.oledCard,
      elevation: 0,
      shadowColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.oledBorder, width: 1.0),
      ),
    ),

    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.oledCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.oledBorder, width: 1.0),
      ),
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.45),
      surfaceTintColor: Colors.transparent,
      position: PopupMenuPosition.under,
      textStyle: textTheme.bodyMedium?.copyWith(
        color: AppColors.oledTextPrimary,
      ),
    ),

    dropdownMenuTheme: DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: const WidgetStatePropertyAll(AppColors.oledCard),
        elevation: const WidgetStatePropertyAll(8),
        shadowColor: WidgetStatePropertyAll(
          Colors.black.withValues(alpha: 0.45),
        ),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppColors.oledBorder, width: 1.0),
          ),
        ),
      ),
    ),

    iconTheme: const IconThemeData(
      color: AppColors.oledTextPrimary,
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
        color: AppColors.oledTextPrimary,
        size: 22,
        weight: 600,
      ),
      titleTextStyle: textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: AppColors.oledTextPrimary,
      ),
    ),

    drawerTheme: const DrawerThemeData(
      backgroundColor: AppColors.oledSidebar,
      elevation: 0,
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        shadowColor: Colors.transparent,
        backgroundColor: AppColors.oledFilledButton,
        foregroundColor: AppColors.oledOnPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        textStyle: textTheme.labelLarge?.copyWith(
          color: AppColors.oledOnPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),

    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: 0,
        shadowColor: Colors.transparent,
        backgroundColor: AppColors.oledFilledButton,
        foregroundColor: AppColors.oledOnPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        textStyle: textTheme.labelLarge?.copyWith(
          color: AppColors.oledOnPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        elevation: 0,
        shadowColor: Colors.transparent,
        foregroundColor: AppColors.oledTextPrimary,
        side: const BorderSide(color: AppColors.oledBorder, width: 1.0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        elevation: 0,
        shadowColor: Colors.transparent,
        foregroundColor: AppColors.oledTextPrimary,
      ),
    ),

    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.oledFilledButton;
        }
        return Colors.transparent;
      }),
      checkColor: const WidgetStatePropertyAll(AppColors.oledOnPrimary),
      side: const BorderSide(color: AppColors.oledTextSecondary, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    ),

    chipTheme: ChipThemeData(
      backgroundColor: AppColors.oledSurfaceElevated,
      labelStyle: textTheme.labelSmall?.copyWith(
        color: AppColors.oledTextPrimary,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),

    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: AppColors.oledFilledButton,
        selectedForegroundColor: AppColors.oledOnPrimary,
        foregroundColor: AppColors.oledTextPrimary,
        backgroundColor: AppColors.oledSurface,
        side: const BorderSide(color: AppColors.oledBorder, width: 1.0),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.oledInputFill,
      constraints: const BoxConstraints(minHeight: 52),
      contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 16),
      hintStyle: textTheme.bodyMedium?.copyWith(
        fontSize: 15.0,
        color: AppColors.oledTextSecondary,
      ),
      prefixIconColor: AppColors.oledTextSecondary,
      suffixIconColor: AppColors.oledTextSecondary,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.oledBorder, width: 1.0),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.oledBorder, width: 1.0),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: AppColors.oledFilledButton,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.danger, width: 1.0),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.danger, width: 1.0),
      ),
    ),

    dividerTheme: const DividerThemeData(
      color: AppColors.oledDivider,
      thickness: 1,
      space: 1,
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.oledCard,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.oledBorder, width: 1.0),
      ),
      titleTextStyle: textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: AppColors.oledTextPrimary,
      ),
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: AppColors.oledTextSecondary,
      ),
    ),

    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.oledCard,
      modalBackgroundColor: AppColors.oledCard,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),

    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.oledOnPrimary;
        }
        return AppColors.oledTextSecondary;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.oledFilledButton;
        }
        return AppColors.oledSurface;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return Colors.transparent;
        }
        return AppColors.oledBorder;
      }),
    ),

    cupertinoOverrideTheme: const CupertinoThemeData(
      brightness: Brightness.dark,
      primaryColor: AppColors.oledFilledButton,
      barBackgroundColor: AppColors.oledBackground,
      scaffoldBackgroundColor: AppColors.oledBackground,
    ),
  );
}
