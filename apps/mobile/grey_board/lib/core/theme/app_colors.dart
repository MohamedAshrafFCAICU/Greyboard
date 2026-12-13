import 'package:material_ui/material_ui.dart';

/// Central color palette tokens for Greyboard.
///
/// Light tokens are extracted directly from `apps/web` monochrome stylesheets
/// (`#f5f6f8` canvas, `#ffffff` cards/topbar/sidebar/inputs, `#0f1117` charcoal
/// ink & primary CTA, `#e2e5ea`/`#e8eaed` hairline borders, `#6c757d` muted text).
/// OLED tokens are derived directly from Light on pure `#000000` black with
/// `#0d0d0f`/`#141417` surfaces, `#111114` inputs, and `#fafafa` crisp CTA (`#09090b` ink).
class AppColors {
  const AppColors._();

  // -------------------------
  // CORE MONOCHROME BRAND & NEUTRAL PALETTE
  // -------------------------
  static const Color primary = Color(0xFF0F1117);
  static const Color primaryDark = Color(0xFF09090B);
  static const Color primaryIndigo = Color(0xFF18181B);
  static const Color secondary = Color(0xFF27272A);

  static const Color accentPurple = Color(0xFF7C3AED);
  static const Color accentRose = Color(0xFFE11D48);
  static const Color accentViolet = Color(0xFF8B5CF6);
  static const Color accentCyan = Color(0xFF06B6D4);

  // -------------------------
  // FUNCTIONAL STATUS COLORS (Extracted from apps/web)
  // -------------------------
  static const Color success = Color(0xFF198754);
  static const Color successLight = Color(0xFFD1FAE5);
  static const Color danger = Color(0xFFDC3545);
  static const Color dangerLight = Color(0xFFFEE2E2);
  static const Color warning = Color(0xFFD97706);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color info = Color(0xFF27272A);
  static const Color infoLight = Color(0xFFF4F4F5);

  // -------------------------
  // BRAND GRADIENTS (Monochrome Charcoal)
  // -------------------------
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0F1117), Color(0xFF27272A)],
  );

  static const LinearGradient timerGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF0F1117), Color(0xFF374151)],
  );

  // -------------------------
  // GREYBOARD LIGHT THEME COLORS (Extracted from apps/web)
  // -------------------------
  static const Color lightBackground = Color(0xFFF5F6F8);
  static const Color lightSidebar = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightSurface = Color(0xFFF3F4F6);
  static const Color lightSurfaceElevated = Color(0xFFF1F3F6);
  static const Color lightFilledButton = Color(0xFF0F1117);
  static const Color lightTextPrimary = Color(0xFF0F1117);
  static const Color lightTextSecondary = Color(0xFF6C757D);
  static const Color lightDivider = Color(0xFFE8EAED);
  static const Color lightBorder = Color(0xFFE2E5EA);
  static const Color lightInputFill = Colors.white;

  // -------------------------
  // GREYBOARD OLED THEME COLORS (Derived from Light on Pure #000000)
  // -------------------------
  static const Color oledBackground = Colors.black;
  static const Color oledSidebar = Colors.black;
  static const Color oledCard = Color(0xFF0D0D0F);
  static const Color oledSurface = Color(0xFF141417);
  static const Color oledSurfaceElevated = Color(0xFF1C1C21);
  static const Color oledFilledButton = Color(0xFFFAFAFA);
  static const Color oledOnPrimary = Color(0xFF09090B);
  static const Color oledSecondary = Color(0xFFD4D4D8);
  static const Color oledTextPrimary = Color(0xFFFAFAFA);
  static const Color oledTextSecondary = Color(0xFFA1A1AA);
  static const Color oledDivider = Color(0xFF1F1F23);
  static const Color oledBorder = Color(0xFF27272A);
  static const Color oledInputFill = Color(0xFF111114);

  // -------------------------
  // SIGNATURE PALETTE 1: OBSIDIAN PLUM
  // -------------------------
  static const Color obsidianPlumStep1 = Color(0xFF17151C);
  static const Color obsidianPlumStep2 = Color(0xFF292531);
  static const Color obsidianPlumStep3 = Color(0xFF45404F);
  static const Color obsidianPlumStep4 = Color(0xFF716879);
  static const Color obsidianPlumStep5 = Color(0xFFAAA2B3);
  static const Color obsidianPlumStep6 = Color(0xFFE2DDE7);
  static const Color obsidianPlumSuccess = Color(0xFF7CC49B);
  static const Color obsidianPlumWarning = Color(0xFFE5B567);
  static const Color obsidianPlumError = Color(0xFFE07A88);
  static const Color obsidianPlumInfo = Color(0xFFB49CE6);

  // -------------------------
  // SIGNATURE PALETTE 2: WARM ESPRESSO
  // -------------------------
  static const Color warmEspressoStep1 = Color(0xFF211B1A);
  static const Color warmEspressoStep2 = Color(0xFF382A28);
  static const Color warmEspressoStep3 = Color(0xFF60433D);
  static const Color warmEspressoStep4 = Color(0xFF916B60);
  static const Color warmEspressoStep5 = Color(0xFFC1A094);
  static const Color warmEspressoStep6 = Color(0xFFE8D8CE);
  static const Color warmEspressoSuccess = Color(0xFF88C48B);
  static const Color warmEspressoWarning = Color(0xFFE8B05C);
  static const Color warmEspressoError = Color(0xFFE2786D);
  static const Color warmEspressoInfo = Color(0xFFD49B7E);

  // -------------------------
  // SIGNATURE PALETTE 3: MIDNIGHT NORDIC
  // -------------------------
  static const Color midnightNordicStep1 = Color(0xFF111522);
  static const Color midnightNordicStep2 = Color(0xFF1E263B);
  static const Color midnightNordicStep3 = Color(0xFF303D59);
  static const Color midnightNordicStep4 = Color(0xFF536684);
  static const Color midnightNordicStep5 = Color(0xFF98A9C4);
  static const Color midnightNordicStep6 = Color(0xFFDCE3EF);
  static const Color midnightNordicSuccess = Color(0xFF69C9A0);
  static const Color midnightNordicWarning = Color(0xFFEBCB8B);
  static const Color midnightNordicError = Color(0xFFE06C75);
  static const Color midnightNordicInfo = Color(0xFF81A1C1);

  static const Color errorRed = danger;
}
