import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_typography.dart';
import 'glass_theme.dart';

/// Builds Greyboard's OLED pure pitch-black theme derived directly from Light
/// on `#000000` with `#0f1117` slate cards and `#3b82f6` primary accent.
ThemeData buildOledTheme({String languageCode = 'en'}) {
  const colorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.oledFilledButton,
    onPrimary: Colors.white,
    secondary: Color(0xFF60A5FA),
    onSecondary: Colors.black,
    secondaryContainer: AppColors.oledSurfaceElevated,
    onSecondaryContainer: AppColors.oledTextPrimary,
    surface: AppColors.oledSurface,
    onSurface: AppColors.oledTextPrimary,
    surfaceContainer: AppColors.oledCard,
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
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        textStyle: textTheme.labelLarge?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),

    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: 0,
        shadowColor: Colors.transparent,
        backgroundColor: AppColors.oledFilledButton,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        textStyle: textTheme.labelLarge?.copyWith(
          color: Colors.white,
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
        foregroundColor: AppColors.oledFilledButton,
      ),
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
        selectedForegroundColor: Colors.white,
        foregroundColor: AppColors.oledTextPrimary,
        backgroundColor: AppColors.oledSurface,
        side: const BorderSide(color: AppColors.oledBorder, width: 1.0),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.oledInputFill,
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      hintStyle: textTheme.bodyMedium?.copyWith(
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
          return Colors.white;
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
