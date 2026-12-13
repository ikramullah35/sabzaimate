import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/customer.dart';
import '../models/khata_entry.dart';
import '../models/supplier.dart';
import '../models/purchase_record.dart';
import '../models/expense_record.dart';

class KhataStore extends ChangeNotifier {
  KhataStore(this._prefs) {
    _load();
  }

  final SharedPreferences _prefs;
  static const String _customersKey = 'khata_customers';
  static const String _entriesKey = 'khata_entries';
  static const String _suppliersKey = 'khata_suppliers';
  static const String _purchasesKey = 'khata_purchases';
  static const String _expensesKey = 'khata_expenses';
  static const String _pricesKey = 'khata_prices';

  final List<Customer> _customers = [];
  final List<KhataEntry> _entries = [];
  final List<Supplier> _suppliers = [];
  final List<PurchaseRecord> _purchases = [];
  final List<ExpenseRecord> _expenses = [];
  final List<Map<String, dynamic>> _prices = [];
  bool _loaded = false;

  bool get isLoaded => _loaded;
  List<Customer> get customers => List.unmodifiable(_customers..sort((a,b)=>a.name.toLowerCase().compareTo(b.name.toLowerCase())));
  List<KhataEntry> get entries => List.unmodifiable(_entries..sort((a, b) => b.date.compareTo(a.date)));
  List<Supplier> get suppliers => List.unmodifiable(_suppliers..sort((a,b)=>a.name.toLowerCase().compareTo(b.name.toLowerCase())));
  List<PurchaseRecord> get purchases => List.unmodifiable(_purchases..sort((a,b)=>b.date.compareTo(a.date)));
  List<ExpenseRecord> get expenses => List.unmodifiable(_expenses..sort((a,b)=>b.date.compareTo(a.date)));
  List<Map<String, dynamic>> get prices => List.unmodifiable(_prices);

  void _load() {
    _customers
      ..clear()
      ..addAll(Customer.decodeList(_prefs.getString(_customersKey)));
    _entries
      ..clear()
      ..addAll(KhataEntry.decodeList(_prefs.getString(_entriesKey)));
    _suppliers..clear()..addAll(Supplier.decodeList(_prefs.getString(_suppliersKey)));
    _purchases..clear()..addAll(PurchaseRecord.decodeList(_prefs.getString(_purchasesKey)));
    _expenses..clear()..addAll(ExpenseRecord.decodeList(_prefs.getString(_expensesKey)));
    _prices.clear();
    final String? p = _prefs.getString(_pricesKey);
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

  Future<void> _persist() async {
    await _prefs.setString(_customersKey, Customer.encodeList(_customers));
    await _prefs.setString(_entriesKey, KhataEntry.encodeList(_entries));
    await _prefs.setString(_suppliersKey, Supplier.encodeList(_suppliers));
    await _prefs.setString(_purchasesKey, PurchaseRecord.encodeList(_purchases));
    await _prefs.setString(_expensesKey, ExpenseRecord.encodeList(_expenses));
    await _prefs.setString(_pricesKey, jsonEncode(_prices));
  }

  String _id() => '${DateTime.now().microsecondsSinceEpoch}${Random().nextInt(999)}';

  Customer? customerById(String id) {
    try {
      return _customers.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  double balanceForCustomer(String customerId) {
    double bal = 0;
    for (final e in _entries.where((e) => e.customerId == customerId)) {
      bal += e.creditImpact;
    }
    return bal;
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
    final double paid = status == PaymentStatus.paid ? total : (status == PaymentStatus.udhar ? 0.0 : paidAmount.clamp(0.0, total).toDouble());
    final PaymentStatus actualStatus = paid >= total ? PaymentStatus.paid : (paid <= 0 ? PaymentStatus.udhar : PaymentStatus.partial);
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
  Supplier? supplierById(String id) { try { return _suppliers.firstWhere((s) => s.id == id); } catch (_) { return null; } }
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
  Future<void> deletePurchase(String id) async { _purchases.removeWhere((p)=>p.id==id); await _persist(); notifyListeners(); }

  // Expenses
  double get totalExpenses => _expenses.fold(0.0,(s,e)=>s+e.amount);
  double get todayExpenses { final now = DateTime.now(); return _expenses.where((e)=>e.date.year==now.year && e.date.month==now.month && e.date.day==now.day).fold(0.0,(s,e)=>s+e.amount); }
  Future<void> addExpense({required String title, required String category, required double amount, required String paymentMethod, String note = '', DateTime? date}) async {
    _expenses.add(ExpenseRecord(id: _id(), title: title.trim(), category: category, amount: amount, date: date ?? DateTime.now(), paymentMethod: paymentMethod, note: note.trim()));
    await _persist(); notifyListeners();
  }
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










