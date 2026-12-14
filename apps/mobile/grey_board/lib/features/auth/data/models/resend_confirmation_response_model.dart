import '../../../../core/utils/arabic_number_utils.dart';
import '../../domain/entities/resend_confirmation_result.dart';

class ResendConfirmationResponseModel {
  final String message;
  final int cooldownSeconds;

  const ResendConfirmationResponseModel({
    required this.message,
    required this.cooldownSeconds,
  });

  factory ResendConfirmationResponseModel.fromJson(Map<String, dynamic> json) {
    final message = (json['message'] ?? json['Message'] ?? '')
        .toString()
        .trim();
    final rawCooldown = json['cooldownSeconds'] ?? json['CooldownSeconds'];
    final cooldown = rawCooldown is int
        ? rawCooldown
        : (rawCooldown is num
              ? rawCooldown.toInt()
              : (ArabicNumberUtils.tryParseInt(rawCooldown?.toString()) ?? 60));

    return ResendConfirmationResponseModel(
      message: message,
      cooldownSeconds: cooldown > 0 ? cooldown : 60,
    );
  }

  ResendConfirmationResult toEntity() {
    return ResendConfirmationResult(
      message: message,
      cooldownSeconds: cooldownSeconds,
    );
  }
}
