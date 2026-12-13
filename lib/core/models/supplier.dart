import 'dart:convert';

class Supplier {
  const Supplier({required this.id, required this.name, required this.phone, required this.address, required this.createdAt});
  final String id;
  final String name;
  final String phone;
  final String address;
  final DateTime createdAt;

  Supplier copyWith({String? name, String? phone, String? address}) => Supplier(id: id, name: name ?? this.name, phone: phone ?? this.phone, address: address ?? this.address, createdAt: createdAt);
  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'phone': phone, 'address': address, 'createdAt': createdAt.toIso8601String()};
  factory Supplier.fromMap(Map<String, dynamic> m) => Supplier(id: m['id'] as String? ?? '', name: m['name'] as String? ?? '', phone: m['phone'] as String? ?? '', address: m['address'] as String? ?? '', createdAt: DateTime.tryParse(m['createdAt'] as String? ?? '') ?? DateTime.now());
  static String encodeList(List<Supplier> items) => jsonEncode(items.map((e) => e.toMap()).toList());
  static List<Supplier> decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => Supplier.fromMap(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }
}
