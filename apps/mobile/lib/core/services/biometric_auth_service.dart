import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

import 'app_logger.dart';

/// Abstract biometric authentication client for testability.
abstract class BiometricAuthClient {
  Future<bool> isSupported();

  Future<bool> authenticate({
    required String localizedReason,
    bool biometricOnly = false,
  });
}

/// Concrete biometric authentication service backed by `local_auth`.
class LocalBiometricAuthService implements BiometricAuthClient {
  LocalBiometricAuthService({LocalAuthentication? auth})
      : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  bool get _isSupportedMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<bool> isSupported() async {
    if (!_isSupportedMobilePlatform) return false;
    try {
      final supported = await _auth.isDeviceSupported();
      if (supported) return true;
      return await _auth.canCheckBiometrics;
    } on LocalAuthException {
      return false;
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'LocalBiometricAuthService.isSupported');
      return false;
    }
  }

  @override
  Future<bool> authenticate({
    required String localizedReason,
    bool biometricOnly = false,
  }) async {
    if (!_isSupportedMobilePlatform) return false;
    try {
      return await _auth.authenticate(
        localizedReason: localizedReason,
        biometricOnly: biometricOnly,
      );
    } on LocalAuthException {
      return false;
    } catch (error, stack) {
      AppLogger.capture(
        error,
        stack,
        tag: 'LocalBiometricAuthService.authenticate',
      );
      return false;
    }
  }
}
