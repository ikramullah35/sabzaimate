import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'voice_command_parser.dart';

/// Parses a voice command using the Gemini API.
/// Falls back to [VoiceCommandParser] on any error or if [apiKey] is empty.
class GeminiVoiceParser {
  /// Google keeps this alias on its current Flash model. Numbered versions
  /// are switched off after a while, which silently disabled this feature.
  static const _model = 'gemini-flash-latest';

  static const _prompt = '''
You are an AI assistant for SabziMate, a vegetable shop management app used in Pakistan.
Parse the following voice command (spoken in Urdu, Roman Urdu, or English) and return ONLY valid JSON.

Respond with this exact JSON structure:
{
  "action": "addSale|addUdhar|addPayment|addWaste|addExpense|addCustomer|addPurchase|unknown",
  "fields": {
    "item": "vegetable name",
    "qty": 5.0,
    "unit": "kg",
    "rate": 100.0,
    "total": 500.0,
    "amount": 0.0,
    "title": "expense title",
    "category": "Other",
    "payStatus": "paid"
  },
  "displayText": "Urdu summary of the command"
}

Action rules:
- addSale: selling vegetables (فروخت، بیچا، sale)
- addUdhar: credit/debt given to customer (ادھار، کھاتہ، udhar)
- addPayment: payment received from customer (وصول، payment، ملا)
- addWaste: spoiled/wasted produce (ضائع، ویسٹ، خراب، waste)
- addExpense: shop expense (خرچہ، expense)
- addCustomer: add new customer (نیا کسٹمر، new customer)
- addPurchase: buying stock from market (خریدا، منڈی، purchased)
- unknown: cannot determine intent

Field rules:
- Only include fields relevant to the action, and leave out anything that was not said
- category: Rent, Transport, Electricity, Labour, Packaging, Other
- qty, rate, total, amount must be numbers (not strings)
- unit: kg, g, man, dozen, piece, bundle (default: kg)
- payStatus: paid, udhar, partial (default: paid)
- displayText must be in Urdu
- Extract Urdu/Arabic-Indic numerals too: ۰=0 ۱=1 ۲=2 ۳=3 ۴=4 ۵=5 ۶=6 ۷=7 ۸=8 ۹=9

Voice command: "VOICE_TEXT"

Return ONLY the JSON object, no markdown, no explanation.
''';

  static Future<VoiceIntent> parse(String text, String apiKey) async {
    if (apiKey.isEmpty) return VoiceCommandParser.parse(text);

    try {
      final model = GenerativeModel(model: _model, apiKey: apiKey);
      final filledPrompt = _prompt.replaceAll('VOICE_TEXT', text);
      final response = await model
          .generateContent([Content.text(filledPrompt)])
          .timeout(const Duration(seconds: 10));

      final raw = response.text ?? '';

      // Extract JSON — Gemini sometimes wraps it in ```json ... ```
      String jsonStr = raw;
      final mdMatch = RegExp(r'```(?:json)?\s*([\s\S]*?)```').firstMatch(raw);
      if (mdMatch != null) {
        jsonStr = mdMatch.group(1)!;
      } else {
        final objMatch = RegExp(r'\{[\s\S]*\}').firstMatch(raw);
        if (objMatch != null) jsonStr = objMatch.group(0)!;
      }

      final json = jsonDecode(jsonStr) as Map<String, dynamic>;
      final action = json['action'] as String? ?? 'unknown';
      final rawFields = (json['fields'] as Map<String, dynamic>?) ?? {};
      final displayText = json['displayText'] as String? ?? text;

      return VoiceIntent(
        action: action,
        fields: rawFields,
        displayText: displayText,
        rawText: text,
      );
    } catch (e) {
      // Any error (network, parse, timeout) → keyword fallback
      return VoiceCommandParser.parse(text);
    }
  }
}
