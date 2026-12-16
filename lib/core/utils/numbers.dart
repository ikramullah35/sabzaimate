/// Units offered by every quantity form.
const List<String> itemUnits = ['kg', 'g', 'man', 'dozen', 'piece', 'bundle'];

/// Turns Urdu (۰-۹) and Arabic (٠-٩) digits into 0-9.
String asciiDigits(String s) => s.replaceAllMapped(RegExp('[۰-۹٠-٩]'), (m) {
      final c = m[0]!.codeUnitAt(0);
      return '${c - (c >= 0x6F0 ? 0x6F0 : 0x660)}';
    });

/// Largest amount a form accepts. Keeps totals exact and readable.
const double maxAmount = 1e12;

/// Reads what a user typed: Urdu digits and thousands separators are fine.
/// Null when it is not a number the records can hold.
double? parseNumber(String text) {
  final clean = asciiDigits(text).replaceAll(RegExp(r'[,،٬\s]'), '').replaceAll('٫', '.');
  if (!RegExp(r'^\d*\.?\d*$').hasMatch(clean)) return null;
  final v = double.tryParse(clean);
  return v == null || v > maxAmount ? null : v;
}

/// Shows a stored number in full, without a trailing ".0", so opening and
/// saving a form never changes the value.
String numberText(double v) => v == v.truncateToDouble() && v.abs() < 1e15 ? v.toStringAsFixed(0) : v.toString();
