import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LangController extends ChangeNotifier {
  LangController(this._prefs);
  final SharedPreferences _prefs;
  static const _key = 'app_lang';

  /// 'ur' = Urdu (default)  |  'en' = English
  String get lang => _prefs.getString(_key) ?? 'ur';
  bool get isUrdu => lang == 'ur';
  bool get isEnglish => lang == 'en';

  Future<void> setLang(String code) async {
    await _prefs.setString(_key, code);
    notifyListeners();
  }

  Future<void> toggle() => setLang(isUrdu ? 'en' : 'ur');
}

/// Translate helper — returns Urdu or English string based on current language.
String t(BuildContext ctx, String ur, String en) {
  try {
    final scope = ctx.dependOnInheritedWidgetOfExactType<_LangInherited>();
    return (scope?.controller.isUrdu ?? true) ? ur : en;
  } catch (_) {
    return ur;
  }
}

/// InheritedWidget that makes LangController available anywhere in the tree.
class LangScope extends StatelessWidget {
  const LangScope({super.key, required this.controller, required this.child});
  final LangController controller;
  final Widget child;

  static LangController of(BuildContext ctx) =>
      ctx.dependOnInheritedWidgetOfExactType<_LangInherited>()!.controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, _) => _LangInherited(controller: controller, child: child),
    );
  }
}

class _LangInherited extends InheritedWidget {
  const _LangInherited({required this.controller, required super.child});
  final LangController controller;

  @override
  bool updateShouldNotify(_LangInherited old) => old.controller.lang != controller.lang;
}
