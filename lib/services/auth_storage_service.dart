import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthStorageService {
  // Singleton pattern architecture
  static final AuthStorageService _instance = AuthStorageService._internal();

  factory AuthStorageService() {
    return _instance;
  }

  AuthStorageService._internal();

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  static const String _keyPin = 'app_lock_pin';
  static const String _keyBiometricEnabled = 'app_lock_biometric_enabled';

  /// Securely save a 4-digit PIN
  Future<void> savePin(String pin) async {
    await _secureStorage.write(key: _keyPin, value: pin);
  }

  /// Read the securely stored PIN (returns null if non-existent)
  Future<String?> getPin() async {
    return await _secureStorage.read(key: _keyPin);
  }

  /// Destroy the PIN record securely
  Future<void> deletePin() async {
    await _secureStorage.delete(key: _keyPin);
  }

  /// Check if a PIN configuration physically exists
  Future<bool> hasPin() async {
    final pin = await getPin();
    return pin != null && pin.isNotEmpty;
  }

  /// Enable or Disable the Biometric Authentication toggle flag
  Future<void> setBiometricEnabled(bool isEnabled) async {
    await _secureStorage.write(key: _keyBiometricEnabled, value: isEnabled.toString());
  }

  /// Check if the user specifically toggled Biometrics locally
  Future<bool> isBiometricEnabled() async {
    final value = await _secureStorage.read(key: _keyBiometricEnabled);
    return value == 'true';
  }
}
