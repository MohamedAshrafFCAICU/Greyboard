import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/utils/snackbar_utils.dart';
import 'auth_code_extractor.dart';

/// Shared clipboard extraction helper for 6-digit OTP auth screens.
Future<String?> pasteSixDigitOtpFromClipboard(BuildContext context) async {
  final data = await Clipboard.getData(Clipboard.kTextPlain);
  final raw = data?.text ?? '';
  final extracted = AuthCodeExtractor.extractSixDigitOtp(raw);
  if (!context.mounted) return null;
  if (extracted == null) {
    SnackBarUtils.showWarning(context, context.l10n.otpNoCodeInClipboardToast);
    return null;
  }
  SnackBarUtils.showInfo(context, context.l10n.otpPasteSuccessToast);
  return extracted;
}
