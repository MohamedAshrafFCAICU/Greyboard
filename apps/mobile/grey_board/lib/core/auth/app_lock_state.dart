import 'package:equatable/equatable.dart';

/// State representation for Biometric App Lock.
class AppLockState extends Equatable {
  final bool isEnabled;
  final bool isLocked;
  final bool isAuthenticating;
  final bool isHardwareAvailable;
  final String? errorMessage;

  const AppLockState({
    this.isEnabled = false,
    this.isLocked = false,
    this.isAuthenticating = false,
    this.isHardwareAvailable = true,
    this.errorMessage,
  });

  AppLockState copyWith({
    bool? isEnabled,
    bool? isLocked,
    bool? isAuthenticating,
    bool? isHardwareAvailable,
    String? errorMessage,
  }) {
    return AppLockState(
      isEnabled: isEnabled ?? this.isEnabled,
      isLocked: isLocked ?? this.isLocked,
      isAuthenticating: isAuthenticating ?? this.isAuthenticating,
      isHardwareAvailable: isHardwareAvailable ?? this.isHardwareAvailable,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    isEnabled,
    isLocked,
    isAuthenticating,
    isHardwareAvailable,
    errorMessage,
  ];
}
