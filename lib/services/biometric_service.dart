import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_darwin/local_auth_darwin.dart';

class BiometricService {
  // Singleton architecture
  static final BiometricService _instance = BiometricService._internal();

  factory BiometricService() {
    return _instance;
  }

  BiometricService._internal();

  final LocalAuthentication _auth = LocalAuthentication();

  /// Verify if the physical device actively supports FaceID / Fingerprint / Iris scanners
  Future<bool> isBiometricAvailable() async {
    try {
      final canAuthenticateWithBiometrics = await _auth.canCheckBiometrics;
      final canAuthenticate =
          canAuthenticateWithBiometrics || await _auth.isDeviceSupported();
      return canAuthenticate;
    } on PlatformException catch (_) {
      return false;
    }
  }

  /// Engages the Native OS Biometric prompt to verify identity.
  /// Returns [true] if identity is validated, [false] if cancelled or failed.
  Future<bool> authenticateUser() async {
    try {
      final isAvailable = await isBiometricAvailable();
      if (!isAvailable) return false;

      final bool didAuthenticate = await _auth.authenticate(
        localizedReason: 'Scan Fingerprint or Face to unlock Ticket Manager Pro',
        biometricOnly: true,
        sensitiveTransaction: true,
        persistAcrossBackgrounding: true,
        authMessages: const <AuthMessages>[
          AndroidAuthMessages(
            signInTitle: 'App Lock',
            cancelButton: 'Use PIN',
          ),
          IOSAuthMessages(
            cancelButton: 'Use PIN',
          ),
        ],
      );
      return didAuthenticate;
    } on PlatformException catch (e) {
      print('Biomertic Error: $e');
      return false;
    }
  }
}
