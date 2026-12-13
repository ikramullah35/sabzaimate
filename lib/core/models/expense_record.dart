import 'dart:convert';

class ExpenseRecord {
  const ExpenseRecord({required this.id, required this.title, required this.category, required this.amount, required this.date, required this.paymentMethod, required this.note});
  final String id;
  final String title;
  final String category;
  final double amount;
  final DateTime date;
  final String paymentMethod;
  final String note;

  Map<String, dynamic> toMap() => {'id': id, 'title': title, 'category': category, 'amount': amount, 'date': date.toIso8601String(), 'paymentMethod': paymentMethod, 'note': note};
  factory ExpenseRecord.fromMap(Map<String, dynamic> m) => ExpenseRecord(id: m['id'] as String? ?? '', title: m['title'] as String? ?? '', category: m['category'] as String? ?? 'Other', amount: (m['amount'] as num?)?.toDouble() ?? 0, date: DateTime.tryParse(m['date'] as String? ?? '') ?? DateTime.now(), paymentMethod: m['paymentMethod'] as String? ?? 'Cash', note: m['note'] as String? ?? '');
  static String encodeList(List<ExpenseRecord> items) => jsonEncode(items.map((e) => e.toMap()).toList());
  static List<ExpenseRecord> decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => ExpenseRecord.fromMap(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }
}
