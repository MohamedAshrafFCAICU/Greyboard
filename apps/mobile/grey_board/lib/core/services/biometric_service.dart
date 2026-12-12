import 'package:local_auth/local_auth.dart';

/// Contract defining client-side biometric operations (Face ID / Fingerprint / Device PIN).
abstract class IBiometricService {
  /// Returns whether the device hardware supports biometrics and has enrolled credentials.
  Future<bool> isBiometricAvailable();

  /// Retrieves the list of enrolled biometric types (e.g. face, fingerprint).
  Future<List<BiometricType>> getAvailableBiometrics();

  /// Prompts the native OS biometric or device credential (PIN/Pattern/Passcode) authentication dialog.
  /// Returns true if authentication succeeded, false otherwise.
  Future<bool> authenticate({
    required String localizedReason,
    bool biometricOnly = false,
    bool persistAcrossBackgrounding = true,
  });
}

/// Production implementation of [IBiometricService] delegating to [LocalAuthentication].
class BiometricServiceImpl implements IBiometricService {
  final LocalAuthentication localAuth;

  BiometricServiceImpl({required this.localAuth});

  @override
  Future<bool> isBiometricAvailable() async {
    try {
      final isSupported = await localAuth.isDeviceSupported();
      final canCheck = await localAuth.canCheckBiometrics;
      return isSupported || canCheck;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await localAuth.getAvailableBiometrics();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<bool> authenticate({
    required String localizedReason,
    bool biometricOnly = false,
    bool persistAcrossBackgrounding = true,
  }) async {
    try {
      return await localAuth.authenticate(
        localizedReason: localizedReason,
        biometricOnly: biometricOnly,
        persistAcrossBackgrounding: persistAcrossBackgrounding,
      );
    } catch (_) {
      return false;
    }
  }
}
