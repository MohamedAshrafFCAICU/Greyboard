import 'package:flutter/widgets.dart';

/// Centralized bottom clearance and layout dimension helper (Rule 9).
class AppLayout {
  const AppLayout._();

  static const double defaultPadding = 16.0;
  static const double cardRadius = 18.0;
  static const double navigationDrawerWidth = 304.0;

  /// Lifts centered short screens to optical center (`41%` slack above /
  /// `59%` below), compensating for top system status bar + `AppBar` chrome.
  static const Alignment opticalCenterAlignment = Alignment(0, -0.18);

  /// Returns the reactive bottom clearance required for scrollable views and lists
  /// to clear navigation chrome.
  ///
  /// - On Desktop (width >= 1024): navigation resides in permanent sidebar -> 24.0 + viewPadding.bottom + extra.
  /// - On Mobile / Tablet (width < 1024): floating glass dock is active -> 110.0 + viewPadding.bottom + extra.
  static double bottomShellClearance(
    BuildContext context, {
    double extra = 0.0,
  }) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 1024) {
      return 24.0 + bottomInset + extra;
    }
    return 110.0 + bottomInset + extra;
  }

  /// Returns bottom clearance for standalone modal sheets and screens.
  static double bottomSafeClearance(
    BuildContext context, {
    double base = 24.0,
  }) {
    return base + MediaQuery.paddingOf(context).bottom;
  }

  /// Returns bottom clearance for modal bottom sheets containing inputs,
  /// accounting for both soft keyboard insets and system gesture navigation bar.
  static double bottomSheetClearance(
    BuildContext context, {
    double extra = 20.0,
  }) {
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
    final viewPadding = MediaQuery.viewPaddingOf(context).bottom;
    return viewInsets + (viewInsets > 0 ? 12.0 : viewPadding) + extra;
  }

  /// Returns bottom clearance for pushed [FeatureSubScreenShell] routes
  /// without the floating bottom navigation dock.
  ///
  /// Reserves `88.0 + viewPadding.bottom + extra` on `<600px` mobile viewports
  /// when [hasFab] is true so the FAB never overlaps the final list card;
  /// otherwise returns `24.0 + viewPadding.bottom + extra`.
  static double subScreenBottomClearance(
    BuildContext context, {
    bool hasFab = false,
    double extra = 0.0,
  }) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final width = MediaQuery.sizeOf(context).width;
    if (hasFab && width < 600) {
      return 88.0 + bottomInset + extra;
    }
    return 24.0 + bottomInset + extra;
  }
}
