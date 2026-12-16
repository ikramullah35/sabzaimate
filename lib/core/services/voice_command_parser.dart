import '../utils/numbers.dart';

/// Parsed result of a voice command.
class VoiceIntent {
  const VoiceIntent({
    required this.action,
    required this.fields,
    required this.displayText,
    this.rawText,
  });

  /// addSale | addUdhar | addPayment | addWaste | addExpense | addCustomer |
  /// addPurchase | unknown
  final String action;
  final Map<String, dynamic> fields;
  final String displayText;
  final String? rawText;

  bool get isKnown => action != 'unknown';

  // Fields may come from an AI model, so their types are always checked.

  /// A positive number, or null when it was not said.
  double? number(String key) {
    final v = fields[key];
    final n = v is num ? v.toDouble() : (v is String ? parseNumber(v) : null);
    return n != null && n > 0 && n <= maxAmount ? n : null;
  }

  String text(String key) => fields[key] is String ? (fields[key] as String).trim() : '';

  /// Always one of [itemUnits].
  String get unit => itemUnits.contains(fields['unit']) ? fields['unit'] as String : 'kg';
}

/// Parses Urdu, Roman Urdu, and mixed Urdu-English spoken commands into structured
/// [VoiceIntent] objects that can pre-fill app forms.
class VoiceCommandParser {
  // ─── Numbers (digits, Urdu script and Roman Urdu) ──────────────────────────
  static const _wordNums = <String, double>{
    'ایک': 1, 'aik': 1, 'ek': 1, 'one': 1,
    'دو': 2, 'do': 2, 'dou': 2, 'two': 2,
    'تین': 3, 'teen': 3, 'tin': 3, 'three': 3,
    'چار': 4, 'char': 4, 'chaar': 4, 'four': 4,
    'پانچ': 5, 'paanch': 5, 'panch': 5, 'five': 5,
    'چھ': 6, 'chhe': 6, 'chay': 6, 'six': 6,
    'سات': 7, 'saat': 7, 'seven': 7,
    'آٹھ': 8, 'aath': 8, 'eight': 8,
    'نو': 9, 'nau': 9, 'nine': 9,
    'دس': 10, 'das': 10, 'ten': 10,
    'بارہ': 12, 'barah': 12, 'twelve': 12,
    'پندرہ': 15, 'pandrah': 15, 'fifteen': 15,
    'بیس': 20, 'bees': 20, 'bis': 20, 'twenty': 20,
    'پچیس': 25, 'pachees': 25,
    'تیس': 30, 'tees': 30, 'thirty': 30,
    'چالیس': 40, 'chalees': 40, 'forty': 40,
    'پچاس': 50, 'pachaas': 50, 'pachas': 50, 'pachhas': 50, 'fifty': 50,
    'ساٹھ': 60, 'saath': 60, 'sixty': 60,
    'ستر': 70, 'sattar': 70, 'seventy': 70,
    'اسی': 80, 'assi': 80, 'eighty': 80,
    'نوے': 90, 'nabbe': 90, 'ninety': 90,
  };
  static const _multipliers = <String, double>{
    'سو': 100, 'sau': 100, 'so': 100, 'hundred': 100,
    'ہزار': 1000, 'hazar': 1000, 'hazaar': 1000, 'thousand': 1000,
    'لاکھ': 100000, 'lakh': 100000,
  };

  /// Whole words and numbers, in spoken order. "5kg" becomes "5", "kg".
  static List<String> _words(String lower) =>
      RegExp(r'\d+(?:[.,]\d+)*|[^\s\d.,،۔!?"()]+').allMatches(lower).map((m) => m[0]!).toList();

  /// Every number said, with the position of the word after it.
  /// "paanch sau" is one number, 500; "do kilo aloo sau" is 2 and 100.
  static List<(double, int)> _numbers(List<String> words) {
    final out = <(double, int)>[];
    double total = 0, part = 0;
    bool open = false;
    bool afterMultiplier = false;
    void close(int next) {
      if (total + part > 0) out.add((total + part, next));
      total = part = 0;
      open = afterMultiplier = false;
    }

    for (int i = 0; i < words.length; i++) {
      final multiplier = _multipliers[words[i]];
      if (multiplier != null) {
        final base = part == 0 ? 1.0 : part;
        if (multiplier == 100) {
          part = base * 100;
        } else {
          total += base * multiplier;
          part = 0;
        }
        open = afterMultiplier = true;
        continue;
      }
      final value = _wordNums[words[i]] ?? (RegExp(r'^\d').hasMatch(words[i]) ? parseNumber(words[i]) : null);
      if (value == null) {
        if (open) close(i);
        continue;
      }
      // "do sau pachaas" is 250, but "100 5 kilo" is two numbers.
      if (open && !(afterMultiplier && value < 100)) close(i);
      part += value;
      open = true;
      afterMultiplier = false;
    }
    if (open) close(words.length);
    return out;
  }

  // ─── Common vegetable items ─────────────────────────────────────────────────
  static const _items = <String, String>{
    // Roman Urdu
    'aloo': 'آلو', 'alu': 'آلو',
    'tamatar': 'ٹماٹر', 'tamater': 'ٹماٹر', 'tomato': 'ٹماٹر',
    'pyaz': 'پیاز', 'piyaz': 'پیاز', 'onion': 'پیاز',
    'mirch': 'مرچ', 'chilli': 'مرچ', 'chili': 'مرچ',
    'gobhi': 'گوبھی', 'cauliflower': 'گوبھی', 'phool gobhi': 'گوبھی',
    'palak': 'پالک', 'spinach': 'پالک',
    'gajar': 'گاجر', 'carrot': 'گاجر',
    'matar': 'مٹر', 'peas': 'مٹر',
    'baingan': 'بینگن', 'eggplant': 'بینگن', 'brinjal': 'بینگن',
    'kaddu': 'کدو', 'pumpkin': 'کدو',
    'tori': 'توری', 'zucchini': 'توری', 'ghia tori': 'توری',
    'karela': 'کریلا', 'bitter gourd': 'کریلا',
    'lauki': 'لوکی', 'ghia': 'لوکی', 'bottle gourd': 'لوکی',
    'arbi': 'اروی', 'taro': 'اروی',
    'lehsan': 'لہسن', 'garlic': 'لہسن',
    'adrak': 'ادرک', 'ginger': 'ادرک',
    'haldi': 'ہلدی', 'turmeric': 'ہلدی',
    'dhaniya': 'دھنیا', 'coriander': 'دھنیا',
    'pudina': 'پودینہ', 'mint': 'پودینہ',
    'saag': 'ساگ', 'greens': 'ساگ',
    'bhindi': 'بھنڈی', 'okra': 'بھنڈی', 'lady finger': 'بھنڈی',
    // Urdu script
    'آلو': 'آلو', 'ٹماٹر': 'ٹماٹر', 'پیاز': 'پیاز', 'مرچ': 'مرچ',
    'گوبھی': 'گوبھی', 'پالک': 'پالک', 'گاجر': 'گاجر', 'مٹر': 'مٹر',
    'بینگن': 'بینگن', 'کدو': 'کدو', 'توری': 'توری', 'کریلا': 'کریلا',
    'لوکی': 'لوکی', 'اروی': 'اروی', 'لہسن': 'لہسن', 'ادرک': 'ادرک',
    'بھنڈی': 'بھنڈی', 'دھنیا': 'دھنیا', 'ساگ': 'ساگ',
  };

  static String? _extractItem(String text) {
    final lower = text.toLowerCase();
    // Try longer keys first to avoid partial matches
    final sorted = _items.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
    for (final key in sorted) {
      if (lower.contains(key) || text.contains(key)) return _items[key];
    }
    return null;
  }

  // ─── Unit extraction ────────────────────────────────────────────────────────
  static const _unitWords = <String, String>{
    'کلو': 'kg', 'kilo': 'kg', 'kg': 'kg', 'kilogram': 'kg',
    'گرام': 'g', 'gram': 'g', 'grams': 'g', 'g': 'g',
    'من': 'man', 'mann': 'man', 'man': 'man', 'maund': 'man',
    'درجن': 'dozen', 'dozen': 'dozen', 'darjan': 'dozen',
    'عدد': 'piece', 'piece': 'piece', 'pieces': 'piece', 'adad': 'piece', 'nag': 'piece',
    'بنڈل': 'bundle', 'گڈی': 'bundle', 'bundle': 'bundle', 'gatha': 'bundle', 'gaddi': 'bundle',
  };

  /// Whole words only: "mandi" must not read as "man" (40 kg).
  static String _extractUnit(List<String> words) => words.map((w) => _unitWords[w]).nonNulls.firstOrNull ?? 'kg';

  // ─── Keyword helpers ────────────────────────────────────────────────────────
  static bool _has(String lower, List<String> keys) => keys.any(lower.contains);

  // ─── Main parse entry point ─────────────────────────────────────────────────
  /// Anything that was not said is left out of the fields, never guessed.
  static VoiceIntent parse(String rawText) {
    VoiceIntent intent(String action, Map<String, dynamic> fields, String displayText) =>
        VoiceIntent(action: action, fields: fields, displayText: displayText, rawText: rawText);

    if (rawText.trim().isEmpty) return intent('unknown', {}, 'کچھ سنائی نہیں دیا۔');

    final normalized = asciiDigits(rawText);
    final lower = normalized.toLowerCase();
    final words = _words(lower);
    final spoken = _numbers(words);
    final unit = _extractUnit(words);
    final item = _extractItem(normalized) ?? '';

    // A single number is a quantity when a unit follows it ("5 kilo aloo"),
    // otherwise a price ("aloo 100 rupay").
    final two = spoken.length >= 2;
    final onlyQty = spoken.length == 1 && spoken.first.$2 < words.length && _unitWords.containsKey(words[spoken.first.$2]);
    // "aloo 100 rupay 5 kilo" names the price first.
    final swapped = two &&
        !_unitWords.containsKey(words.elementAtOrNull(spoken[0].$2)) &&
        _unitWords.containsKey(words.elementAtOrNull(spoken[1].$2));
    final double? qty = two ? spoken[swapped ? 1 : 0].$1 : (onlyQty ? spoken.first.$1 : null);
    final double? price = two ? spoken[swapped ? 0 : 1].$1 : (onlyQty ? null : spoken.firstOrNull?.$1);
    final double? amount = spoken.lastOrNull?.$1;

    String rupees(double? v) => v == null ? '' : ' — ${numberText(v)} روپے';
    final goods = [if (qty != null) '${numberText(qty)} $unit', if (item.isNotEmpty) item].join(' ');
    final goodsAndRate = '$goods${price == null ? '' : '${rupees(price)} فی $unit'}';

    // ── Expense ──────────────────────────────────────────────────────────────
    if (_has(lower, ['kharcha', 'kharche', 'kharch', 'expense', 'خرچہ', 'خرچے', 'اخراجات'])) {
      final (title, category) = _has(lower, ['bijli', 'electric', 'بجلی']) ? ('بجلی', 'Electricity')
          : _has(lower, ['transport', 'gaari', 'گاڑی', 'ٹرانسپورٹ']) ? ('ٹرانسپورٹ', 'Transport')
          : _has(lower, ['kiraya', 'rent', 'کرایہ']) ? ('کرایہ', 'Rent')
          : _has(lower, ['labor', 'labour', 'mazdoor', 'مزدور']) ? ('مزدور اجرت', 'Labour')
          : ('دکان خرچہ', 'Other');
      return intent('addExpense', {'amount': ?amount, 'title': title, 'category': category}, 'خرچہ: $title${rupees(amount)}');
    }

    // ── Waste ────────────────────────────────────────────────────────────────
    if (_has(lower, ['waste', 'zaaya', 'zaya', 'kharab', 'ضائع', 'ویسٹ', 'خراب', 'barbad', 'برباد', 'khatam', 'saṛ'])) {
      return intent('addWaste', {'item': item, 'qty': ?qty, 'unit': unit, 'amount': ?price}, 'ویسٹ: $goods${rupees(price)}');
    }

    // ── Payment received ──────────────────────────────────────────────────────
    if (_has(lower, ['payment', 'wasool', 'وصول', 'mila', 'mile', 'ملے', 'ملا', 'ada kiya', 'ادا کیا', 'paisa diya', 'paisa dia'])) {
      return intent('addPayment', {'amount': ?amount}, 'ادائیگی موصول${rupees(amount)}');
    }

    // ── Udhar / Khata ────────────────────────────────────────────────────────
    if (_has(lower, ['udhar', 'udhaar', 'ادھار', 'khata', 'khaate', 'کھاتہ', 'کھاتے', 'credit', 'baad mein', 'baaki'])) {
      // With a quantity and a rate it is a sale that was not paid for.
      if (item.isNotEmpty && qty != null && price != null) {
        return intent('addSale', {'item': item, 'qty': qty, 'unit': unit, 'rate': price, 'payStatus': 'udhar'},
            'ادھار فروخت: $goodsAndRate\nکل: ${numberText(qty * price)} روپے');
      }
      return intent('addUdhar', {'amount': ?amount, 'item': item}, 'ادھار${rupees(amount)}');
    }

    // ── New customer ─────────────────────────────────────────────────────────
    if (_has(lower, ['naya customer', 'new customer', 'نیا کسٹمر', 'customer banao', 'customer add', 'naam se'])) {
      return intent('addCustomer', {}, 'نیا کسٹمر شامل کریں');
    }

    // ── Purchase ─────────────────────────────────────────────────────────────
    if (_has(lower, ['kharida', 'khareeda', 'purchase', 'خریدا', 'خریدے', 'mandi', 'منڈی', 'laya', 'لایا', 'mangwaya'])) {
      return intent('addPurchase', {'item': item, 'qty': ?qty, 'unit': unit, 'rate': ?price}, 'خرید: $goodsAndRate');
    }

    // ── Sale (default when numbers + item or enough numbers) ─────────────────
    if (two || (item.isNotEmpty && spoken.isNotEmpty)) {
      final partial = _has(lower, ['adha', 'kuch', 'partial', 'آدھا']);
      return intent(
        'addSale',
        {'item': item, 'qty': ?qty, 'unit': unit, 'rate': ?price, 'payStatus': partial ? 'partial' : 'paid'},
        ['فروخت: $goodsAndRate', if (qty != null && price != null) 'کل: ${numberText(qty * price)} روپے'].join('\n'),
      );
    }

    return intent('unknown', {}, 'سمجھ نہیں آیا۔ مثال: "5 کلو آلو 100 روپے" یا "500 روپے خرچہ"');
  }
}
