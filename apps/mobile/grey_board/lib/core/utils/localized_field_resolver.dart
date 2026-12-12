/// Resolves bilingual backend JSON fields with seamless fallback when Arabic
/// columns (`*Ar`, `*_ar`, `*Arabic`) are absent or empty.
class LocalizedFieldResolver {
  const LocalizedFieldResolver._();

  /// Resolves [baseKey] from [json].
  ///
  /// When [isArabic] is `true`, inspects `${baseKey}Ar`, `${baseKey}_ar`,
  /// `${baseKey}Arabic` (both camelCase and PascalCase), and nested
  /// `json[baseKey]['ar']` when `json[baseKey]` is a [Map]. Falls back to the
  /// default [baseKey] value (camelCase, PascalCase, or nested `['en']`) and
  /// finally [fallback] without ever throwing on missing columns.
  static String resolve(
    Map<String, dynamic> json,
    String baseKey, {
    required bool isArabic,
    String fallback = '',
  }) {
    if (baseKey.isEmpty) return fallback;

    final pascalKey = _toPascalCase(baseKey);
    final camelKey = _toCamelCase(baseKey);

    if (isArabic) {
      final arabicKeys = <String>{
        '${camelKey}Ar',
        '${camelKey}_ar',
        '${camelKey}Arabic',
        '${pascalKey}Ar',
        '${pascalKey}_ar',
        '${pascalKey}Arabic',
        '${baseKey}Ar',
        '${baseKey}_ar',
        '${baseKey}Arabic',
      };
      for (final key in arabicKeys) {
        final resolved = _asNonEmptyString(json[key]);
        if (resolved != null) return resolved;
      }

      for (final key in <String>{baseKey, camelKey, pascalKey}) {
        final raw = json[key];
        if (raw is Map) {
          final nestedAr = _asNonEmptyString(raw['ar'] ?? raw['Ar']);
          if (nestedAr != null) return nestedAr;
        }
      }
    }

    for (final key in <String>{baseKey, camelKey, pascalKey}) {
      final raw = json[key];
      if (raw is Map) {
        final nestedDefault = _asNonEmptyString(
          raw['en'] ?? raw['En'] ?? raw['default'],
        );
        if (nestedDefault != null) return nestedDefault;
      } else {
        final resolved = _asNonEmptyString(raw);
        if (resolved != null) return resolved;
      }
    }

    return fallback;
  }

  static String? _asNonEmptyString(dynamic value) {
    if (value == null || value is Map || value is List) return null;
    final trimmed = value.toString().trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static String _toPascalCase(String key) {
    if (key.isEmpty) return key;
    return '${key[0].toUpperCase()}${key.substring(1)}';
  }

  static String _toCamelCase(String key) {
    if (key.isEmpty) return key;
    return '${key[0].toLowerCase()}${key.substring(1)}';
  }
}
