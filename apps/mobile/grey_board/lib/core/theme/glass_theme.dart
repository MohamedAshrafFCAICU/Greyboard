import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Theme extension defining glassmorphism tokens for iOS liquid frosted glass surfaces.
@immutable
class GlassTheme extends ThemeExtension<GlassTheme> {
  const GlassTheme({
    required this.tint,
    required this.border,
    required this.highlight,
    this.shadow,
    this.blurSigma = 30.0,
    this.radius = 28.0,
  });

  /// Translucent background fill tint.
  final Color tint;

  /// Subtle hairline perimeter border.
  final Color border;

  /// Top-edge specular highlight sheen.
  final Color highlight;

  /// Floating ambient elevation shadows.
  final List<BoxShadow>? shadow;

  /// Backdrop filter blur sigma (30-40 for crystal clear frosted glass refraction).
  final double blurSigma;

  /// Corner radius of the glass dock.
  final double radius;

  /// Derives glass tokens dynamically from engine's [ColorScheme].
  factory GlassTheme.fromScheme(ColorScheme s) {
    final dark = s.brightness == Brightness.dark;
    final isOled = dark && s.surface == AppColors.oledSurface;

    if (isOled) {
      return GlassTheme(
        tint: s.surface.withValues(alpha: 0.50),
        border: AppColors.oledBorder.withValues(alpha: 0.60),
        highlight: Colors.white.withValues(alpha: 0.12),
        shadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.60),
            blurRadius: 24,
            spreadRadius: 0,
            offset: const Offset(0, 6),
          ),
        ],
        blurSigma: 30.0,
        radius: 28.0,
      );
    } else if (dark) {
      return GlassTheme(
        tint: s.surface.withValues(alpha: 0.50),
        border: s.onSurface.withValues(alpha: 0.14),
        highlight: Colors.white.withValues(alpha: 0.18),
        shadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 24,
            spreadRadius: 0,
            offset: const Offset(0, 6),
          ),
        ],
        blurSigma: 30.0,
        radius: 28.0,
      );
    } else {
      return GlassTheme(
        tint: s.surface.withValues(alpha: 0.72),
        border: Colors.white.withValues(alpha: 0.85),
        highlight: Colors.white.withValues(alpha: 0.90),
        shadow: const [],
        blurSigma: 30.0,
        radius: 28.0,
      );
    }
  }

  @override
  GlassTheme copyWith({
    Color? tint,
    Color? border,
    Color? highlight,
    List<BoxShadow>? shadow,
    double? blurSigma,
    double? radius,
  }) {
    return GlassTheme(
      tint: tint ?? this.tint,
      border: border ?? this.border,
      highlight: highlight ?? this.highlight,
      shadow: shadow ?? this.shadow,
      blurSigma: blurSigma ?? this.blurSigma,
      radius: radius ?? this.radius,
    );
  }

  @override
  GlassTheme lerp(ThemeExtension<GlassTheme>? other, double t) {
    if (other is! GlassTheme) return this;
    return GlassTheme(
      tint: Color.lerp(tint, other.tint, t)!,
      border: Color.lerp(border, other.border, t)!,
      highlight: Color.lerp(highlight, other.highlight, t)!,
      shadow: BoxShadow.lerpList(shadow, other.shadow, t),
      blurSigma: lerpDouble(blurSigma, other.blurSigma, t)!,
      radius: lerpDouble(radius, other.radius, t)!,
    );
  }
}
