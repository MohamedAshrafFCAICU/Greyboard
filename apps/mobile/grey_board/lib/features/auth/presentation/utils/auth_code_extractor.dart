/// Extracts a confirmation or reset GUID code from pasted links, email text,
/// or raw strings without stripping non-GUID custom codes.
class AuthCodeExtractor {
  const AuthCodeExtractor._();

  static final RegExp _guidPattern = RegExp(
    r'(?:^|[^0-9a-fA-F])([0-9a-fA-F]{32}|[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})(?:$|[^0-9a-fA-F])',
  );

  static String extract(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';

    final uri = Uri.tryParse(trimmed);
    if (uri != null) {
      final queryCode = uri.queryParameters['code']?.trim();
      if (queryCode != null && queryCode.isNotEmpty) {
        return queryCode;
      }
      if (uri.hasScheme && uri.pathSegments.isNotEmpty) {
        final lastSegment = uri.pathSegments.last.trim();
        if (_isExactGuid(lastSegment)) {
          return lastSegment;
        }
      }
    }

    final match = _guidPattern.firstMatch(trimmed);
    if (match != null) {
      return match.group(1) ?? trimmed;
    }

    return trimmed;
  }

  static bool _isExactGuid(String value) {
    return RegExp(
      r'^(?:[0-9a-fA-F]{32}|[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})$',
    ).hasMatch(value.trim());
  }
}
