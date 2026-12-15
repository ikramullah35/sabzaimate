import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../localization/urdu_strings.dart';
import 'app_scope.dart';

class LangController extends ChangeNotifier {
  LangController(this._prefs);
  final SharedPreferences _prefs;
  static const _key = 'app_lang';
  static const List<String> supported = ['en', 'ur', 'both'];

  /// 'ur' = Urdu (default)  |  'en' = English  |  'both' = English + Urdu
  String get lang {
    final saved = _prefs.getString(_key);
    return supported.contains(saved) ? saved! : 'ur';
  }

  bool get isUrdu => lang == 'ur';
  bool get isEnglish => lang == 'en';
  bool get isBoth => lang == 'both';

  /// Only the Urdu-only mode mirrors the layout. Bilingual text leads with
  /// English, so it keeps the left-to-right layout.
  Locale get locale => Locale(isUrdu ? 'ur' : 'en');

  Future<void> setLang(String code) async {
    if (!supported.contains(code)) return;
    await _prefs.setString(_key, code);
    notifyListeners();
  }
}

/// Keeps a right-to-left run intact inside a left-to-right sentence.
String _rtl(String s) => '\u2067$s\u2069';

/// Keeps phone numbers, emails and amounts in order inside Urdu text.
String ltr(String s) => '\u2066$s\u2069';

String _pick(String mode, String ur, String en, String separator) => switch (mode) {
      'ur' => ur,
      'both' => ur == en ? en : '$en$separator${_rtl(ur)}',
      _ => en,
    };

/// Picks between two strings supplied inline.
String t(BuildContext ctx, String ur, String en) => _pick(LangScope.modeOf(ctx), ur, en, ' | ');

/// Translates an English string using [urduStrings].
///
/// `{name}` placeholders are filled from [args]; `{cur}` is always the shop
/// currency. Text without a translation is returned unchanged.
String tr(BuildContext ctx, String en, {Map<String, Object> args = const {}, String separator = ' | '}) {
  final needsCurrency = en.contains('{cur}');
  return trFor(LangScope.modeOf(ctx), en, args: {...args, if (needsCurrency) 'cur': ProfileScope.currencyOf(ctx)}, separator: separator);
}

/// [tr] for text shown outside the widget tree, such as notifications.
String trFor(String mode, String en, {Map<String, Object> args = const {}, String separator = ' | '}) {
  String fill(String s) {
    var out = s;
    args.forEach((k, v) => out = out.replaceAll('{$k}', '$v'));
    return out;
  }

  final ur = urduStrings[en];
  return ur == null ? fill(en) : _pick(mode, fill(ur), fill(en), separator);
}

/// A [Text] that translates itself, so call sites can stay `const`.
class TrText extends StatelessWidget {
  const TrText(this.text, {super.key, this.style, this.maxLines, this.overflow, this.textAlign, this.stacked = false});
  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  /// Puts the two languages on separate lines in bilingual mode.
  final bool stacked;

  @override
  Widget build(BuildContext context) => Text(
        tr(context, text, separator: stacked ? '\n' : ' | '),
        style: style,
        maxLines: maxLines,
        overflow: overflow,
        textAlign: textAlign,
      );
}

/// Single-line translated label for input decorations.
class TrLabel extends StatelessWidget {
  const TrLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(tr(context, text), maxLines: 1, overflow: TextOverflow.ellipsis);
}

/// InheritedWidget that makes LangController available anywhere in the tree.
class LangScope extends StatelessWidget {
  const LangScope({super.key, required this.controller, required this.child});
  final LangController controller;
  final Widget child;

  static LangController of(BuildContext ctx) =>
      ctx.dependOnInheritedWidgetOfExactType<_LangInherited>()!.controller;

  /// Active language code; English when no scope is present.
  static String modeOf(BuildContext ctx) =>
      ctx.dependOnInheritedWidgetOfExactType<_LangInherited>()?.lang ?? 'en';

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, _) => _LangInherited(controller: controller, lang: controller.lang, child: child),
    );
  }
}

class _LangInherited extends InheritedWidget {
  const _LangInherited({required this.controller, required this.lang, required super.child});
  final LangController controller;
  final String lang;

  @override
  bool updateShouldNotify(_LangInherited old) => old.lang != lang;
}
