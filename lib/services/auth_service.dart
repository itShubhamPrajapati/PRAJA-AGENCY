import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const String _keyLoggedIn = 'is_logged_in';
  static const String _keyGuest = 'is_guest';
  static const String _keyUserEmail = 'user_email';
  static const String _keyUserName = 'user_name';
  static const String _keyUserId = 'user_id';
  
  static const String guestUserId = 'guest_user';

  static String generateUserId() {
    return 'user_${DateTime.now().millisecondsSinceEpoch}';
  }

  static Future<void> setUserId(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserId, userId);
  }

  static Future<String> getCurrentUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUserId) ?? guestUserId;
  }

  static Future<void> login({
    String? email,
    String? name,
    String? userId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLoggedIn, true);
    await prefs.setBool(_keyGuest, false);
    if (email != null) {
      await prefs.setString(_keyUserEmail, email);
    }
    if (name != null) {
      await prefs.setString(_keyUserName, name);
    }
    if (userId != null) {
      await prefs.setString(_keyUserId, userId);
    } else {
      final existingId = prefs.getString(_keyUserId);
      if (existingId == null) {
        await prefs.setString(_keyUserId, generateUserId());
      }
    }
  }

  static Future<void> loginAsGuest({String? name}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLoggedIn, true);
    await prefs.setBool(_keyGuest, true);
    await prefs.setString(_keyUserName, name ?? 'Guest');
    await prefs.setString(_keyUserId, guestUserId);
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLoggedIn, false);
    await prefs.setBool(_keyGuest, false);
    await prefs.remove(_keyUserEmail);
    await prefs.remove(_keyUserName);
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyLoggedIn) ?? false;
  }

  static Future<bool> isGuest() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyGuest) ?? false;
  }

  static Future<String?> getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUserEmail);
  }

  static Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUserName);
  }

  static Future<void> upgradeFromGuest({required String email, required String name}) async {
    final prefs = await SharedPreferences.getInstance();
    final newUserId = generateUserId();
    await prefs.setBool(_keyLoggedIn, true);
    await prefs.setBool(_keyGuest, false);
    await prefs.setString(_keyUserEmail, email);
    await prefs.setString(_keyUserName, name);
    await prefs.setString(_keyUserId, newUserId);
  }
}