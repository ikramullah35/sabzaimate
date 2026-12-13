import 'dart:convert';

enum PaymentStatus { paid, udhar, partial }

extension PaymentStatusX on PaymentStatus {
  String get label {
    switch (this) {
      case PaymentStatus.paid:
        return 'Paid';
      case PaymentStatus.udhar:
        return 'Udhar';
      case PaymentStatus.partial:
        return 'Partial';
    }
  }

  static PaymentStatus fromName(String? v) {
    return PaymentStatus.values.firstWhere((e) => e.name == v, orElse: () => PaymentStatus.udhar);
  }
}

class KhataEntry {
  const KhataEntry({
    required this.id,
    required this.customerId,
    required this.type, // sale, cash_sale, sale_credit, payment_received, waste, udhar
    required this.itemName,
    required this.quantity,
    required this.unit,
    required this.rate,
    required this.totalAmount,
    required this.paidAmount,
    required this.status,
    required this.note,
    required this.date,
  });

  final String id;
  final String customerId;
  final String type;
  final String itemName;
  final double quantity;
  final String unit;
  final double rate;
  final double totalAmount;
  final double paidAmount;
  final PaymentStatus status;
  final String note;
  final DateTime date;

  double get udharAmount => (totalAmount - paidAmount).clamp(0, double.infinity);
  double get creditImpact {
    // positive means customer owes more; negative means payment received
    if (type == 'payment_received') return -paidAmount;
    if (type == 'waste') return 0;
    return udharAmount;
  }

  bool get isSale => type == 'sale' || type == 'cash_sale' || type == 'sale_credit' || type == 'udhar_sale';
  bool get isWaste => type == 'waste';
  bool get isPayment => type == 'payment_received';
  bool get isUdhar => (isSale && udharAmount > 0) || type == 'udhar';

  KhataEntry copyWith({
    String? customerId,
    String? type,
    String? itemName,
    double? quantity,
    String? unit,
    double? rate,
    double? totalAmount,
    double? paidAmount,
    PaymentStatus? status,
    String? note,
    DateTime? date,
  }) {
    return KhataEntry(
      id: id,
      customerId: customerId ?? this.customerId,
      type: type ?? this.type,
      itemName: itemName ?? this.itemName,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      rate: rate ?? this.rate,
      totalAmount: totalAmount ?? this.totalAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      status: status ?? this.status,
      note: note ?? this.note,
      date: date ?? this.date,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'customerId': customerId,
        'type': type,
        'itemName': itemName,
        'quantity': quantity,
        'unit': unit,
        'rate': rate,
        'totalAmount': totalAmount,
        'paidAmount': paidAmount,
        'status': status.name,
        'note': note,
        'date': date.toIso8601String(),
      };

  factory KhataEntry.fromMap(Map<String, dynamic> map) => KhataEntry(
        id: map['id'] as String,
        customerId: map['customerId'] as String? ?? '',
        type: map['type'] as String? ?? 'sale_credit',
        itemName: map['itemName'] as String? ?? '',
        quantity: (map['quantity'] as num?)?.toDouble() ?? 0,
        unit: map['unit'] as String? ?? 'kg',
        rate: (map['rate'] as num?)?.toDouble() ?? 0,
        totalAmount: (map['totalAmount'] as num?)?.toDouble() ?? 0,
        paidAmount: (map['paidAmount'] as num?)?.toDouble() ?? 0,
        status: PaymentStatusX.fromName(map['status'] as String?),
        note: map['note'] as String? ?? '',
        date: DateTime.tryParse(map['date'] as String? ?? '') ?? DateTime.now(),
      );

  static String encodeList(List<KhataEntry> items) => jsonEncode(items.map((e) => e.toMap()).toList());
  static List<KhataEntry> decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => KhataEntry.fromMap(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }
}
