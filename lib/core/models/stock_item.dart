import 'dart:convert';

class StockItem {
  const StockItem({required this.id, required this.name, required this.quantity, required this.unit, required this.updatedAt});
  final String id;
  final String name;
  final double quantity;
  final String unit;
  final DateTime updatedAt;

  StockItem copyWith({String? name, double? quantity, String? unit, DateTime? updatedAt}) => StockItem(id: id, name: name ?? this.name, quantity: quantity ?? this.quantity, unit: unit ?? this.unit, updatedAt: updatedAt ?? this.updatedAt);
  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'quantity': quantity, 'unit': unit, 'updatedAt': updatedAt.toIso8601String()};
  factory StockItem.fromMap(Map<String, dynamic> m) => StockItem(id: m['id'] as String? ?? '', name: m['name'] as String? ?? '', quantity: (m['quantity'] as num?)?.toDouble() ?? 0, unit: m['unit'] as String? ?? 'kg', updatedAt: DateTime.tryParse(m['updatedAt'] as String? ?? '') ?? DateTime.now());
  static String encodeList(List<StockItem> items) => jsonEncode(items.map((e) => e.toMap()).toList());
  static List<StockItem> decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => StockItem.fromMap(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }
}
