import 'dart:convert';

class Customer {
  const Customer({
    required this.id,
    required this.name,
    required this.phone,
    required this.address,
    required this.photoData,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String phone;
  final String address;
  final String? photoData; // base64 (web/mobile friendly)
  final DateTime createdAt;

  Customer copyWith({String? name, String? phone, String? address, String? photoData}) {
    return Customer(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      photoData: photoData ?? this.photoData,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'phone': phone,
        'address': address,
        'photoData': photoData,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Customer.fromMap(Map<String, dynamic> map) => Customer(
        id: map['id'] as String,
        name: map['name'] as String? ?? '',
        phone: map['phone'] as String? ?? '',
        address: map['address'] as String? ?? '',
        photoData: map['photoData'] as String?,
        createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ?? DateTime.now(),
      );

  static String encodeList(List<Customer> items) => jsonEncode(items.map((e) => e.toMap()).toList());
  static List<Customer> decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => Customer.fromMap(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }
}
