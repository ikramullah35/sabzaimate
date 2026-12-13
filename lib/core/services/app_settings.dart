import 'package:shared_preferences/shared_preferences.dart';

/// App-level settings stored in SharedPreferences (not tied to a user profile).
class AppSettings {
  static const _geminiKey = 'gemini_api_key';

  static Future<String> getGeminiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_geminiKey) ?? '';
  }

  static Future<void> setGeminiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_geminiKey, key.trim());
  }
}
