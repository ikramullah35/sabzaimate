import 'dart:math';

import 'khata_store.dart';

/// Totals for a period, from [from] up to but not including [to].
class BusinessReport {
  BusinessReport._({
    required this.from,
    required this.to,
    required this.sales,
    required this.saleCount,
    required this.received,
    required this.udharGiven,
    required this.purchases,
    required this.expenses,
    required this.waste,
    required this.expensesByCategory,
    required this.topItems,
    required this.topCustomers,
  });

  factory BusinessReport.month(KhataStore store, DateTime month) => BusinessReport.between(store, DateTime(month.year, month.month), DateTime(month.year, month.month + 1));

  factory BusinessReport.between(KhataStore store, DateTime from, DateTime to) {
    bool inRange(DateTime d) => !d.isBefore(from) && d.isBefore(to);
    double sales = 0, received = 0, udhar = 0, waste = 0;
    int count = 0;
    final items = <String, (String, double)>{};
    final customers = <String, double>{};
    final categories = <String, double>{};
    for (final e in store.entries.where((e) => inRange(e.date))) {
      received += e.paidAmount;
      if (e.isWaste) waste += e.totalAmount;
      if (!e.isSale) continue;
      sales += e.totalAmount;
      udhar += e.udharAmount;
      count++;
      final key = e.itemName.trim().toLowerCase();
      items[key] = (items[key]?.$1 ?? e.itemName.trim(), (items[key]?.$2 ?? 0) + e.totalAmount);
      customers[e.customerId] = (customers[e.customerId] ?? 0) + e.totalAmount;
    }
    for (final e in store.expenses.where((e) => inRange(e.date))) {
      categories[e.category] = (categories[e.category] ?? 0) + e.amount;
    }
    List<(String, double)> top(Iterable<(String, double)> all) => (all.where((e) => e.$1.isNotEmpty).toList()..sort((a, b) => b.$2.compareTo(a.$2))).take(5).toList();
    return BusinessReport._(
      from: from,
      to: to,
      sales: sales,
      saleCount: count,
      received: received,
      udharGiven: udhar,
      purchases: store.purchases.where((p) => inRange(p.date)).fold(0.0, (s, p) => s + p.totalAmount),
      expenses: categories.values.fold(0.0, (s, v) => s + v),
      waste: waste,
      expensesByCategory: categories.entries.map((e) => (e.key, e.value)).toList()..sort((a, b) => b.$2.compareTo(a.$2)),
      topItems: top(items.values),
      topCustomers: top(customers.entries.map((e) => (store.customerById(e.key)?.name ?? '', e.value))),
    );
  }

  final DateTime from;
  final DateTime to;
  final double sales;
  final int saleCount;
  final double received;
  final double udharGiven;
  final double purchases;
  final double expenses;
  final double waste;
  final List<(String, double)> expensesByCategory;
  final List<(String, double)> topItems;
  final List<(String, double)> topCustomers;

  /// Same formula as the overall figure on the Reports tab.
  double get profit => sales - purchases - expenses - waste;
  bool get isEmpty => saleCount == 0 && received == 0 && purchases == 0 && expenses == 0 && waste == 0;

  /// Percentage change from [previous]; null when there is nothing to compare.
  static int? change(double current, double previous) => previous <= 0 ? null : ((current - previous) / previous * 100).round();
}

/// Date of the oldest sale a customer has not fully paid for. Payments settle
/// the oldest sales first. Null when nothing is owed.
DateTime? oldestUnpaid(KhataStore store, String customerId) {
  final entries = store.entriesForCustomer(customerId).reversed.toList();
  double paid = entries.fold(0.0, (s, e) => s + max(0.0, -e.creditImpact));
  for (final e in entries.where((e) => e.creditImpact > 0)) {
    paid -= e.creditImpact;
    if (paid < -0.005) return e.date;
  }
  return null;
}
