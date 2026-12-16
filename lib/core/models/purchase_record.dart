import 'dart:convert';

class PurchaseRecord {
  const PurchaseRecord({required this.id, required this.supplierId, required this.itemName, required this.quantity, required this.unit, required this.unitPrice, required this.totalAmount, required this.amountPaid, required this.date, required this.note});
  final String id;
  final String supplierId;
  final String itemName;
  final double quantity;
  final String unit;
  final double unitPrice;
  final double totalAmount;
  final double amountPaid;
  final DateTime date;
  final String note;

  double get remaining => (totalAmount - amountPaid).clamp(0, double.infinity);
  String get paymentStatus => amountPaid >= totalAmount ? 'Paid' : (amountPaid <= 0 ? 'Unpaid' : 'Partial');

  PurchaseRecord copyWith({String? supplierId, String? itemName, double? quantity, String? unit, double? unitPrice, double? totalAmount, double? amountPaid, DateTime? date, String? note}) => PurchaseRecord(
        id: id,
        supplierId: supplierId ?? this.supplierId,
        itemName: itemName ?? this.itemName,
        quantity: quantity ?? this.quantity,
        unit: unit ?? this.unit,
        unitPrice: unitPrice ?? this.unitPrice,
        totalAmount: totalAmount ?? this.totalAmount,
        amountPaid: amountPaid ?? this.amountPaid,
        date: date ?? this.date,
        note: note ?? this.note,
      );

  Map<String, dynamic> toMap() => {'id': id, 'supplierId': supplierId, 'itemName': itemName, 'quantity': quantity, 'unit': unit, 'unitPrice': unitPrice, 'totalAmount': totalAmount, 'amountPaid': amountPaid, 'date': date.toIso8601String(), 'note': note};
  factory PurchaseRecord.fromMap(Map<String, dynamic> m) => PurchaseRecord(id: m['id'] as String? ?? '', supplierId: m['supplierId'] as String? ?? '', itemName: m['itemName'] as String? ?? '', quantity: (m['quantity'] as num?)?.toDouble() ?? 0, unit: m['unit'] as String? ?? 'kg', unitPrice: (m['unitPrice'] as num?)?.toDouble() ?? 0, totalAmount: (m['totalAmount'] as num?)?.toDouble() ?? 0, amountPaid: (m['amountPaid'] as num?)?.toDouble() ?? 0, date: DateTime.tryParse(m['date'] as String? ?? '') ?? DateTime.now(), note: m['note'] as String? ?? '');
  static String encodeList(List<PurchaseRecord> items) => jsonEncode(items.map((e) => e.toMap()).toList());
  static List<PurchaseRecord> decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => PurchaseRecord.fromMap(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }
}
