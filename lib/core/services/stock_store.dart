import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/stock_item.dart';
import '../sync/record_table.dart';

class StockStore extends ChangeNotifier {
  StockStore(this._prefs) { reload(); }
  final SharedPreferences _prefs;
  static const String storageKey = 'stock_items';
  final List<StockItem> _items = [];

  /// Added to the storage key, so each account keeps its own stock.
  String get scope => _scope;
  String _scope = '';
  void useScope(String scope) {
    if (scope == _scope) return;
    _scope = scope;
    reload();
  }

  List<StockItem> get items => List.unmodifiable(_items..sort((a,b)=>a.name.toLowerCase().compareTo(b.name.toLowerCase())));

  void reload() {
    _items..clear()..addAll(StockItem.decodeList(_prefs.getString('$storageKey$_scope')));
    notifyListeners();
  }

  Future<bool> _persist() => _prefs.setString('$storageKey$_scope', StockItem.encodeList(_items));

  /// The list that is synced with the cloud.
  late final RecordTable<Object> table = RecordTable<StockItem>(name: 'stock', storageKey: storageKey, list: _items, idOf: (e) => e.id, toMap: (e) => e.toMap(), fromMap: StockItem.fromMap, onMerged: () async {
    notifyListeners();
    if (!await _persist()) throw StateError('Could not store stock');
  });

  String _id() => '${DateTime.now().microsecondsSinceEpoch}${Random().nextInt(999)}';

  Future<void> add({required String name, required double quantity, required String unit}) async {
    _items.add(StockItem(id: _id(), name: name.trim(), quantity: quantity, unit: unit, updatedAt: DateTime.now()));
    await _persist(); notifyListeners();
  }
  Future<void> update(StockItem item) async {
    final i = _items.indexWhere((e) => e.id == item.id); if (i == -1) return;
    _items[i] = item.copyWith(updatedAt: DateTime.now()); await _persist(); notifyListeners();
  }
  Future<void> delete(String id) async { _items.removeWhere((e) => e.id == id); await _persist(); notifyListeners(); }
}

