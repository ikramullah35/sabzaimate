/// Parsed result of a voice command.
class VoiceIntent {
  const VoiceIntent({
    required this.action,
    required this.fields,
    required this.displayText,
    this.rawText,
  });

  /// addSale | addUdhar | addPayment | addWaste | addExpense | addCustomer | unknown
  final String action;
  final Map<String, dynamic> fields;
  final String displayText;
  final String? rawText;

  bool get isKnown => action != 'unknown';

  VoiceIntent copyWith({Map<String, dynamic>? fields}) =>
      VoiceIntent(action: action, fields: fields ?? this.fields, displayText: displayText, rawText: rawText);
}

/// Parses Urdu, Roman Urdu, and mixed Urdu-English spoken commands into structured
/// [VoiceIntent] objects that can pre-fill app forms.
class VoiceCommandParser {
  // ─── Numeral normalization (Urdu/Arabic-Indic → ASCII) ─────────────────────
  static String _norm(String s) {
    const src = '۰۱۲۳۴۵۶۷۸۹';
    var r = s;
    for (var i = 0; i < 10; i++) {
      r = r.replaceAll(src[i], '$i');
    }
    return r;
  }

  // ─── Extract all positive numbers from text ─────────────────────────────────
  static List<double> _nums(String text) =>
      RegExp(r'(\d+(?:[.,]\d+)?)')
          .allMatches(text)
          .map((m) => double.tryParse(m.group(1)!.replaceAll(',', '')) ?? 0)
          .where((n) => n > 0)
          .toList();

  // ─── Word numbers (Urdu script + Roman Urdu) ───────────────────────────────
  static const _wordNums = <String, double>{
    'ایک': 1, 'aik': 1, 'ek': 1,
    'دو': 2, 'do': 2, 'dou': 2,
    'تین': 3, 'teen': 3, 'tin': 3,
    'چار': 4, 'char': 4, 'chaar': 4,
    'پانچ': 5, 'paanch': 5, 'panch': 5,
    'چھ': 6, 'chhe': 6, 'chay': 6,
    'سات': 7, 'saat': 7,
    'آٹھ': 8, 'aath': 8,
    'نو': 9, 'nau': 9,
    'دس': 10, 'das': 10,
    'بارہ': 12, 'barah': 12,
    'پندرہ': 15, 'pandrah': 15,
    'بیس': 20, 'bees': 20, 'bis': 20,
    'پچیس': 25, 'pachees': 25,
    'تیس': 30, 'tees': 30,
    'چالیس': 40, 'chalees': 40,
    'پچاس': 50, 'pachaas': 50, 'pachhas': 50,
    'ساٹھ': 60, 'saath': 60,
    'ستر': 70, 'sattar': 70,
    'اسی': 80, 'assi': 80,
    'نوے': 90, 'nabbe': 90,
    'سو': 100, 'sau': 100, 'so': 100,
    'دو سو': 200, 'do sau': 200,
    'تین سو': 300, 'teen sau': 300,
    'پانچ سو': 500, 'paanch sau': 500, 'panch sau': 500,
    'ہزار': 1000, 'hazar': 1000,
    'دو ہزار': 2000, 'do hazar': 2000,
    'پانچ ہزار': 5000, 'paanch hazar': 5000,
    'دس ہزار': 10000, 'das hazar': 10000,
  };

  static double? _wordNum(String lower) {
    // Try multi-word first (longer matches take priority)
    for (final entry in _wordNums.entries) {
      if (lower.contains(entry.key)) return entry.value;
    }
    return null;
  }

  static List<double> _allNums(String text) {
    final digits = _nums(text);
    if (digits.isNotEmpty) return digits;
    final w = _wordNum(text.toLowerCase());
    return w != null ? [w] : [];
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
  static String _extractUnit(String lower) {
    if (lower.contains('کلو') || lower.contains('kilo') || lower.contains('kg') || lower.contains('kilogram')) return 'kg';
    if (lower.contains('گرام') || lower.contains('gram') || lower.contains(' g ')) return 'g';
    if (lower.contains('من') || lower.contains('mann') || lower.contains('man')) return 'man';
    if (lower.contains('درجن') || lower.contains('dozen')) return 'dozen';
    if (lower.contains('عدد') || lower.contains('piece') || lower.contains('adad') || lower.contains('nag')) return 'piece';
    if (lower.contains('بنڈل') || lower.contains('bundle') || lower.contains('gatha')) return 'bundle';
    return 'kg';
  }

  // ─── Keyword helpers ────────────────────────────────────────────────────────
  static bool _has(String lower, List<String> keys) => keys.any(lower.contains);

  // ─── Main parse entry point ─────────────────────────────────────────────────
  static VoiceIntent parse(String rawText) {
    if (rawText.trim().isEmpty) {
      return VoiceIntent(action: 'unknown', fields: {}, displayText: 'کچھ سنائی نہیں دیا۔', rawText: rawText);
    }

    final normalized = _norm(rawText);
    final lower = normalized.toLowerCase();
    final nums = _allNums(normalized);

    // ── Expense ──────────────────────────────────────────────────────────────
    if (_has(lower, ['kharcha', 'kharche', 'kharch', 'expense', 'خرچہ', 'خرچے', 'اخراجات'])) {
      final amount = nums.isNotEmpty ? nums.last : 0;
      final title = _has(lower, ['dukan', 'shop', 'دکان']) ? 'دکان خرچہ'
          : _has(lower, ['transport', 'kiraya', 'کرایہ']) ? 'ٹرانسپورٹ'
          : _has(lower, ['labor', 'mazdoor', 'مزدور']) ? 'مزدور اجرت'
          : 'دکان خرچہ';
      return VoiceIntent(
        action: 'addExpense',
        fields: {'amount': amount, 'title': title, 'category': 'Operations'},
        displayText: 'خرچہ: $title — ${amount.round()} روپے',
        rawText: rawText,
      );
    }

    // ── Waste ────────────────────────────────────────────────────────────────
    if (_has(lower, ['waste', 'zaaya', 'zaya', 'kharab', 'ضائع', 'ویسٹ', 'خراب', 'barbad', 'برباد', 'khatam', 'saṛ'])) {
      final item = _extractItem(normalized) ?? '';
      final qty = nums.isNotEmpty ? nums.first : 1.0;
      final unit = _extractUnit(lower);
      final amount = nums.length >= 2 ? nums.last : qty * 20;
      return VoiceIntent(
        action: 'addWaste',
        fields: {'item': item, 'qty': qty, 'unit': unit, 'amount': amount},
        displayText: 'ویسٹ: $qty $unit $item — ${amount.round()} روپے',
        rawText: rawText,
      );
    }

    // ── Payment received ──────────────────────────────────────────────────────
    if (_has(lower, ['payment', 'wasool', 'وصول', 'mila', 'mile', 'ملے', 'ملا', 'ada kiya', 'ادا کیا', 'paisa diya', 'paisa dia'])) {
      final amount = nums.isNotEmpty ? nums.last : 0;
      return VoiceIntent(
        action: 'addPayment',
        fields: {'amount': amount},
        displayText: 'ادائیگی موصول: ${amount.round()} روپے',
        rawText: rawText,
      );
    }

    // ── Udhar / Khata ────────────────────────────────────────────────────────
    if (_has(lower, ['udhar', 'udhaar', 'ادھار', 'khata', 'khaate', 'کھاتہ', 'کھاتے', 'credit', 'baad mein', 'baaki'])) {
      final amount = nums.isNotEmpty ? nums.last : 0;
      return VoiceIntent(
        action: 'addUdhar',
        fields: {'amount': amount},
        displayText: 'ادھار: ${amount.round()} روپے',
        rawText: rawText,
      );
    }

    // ── New customer ─────────────────────────────────────────────────────────
    if (_has(lower, ['naya customer', 'new customer', 'نیا کسٹمر', 'customer banao', 'customer add', 'naam se'])) {
      return VoiceIntent(
        action: 'addCustomer',
        fields: {},
        displayText: 'نیا کسٹمر شامل کریں',
        rawText: rawText,
      );
    }

    // ── Purchase ─────────────────────────────────────────────────────────────
    if (_has(lower, ['kharida', 'khareeda', 'purchase', 'خریدا', 'خریدے', 'mandi', 'منڈی', 'laya', 'لایا', 'mangwaya'])) {
      final item = _extractItem(normalized) ?? '';
      final qty = nums.isNotEmpty ? nums.first : 1.0;
      final rate = nums.length >= 2 ? nums[1] : 0.0;
      final unit = _extractUnit(lower);
      return VoiceIntent(
        action: 'addPurchase',
        fields: {'item': item, 'qty': qty, 'unit': unit, 'rate': rate, 'total': qty * rate},
        displayText: 'خرید: $qty $unit $item — ${rate.round()} روپے فی $unit',
        rawText: rawText,
      );
    }

    // ── Sale (default when numbers + item or enough numbers) ─────────────────
    final item = _extractItem(normalized);
    if (nums.length >= 2 || (item != null && nums.isNotEmpty)) {
      // Try to figure out qty vs rate
      // Pattern: "[qty] kilo [item] [rate] rupay"
      // Pattern: "[item] [qty] kilo [rate] rupay"
      double qty = 1;
      double rate = 0;

      if (nums.length >= 2) {
        qty = nums.first;
        rate = nums[1];
      } else if (nums.length == 1) {
        // Only one number — assume it's the rate
        rate = nums.first;
      }

      final unit = _extractUnit(lower);
      final total = qty * rate;

      // Determine payment status from keywords
      String payStatus = 'paid';
      if (_has(lower, ['udhar', 'ادھار', 'baad', 'credit'])) { payStatus = 'udhar'; }
      else if (_has(lower, ['adha', 'kuch', 'partial', 'آدھا'])) { payStatus = 'partial'; }

      return VoiceIntent(
        action: 'addSale',
        fields: {
          'item': item ?? '',
          'qty': qty,
          'unit': unit,
          'rate': rate,
          'total': total,
          'payStatus': payStatus,
        },
        displayText: 'فروخت: $qty $unit ${item ?? ''} — ${rate.round()} روپے فی $unit\nکل: ${total.round()} روپے',
        rawText: rawText,
      );
    }

    return VoiceIntent(
      action: 'unknown',
      fields: {},
      displayText: 'سمجھ نہیں آیا۔ مثال: "5 کلو آلو 100 روپے" یا "500 روپے خرچہ"',
      rawText: rawText,
    );
  }
}
