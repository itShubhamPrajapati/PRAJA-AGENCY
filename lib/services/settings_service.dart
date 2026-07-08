import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static SharedPreferences? _prefs;

  static Future<SharedPreferences> get _instance async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  static Future<void> setBool(String key, bool value) async {
    final prefs = await _instance;
    await prefs.setBool(key, value);
  }

  static Future<bool> getBool(String key, {bool defaultValue = false}) async {
    final prefs = await _instance;
    return prefs.getBool(key) ?? defaultValue;
  }

  static Future<void> setInt(String key, int value) async {
    final prefs = await _instance;
    await prefs.setInt(key, value);
  }

  static Future<int> getInt(String key, {int defaultValue = 0}) async {
    final prefs = await _instance;
    return prefs.getInt(key) ?? defaultValue;
  }

  static Future<void> setString(String key, String value) async {
    final prefs = await _instance;
    await prefs.setString(key, value);
  }

  static Future<String> getString(String key, {String defaultValue = ''}) async {
    final prefs = await _instance;
    return prefs.getString(key) ?? defaultValue;
  }

  static Future<void> setStringList(String key, List<String> value) async {
    final prefs = await _instance;
    await prefs.setStringList(key, value);
  }

  static Future<List<String>> getStringList(String key, {List<String> defaultValue = const []}) async {
    final prefs = await _instance;
    return prefs.getStringList(key) ?? defaultValue;
  }

  static Future<void> setDouble(String key, double value) async {
    final prefs = await _instance;
    await prefs.setDouble(key, value);
  }

  static Future<double> getDouble(String key, {double defaultValue = 0.0}) async {
    final prefs = await _instance;
    return prefs.getDouble(key) ?? defaultValue;
  }

  static Future<void> remove(String key) async {
    final prefs = await _instance;
    await prefs.remove(key);
  }

  static Future<void> clear() async {
    final prefs = await _instance;
    await prefs.clear();
  }

  static const String keyNotificationsEnabled = 'notifications_enabled';
  static const String keyDarkMode = 'dark_mode';
  static const String keySessionTimeout = 'session_timeout';
  static const String keyLoginLogs = 'login_logs';
  static const String keyAutomationEnabled = 'automation_enabled';
  static const String keyLastActivity = 'last_activity';

  static Future<void> recordLogin(String deviceName) async {
    final now = DateTime.now();
    final logEntry = '${now.toIso8601String()}|$deviceName';
    final logs = await getStringList(keyLoginLogs);
    logs.add(logEntry);
    if (logs.length > 50) {
      logs.removeRange(0, logs.length - 50);
    }
    await setStringList(keyLoginLogs, logs);
  }

  static Future<List<Map<String, String>>> getLoginLogs() async {
    final logs = await getStringList(keyLoginLogs);
    return logs.map((log) {
      final parts = log.split('|');
      return {
        'timestamp': parts.isNotEmpty ? parts[0] : '',
        'device': parts.length > 1 ? parts[1] : 'Unknown',
      };
    }).toList();
  }

  static Future<void> updateLastActivity() async {
    await _instance.then((prefs) async {
      await prefs.setInt(keyLastActivity, DateTime.now().millisecondsSinceEpoch);
    });
  }

  static Future<int> getLastActivity() async {
    final prefs = await _instance;
    return prefs.getInt(keyLastActivity) ?? 0;
  }
}