import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Which in-app alerts the shopkeeper wants to see, and the low-stock limit.
class AlertSettings extends ChangeNotifier {
  AlertSettings(this._prefs);
  final SharedPreferences _prefs;

  bool _get(String key) => _prefs.getBool('alerts_$key') ?? true;
  Future<void> _set(String key, bool value) async {
    await _prefs.setBool('alerts_$key', value);
    notifyListeners();
  }

  bool get enabled => _get('enabled');
  bool get udhar => enabled && _get('udhar');
  bool get lowStock => enabled && _get('low_stock');
  bool get noSales => enabled && _get('no_sales');
  double get lowStockLimit => _prefs.getDouble('alerts_low_stock_limit') ?? 5;

  Future<void> setEnabled(bool v) => _set('enabled', v);
  Future<void> setUdhar(bool v) => _set('udhar', v);
  Future<void> setLowStock(bool v) => _set('low_stock', v);
  Future<void> setNoSales(bool v) => _set('no_sales', v);
  Future<void> setLowStockLimit(double v) async {
    await _prefs.setDouble('alerts_low_stock_limit', v);
    notifyListeners();
  }
}
