import 'package:shared_preferences/shared_preferences.dart';

class SessionService {
  static const String tokenKey = 'token';
  static const String userKey = 'user';
  static const String roleKey = 'role';

  static Future<void> saveSession({
    required String token,
    required String user,
    required String role,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(tokenKey, token);
    await prefs.setString(userKey, user);
    await prefs.setString(roleKey, role);
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(tokenKey);
  }

  static Future<String?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(userKey);
  }

  static Future<String?> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(roleKey);
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(tokenKey);
    await prefs.remove(userKey);
    await prefs.remove(roleKey);
  }
}
