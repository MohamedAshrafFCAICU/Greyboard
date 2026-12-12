import 'package:material_ui/material_ui.dart';

/// Generic role-based access control widget and route path-normalization guard.
///
/// Renders [child] only when [isAuthenticated] is true and [currentRole] is
/// contained in [allowedRoles]. Otherwise renders [fallback] (defaults to
/// [SizedBox.shrink]).
class RbacGuard<TRole> extends StatelessWidget {
  const RbacGuard({
    required this.currentRole,
    required this.allowedRoles,
    required this.child,
    super.key,
    this.isAuthenticated = true,
    this.fallback,
  });

  final TRole? currentRole;
  final List<TRole> allowedRoles;
  final bool isAuthenticated;
  final Widget child;
  final Widget? fallback;

  /// Normalizes URL paths defensively to defeat path-traversal bypasses
  /// (e.g. `/admin/../home`, `//admin`, trailing slashes, or percent-encoded dots).
  static String normalizePath(String rawPath) {
    var decoded = rawPath.trim();
    try {
      decoded = Uri.decodeFull(decoded);
    } catch (_) {}

    final withoutQuery = decoded.split('?').first.split('#').first;
    final segments = <String>[];
    for (final segment in withoutQuery.split('/')) {
      if (segment.isEmpty || segment == '.') continue;
      if (segment == '..') {
        if (segments.isNotEmpty) {
          segments.removeLast();
        }
        continue;
      }
      segments.add(segment);
    }
    return '/${segments.join('/')}';
  }

  @override
  Widget build(BuildContext context) {
    if (isAuthenticated &&
        currentRole != null &&
        allowedRoles.contains(currentRole)) {
      return child;
    }
    return fallback ?? const SizedBox.shrink();
  }
}
