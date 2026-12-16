import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/customer.dart';
import '../models/khata_entry.dart';
import '../models/supplier.dart';
import '../models/purchase_record.dart';
import '../models/expense_record.dart';
import '../sync/record_table.dart';

class KhataStore extends ChangeNotifier {
  KhataStore(this._prefs) {
    reload();
  }

  final SharedPreferences _prefs;
  static const String customersKey = 'khata_customers';
  static const String entriesKey = 'khata_entries';
  static const String suppliersKey = 'khata_suppliers';
  static const String purchasesKey = 'khata_purchases';
  static const String expensesKey = 'khata_expenses';
  static const String pricesKey = 'khata_prices';

  final List<Customer> _customers = [];
  final List<KhataEntry> _entries = [];
  final List<Supplier> _suppliers = [];
  final List<PurchaseRecord> _purchases = [];
  final List<ExpenseRecord> _expenses = [];
  final List<Map<String, dynamic>> _prices = [];
  bool _loaded = false;

  /// Added to every storage key, so each account keeps its own records.
  String get scope => _scope;
  String _scope = '';
  void useScope(String scope) {
    if (scope == _scope) return;
    _scope = scope;
    reload();
  }

  bool get isLoaded => _loaded;
  List<Customer> get customers => List.unmodifiable(_customers..sort((a,b)=>a.name.toLowerCase().compareTo(b.name.toLowerCase())));
  List<KhataEntry> get entries => List.unmodifiable(_entries..sort((a, b) => b.date.compareTo(a.date)));
  List<Supplier> get suppliers => List.unmodifiable(_suppliers..sort((a,b)=>a.name.toLowerCase().compareTo(b.name.toLowerCase())));
  List<PurchaseRecord> get purchases => List.unmodifiable(_purchases..sort((a,b)=>b.date.compareTo(a.date)));
  List<ExpenseRecord> get expenses => List.unmodifiable(_expenses..sort((a,b)=>b.date.compareTo(a.date)));
  List<Map<String, dynamic>> get prices => List.unmodifiable(_prices);

  void reload() {
    _customers
      ..clear()
      ..addAll(Customer.decodeList(_prefs.getString('$customersKey$_scope')));
    _entries
      ..clear()
      ..addAll(KhataEntry.decodeList(_prefs.getString('$entriesKey$_scope')));
    _suppliers..clear()..addAll(Supplier.decodeList(_prefs.getString('$suppliersKey$_scope')));
    _purchases..clear()..addAll(PurchaseRecord.decodeList(_prefs.getString('$purchasesKey$_scope')));
    _expenses..clear()..addAll(ExpenseRecord.decodeList(_prefs.getString('$expensesKey$_scope')));
    _prices.clear();
    final String? p = _prefs.getString('$pricesKey$_scope');
    if (p != null && p.isNotEmpty) {
      try {
        final decoded = jsonDecode(p);
        if (decoded is List) {
          for (final e in decoded) { if (e is Map) _prices.add(Map<String, dynamic>.from(e)); }
        }
      } catch (_) {}
    }
    _loaded = true;
    notifyListeners();
  }

  /// Returns false when the device could not store something.
  Future<bool> _persist() async {
    _forgetLookups();
    final scope = _scope;
    final data = {
      customersKey: Customer.encodeList(_customers),
      entriesKey: KhataEntry.encodeList(_entries),
      suppliersKey: Supplier.encodeList(_suppliers),
      purchasesKey: PurchaseRecord.encodeList(_purchases),
      expensesKey: ExpenseRecord.encodeList(_expenses),
      pricesKey: jsonEncode(_prices),
    };
    bool ok = true;
    for (final e in data.entries) {
      ok = await _prefs.setString('${e.key}$scope', e.value) && ok;
    }
    return ok;
  }

  /// The lists that are synced with the cloud.
  late final List<RecordTable<Object>> tables = [
    RecordTable<Customer>(name: 'customers', storageKey: customersKey, list: _customers, idOf: (e) => e.id, toMap: (e) => e.toMap(), fromMap: Customer.fromMap, onMerged: _merged),
    RecordTable<KhataEntry>(name: 'entries', storageKey: entriesKey, list: _entries, idOf: (e) => e.id, toMap: (e) => e.toMap(), fromMap: KhataEntry.fromMap, onMerged: _merged),
    RecordTable<Supplier>(name: 'suppliers', storageKey: suppliersKey, list: _suppliers, idOf: (e) => e.id, toMap: (e) => e.toMap(), fromMap: Supplier.fromMap, onMerged: _merged),
    RecordTable<PurchaseRecord>(name: 'purchases', storageKey: purchasesKey, list: _purchases, idOf: (e) => e.id, toMap: (e) => e.toMap(), fromMap: PurchaseRecord.fromMap, onMerged: _merged),
    RecordTable<ExpenseRecord>(name: 'expenses', storageKey: expensesKey, list: _expenses, idOf: (e) => e.id, toMap: (e) => e.toMap(), fromMap: ExpenseRecord.fromMap, onMerged: _merged),
    // Prices have no id; like upsertPrice, one item name means one price.
    RecordTable<Map<String, dynamic>>(name: 'prices', storageKey: pricesKey, list: _prices, idOf: (e) => (e['itemName'] as String? ?? '').trim().toLowerCase(), toMap: (e) => e, fromMap: Map<String, dynamic>.of, onMerged: _merged),
  ];

  Future<void> _merged() async {
    notifyListeners();
    if (!await _persist()) throw StateError('Could not store records');
  }

  // ── Lookups, rebuilt only after a change ──
  // Every list row and report asks for these, so scanning all entries each
  // time made long khatas slow.
  Map<String, double>? _balances;
  Map<String, Customer>? _customersById;

  void _forgetLookups() {
    _balances = null;
    _customersById = null;
  }

  @override
  void notifyListeners() {
    _forgetLookups();
    super.notifyListeners();
  }

  String _id() => '${DateTime.now().microsecondsSinceEpoch}${Random().nextInt(999)}';

  Customer? customerById(String id) => (_customersById ??= {for (final c in _customers) c.id: c})[id];

  /// What the customer owes; negative when they paid too much.
  double balanceForCustomer(String customerId) => (_balances ??= _sumBalances())[customerId] ?? 0;

  Map<String, double> _sumBalances() {
    final out = <String, double>{};
    for (final e in _entries) {
      out[e.customerId] = (out[e.customerId] ?? 0) + e.creditImpact;
    }
    // Decimals such as 0.1 add up inexactly; a settled khata must read as zero.
    out.updateAll((_, v) => v.abs() < 0.005 ? 0 : v);
    return out;
  }

  /// The amount paid and the matching status for a sale of [total].
  static (double, PaymentStatus) settle(double total, double paid, PaymentStatus status) {
    final amount = switch (status) {
      PaymentStatus.paid => total,
      PaymentStatus.udhar => 0.0,
      PaymentStatus.partial => paid.clamp(0.0, total).toDouble(),
    };
    return (amount, amount >= total ? PaymentStatus.paid : (amount <= 0 ? PaymentStatus.udhar : PaymentStatus.partial));
  }

  List<KhataEntry> entriesForCustomer(String customerId) {
    final list = _entries.where((e) => e.customerId == customerId).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  double get totalSales => _entries.where((e) => e.isSale).fold(0.0, (s, e) => s + e.totalAmount);
  double get totalReceived => _entries.fold(0.0, (s, e) => s + e.paidAmount);
  double get totalUdhar => _customers.fold(0.0, (s, c) => s + max(0, balanceForCustomer(c.id)));
  int get totalCustomers => _customers.length;
  int get customersWithUdhar => _customers.where((c) => balanceForCustomer(c.id) > 0).length;

  List<KhataEntry> get todayEntries {
    final now = DateTime.now();
    return _entries.where((e) => e.date.year == now.year && e.date.month == now.month && e.date.day == now.day).toList()
      ..sort((a,b)=>b.date.compareTo(a.date));
  }

  /// Sales of the last seven days, oldest first, labelled day/month.
  List<(String, double)> get last7DaysSales {
    final now = DateTime.now();
    final totals = <DateTime, double>{for (int i = 6; i >= 0; i--) DateTime(now.year, now.month, now.day - i): 0};
    for (final e in _entries.where((e) => e.isSale)) {
      final day = DateTime(e.date.year, e.date.month, e.date.day);
      if (totals.containsKey(day)) totals[day] = totals[day]! + e.totalAmount;
    }
    return [for (final t in totals.entries) ('${t.key.day}/${t.key.month}', t.value)];
  }

  double get todaySales => todayEntries.where((e) => e.isSale).fold(0.0, (s,e)=>s+e.totalAmount);
  double get todayReceived => todayEntries.fold(0.0, (s,e)=>s+e.paidAmount);
  double get todayUdhar => todayEntries.where((e)=>e.isSale).fold(0.0,(s,e)=>s+e.udharAmount);
  double get todayWaste => todayEntries.where((e) => e.isWaste).fold(0.0, (s,e)=>s+e.totalAmount);
  int get todaySaleCount => todayEntries.where((e) => e.isSale).length;
  int get todayWasteCount => todayEntries.where((e) => e.isWaste).length;

  Future<void> addCustomer({required String name, required String phone, String address = '', String? photoData}) async {
    _customers.add(Customer(id: _id(), name: name.trim(), phone: phone.trim(), address: address.trim(), photoData: photoData, createdAt: DateTime.now()));
    await _persist();
    notifyListeners();
  }

  Future<void> updateCustomer(Customer updated) async {
    final i = _customers.indexWhere((c) => c.id == updated.id);
    if (i == -1) return;
    _customers[i] = updated;
    await _persist();
    notifyListeners();
  }

  Future<void> deleteCustomer(String id) async {
    _customers.removeWhere((c) => c.id == id);
    _entries.removeWhere((e) => e.customerId == id);
    await _persist();
    notifyListeners();
  }

  Future<void> addEntry(KhataEntry entry) async {
    _entries.add(entry.copyWith());
    await _persist();
    notifyListeners();
  }

  Future<void> addSale({required String customerId, required String itemName, required double quantity, required String unit, required double rate, required double paidAmount, required PaymentStatus status, String note = '', DateTime? date}) async {
    final double total = quantity * rate;
    final (paid, actualStatus) = settle(total, paidAmount, status);
    await addEntry(KhataEntry(id: _id(), customerId: customerId, type: 'sale', itemName: itemName.trim(), quantity: quantity, unit: unit, rate: rate, totalAmount: total, paidAmount: paid, status: actualStatus, note: note.trim(), date: date ?? DateTime.now()));
  }

  Future<void> addUdhar({required String customerId, required String itemName, required double amount, String note = '', DateTime? date}) async {
    await addEntry(KhataEntry(id: _id(), customerId: customerId, type: 'sale', itemName: itemName.trim().isEmpty ? 'Udhar' : itemName.trim(), quantity: 1, unit: '-', rate: amount, totalAmount: amount, paidAmount: 0, status: PaymentStatus.udhar, note: note.trim(), date: date ?? DateTime.now()));
  }

  Future<void> addWaste({required String itemName, required double quantity, required String unit, required double amount, String note = '', DateTime? date}) async {
    await addEntry(KhataEntry(id: _id(), customerId: '_waste', type: 'waste', itemName: itemName.trim(), quantity: quantity, unit: unit, rate: quantity > 0 ? amount / quantity : amount, totalAmount: amount, paidAmount: 0, status: PaymentStatus.paid, note: note.trim(), date: date ?? DateTime.now()));
  }

  Future<void> addPayment({required String customerId, required double amount, String note = '', DateTime? date}) async {
    await addEntry(KhataEntry(id: _id(), customerId: customerId, type: 'payment_received', itemName: 'Payment received', quantity: 1, unit: '-', rate: amount, totalAmount: amount, paidAmount: amount, status: PaymentStatus.paid, note: note.trim(), date: date ?? DateTime.now()));
  }

  Future<void> updateEntry(KhataEntry updated) async {
    final i = _entries.indexWhere((e) => e.id == updated.id);
    if (i == -1) return;
    _entries[i] = updated;
    await _persist();
    notifyListeners();
  }

  Future<void> deleteEntry(String id) async {
    _entries.removeWhere((e) => e.id == id);
    await _persist();
    notifyListeners();
  }

  // Suppliers
  Supplier? supplierById(String id) => _suppliers.where((s) => s.id == id).firstOrNull;
  double payableForSupplier(String supplierId) => _purchases.where((p) => p.supplierId == supplierId).fold(0.0, (s,p) => s + p.remaining);
  double get totalSupplierPayable => _suppliers.fold(0.0, (s, sup) => s + payableForSupplier(sup.id));
  Future<void> addSupplier({required String name, required String phone, String address = ''}) async { _suppliers.add(Supplier(id: _id(), name: name.trim(), phone: phone.trim(), address: address.trim(), createdAt: DateTime.now())); await _persist(); notifyListeners(); }
  Future<void> updateSupplier(Supplier updated) async { final i = _suppliers.indexWhere((s)=>s.id==updated.id); if(i==-1) return; _suppliers[i]=updated; await _persist(); notifyListeners(); }
  Future<void> deleteSupplier(String id) async { _suppliers.removeWhere((s)=>s.id==id); _purchases.removeWhere((p)=>p.supplierId==id); await _persist(); notifyListeners(); }

  // Purchases
  List<PurchaseRecord> get todayPurchasesList { final now = DateTime.now(); return _purchases.where((p)=>p.date.year==now.year && p.date.month==now.month && p.date.day==now.day).toList()..sort((a,b)=>b.date.compareTo(a.date)); }
  double get todayPurchaseTotal => todayPurchasesList.fold(0.0,(s,p)=>s+p.totalAmount);
  Future<void> addPurchase({required String supplierId, required String itemName, required double quantity, required String unit, required double unitPrice, required double amountPaid, String note = '', DateTime? date}) async {
    final total = quantity * unitPrice;
    _purchases.add(PurchaseRecord(id: _id(), supplierId: supplierId, itemName: itemName.trim(), quantity: quantity, unit: unit, unitPrice: unitPrice, totalAmount: total, amountPaid: amountPaid.clamp(0.0, total).toDouble(), date: date ?? DateTime.now(), note: note.trim()));
    await _persist(); notifyListeners();
  }
  Future<void> updatePurchase(PurchaseRecord updated) async { final i = _purchases.indexWhere((p) => p.id == updated.id); if (i == -1) return; _purchases[i] = updated; await _persist(); notifyListeners(); }

  /// Records money paid to a supplier against their oldest unpaid purchases.
  Future<void> paySupplier(String supplierId, double amount) async {
    double left = amount;
    for (final p in purchases.reversed.where((p) => p.supplierId == supplierId && p.remaining > 0).toList()) {
      if (left <= 0) break;
      final part = min(left, p.remaining);
      _purchases[_purchases.indexWhere((e) => e.id == p.id)] = p.copyWith(amountPaid: p.amountPaid + part);
      left -= part;
    }
    await _persist();
    notifyListeners();
  }

  Future<void> deletePurchase(String id) async { _purchases.removeWhere((p)=>p.id==id); await _persist(); notifyListeners(); }

  // Expenses
  double get totalExpenses => _expenses.fold(0.0,(s,e)=>s+e.amount);
  double get todayExpenses { final now = DateTime.now(); return _expenses.where((e)=>e.date.year==now.year && e.date.month==now.month && e.date.day==now.day).fold(0.0,(s,e)=>s+e.amount); }
  Future<void> addExpense({required String title, required String category, required double amount, required String paymentMethod, String note = '', DateTime? date}) async {
    _expenses.add(ExpenseRecord(id: _id(), title: title.trim(), category: category, amount: amount, date: date ?? DateTime.now(), paymentMethod: paymentMethod, note: note.trim()));
    await _persist(); notifyListeners();
  }
  Future<void> updateExpense(ExpenseRecord updated) async { final i = _expenses.indexWhere((e) => e.id == updated.id); if (i == -1) return; _expenses[i] = updated; await _persist(); notifyListeners(); }
  Future<void> deleteExpense(String id) async { _expenses.removeWhere((e)=>e.id==id); await _persist(); notifyListeners(); }

  // Daily prices (saved separately; never rewrites historical transactions)
  Future<void> upsertPrice({required String itemName, required String unit, required double purchasePrice, required double sellingPrice}) async {
    final i = _prices.indexWhere((p) => (p['itemName'] as String? ?? '').toLowerCase() == itemName.trim().toLowerCase());
    final now = DateTime.now().toIso8601String();
    final map = {'itemName': itemName.trim(), 'unit': unit, 'purchasePrice': purchasePrice, 'sellingPrice': sellingPrice, 'updatedAt': now};
    if (i == -1) { _prices.add(map); } else { final prev = _prices[i]; map['previousSellingPrice'] = prev['sellingPrice']; map['previousPurchasePrice'] = prev['purchasePrice']; _prices[i] = map; }
    await _persist(); notifyListeners();
  }
  Future<void> deletePrice(String itemName) async { _prices.removeWhere((p) => (p['itemName'] as String? ?? '') == itemName); await _persist(); notifyListeners(); }
}
