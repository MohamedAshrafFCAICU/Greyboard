import '../../../../core/utils/arabic_number_utils.dart';

/// Extracts confirmation/reset GUID codes or 6-digit OTPs from pasted links,
/// `[DEV-OTP]` console lines, email text, or raw user strings.
class AuthCodeExtractor {
  const AuthCodeExtractor._();

  static final RegExp _exactGuidRegex = RegExp(
    r'^(?:[0-9a-fA-F]{32}|[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})$',
  );

  static final RegExp _guidPattern = RegExp(
    r'(?:^|[^0-9a-fA-F])([0-9a-fA-F]{32}|[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})(?:$|[^0-9a-fA-F])',
  );

  static final RegExp _labeledOtpRegex = RegExp(
    r'(?:code|otp)\s*[=:]\s*(\d{6})(?!\d)',
    caseSensitive: false,
  );

  static final RegExp _exactOtpRegex = RegExp(r'^\d{6}$');

  static final RegExp _standaloneOtpRegex = RegExp(r'(?:^|\D)(\d{6})(?:\D|$)');

  static bool isGuid(String? raw) {
    if (raw == null) return false;
    return _exactGuidRegex.hasMatch(raw.trim());
  }

  static bool isSixDigitOtp(String? raw) {
    if (raw == null) return false;
    final normalized = ArabicNumberUtils.normalizeDigits(raw).trim();
    return _exactOtpRegex.hasMatch(normalized);
  }

  /// Extracts a 6-digit OTP in priority order:
  /// 1. Labeled `Code=123456` / `OTP: 123456`
  /// 2. Exact 6-digit trimmed string
  /// 3. Standalone 6-digit numeric sequence
  static String? extractSixDigitOtp(String raw) {
    final normalized = ArabicNumberUtils.normalizeDigits(raw).trim();
    if (normalized.isEmpty) return null;

    final labeledMatch = _labeledOtpRegex.firstMatch(normalized);
    if (labeledMatch != null) {
      return labeledMatch.group(1);
    }

    if (_exactOtpRegex.hasMatch(normalized)) {
      return normalized;
    }

    final standaloneMatch = _standaloneOtpRegex.firstMatch(normalized);
    if (standaloneMatch != null) {
      return standaloneMatch.group(1);
    }

    return null;
  }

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
        if (isGuid(lastSegment)) {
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
}
