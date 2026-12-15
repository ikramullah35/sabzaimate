import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../notifications/phone_notifier.dart';

/// Which alerts the shopkeeper wants in the app and on the phone, and the
/// limits they use.
class AlertSettings extends ChangeNotifier {
  AlertSettings(this._prefs, {this._phone});
  final PhoneNotifier? _phone;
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

  // ── Phone notifications. Off until the user turns them on. ──

  bool get phoneSupported => _phone?.supported ?? false;
  bool get phoneEnabled => phoneSupported && (_prefs.getBool('alerts_phone') ?? false);
  bool get phoneDaily => _get('phone_daily');
  bool get phonePayments => _get('phone_payments');
  bool get phoneLowStock => _get('phone_low_stock');
  bool get phoneMonthly => _get('phone_monthly');

  /// Days a sale may stay unpaid before a reminder.
  int get reminderDays => _prefs.getInt('alerts_reminder_days') ?? 7;

  /// Returns false when the user did not allow notifications.
  Future<bool> setPhoneEnabled(bool v) async {
    if (v && !(await _phone?.requestPermission() ?? false)) return false;
    await _set('phone', v);
    return true;
  }

  Future<void> setPhoneDaily(bool v) => _set('phone_daily', v);
  Future<void> setPhonePayments(bool v) => _set('phone_payments', v);
  Future<void> setPhoneLowStock(bool v) => _set('phone_low_stock', v);
  Future<void> setPhoneMonthly(bool v) => _set('phone_monthly', v);
  Future<void> setReminderDays(int v) async {
    await _prefs.setInt('alerts_reminder_days', v);
    notifyListeners();
  }

  Future<void> setEnabled(bool v) => _set('enabled', v);
  Future<void> setUdhar(bool v) => _set('udhar', v);
  Future<void> setLowStock(bool v) => _set('low_stock', v);
  Future<void> setNoSales(bool v) => _set('no_sales', v);
  Future<void> setLowStockLimit(double v) async {
    await _prefs.setDouble('alerts_low_stock_limit', v);
    notifyListeners();
  }
}
