import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController extends ChangeNotifier {
  ThemeController(this._prefs);
  final SharedPreferences _prefs;
  static const String _key = 'theme_mode';

  ThemeMode get mode {
    final String? v = _prefs.getString(_key);
    switch (v) {
      case 'dark':
        return ThemeMode.dark;
      case 'light':
        return ThemeMode.light;
      default:
        return ThemeMode.light;
    }
  }

  bool get isDark => mode == ThemeMode.dark;

  Future<void> setMode(ThemeMode mode) async {
    final String v = mode == ThemeMode.dark ? 'dark' : 'light';
    await _prefs.setString(_key, v);
    notifyListeners();
  }

  Future<void> toggle() => setMode(isDark ? ThemeMode.light : ThemeMode.dark);
}


