import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/customer.dart';
import '../models/expense_record.dart';
import '../models/khata_entry.dart';
import '../models/purchase_record.dart';
import '../models/stock_item.dart';
import '../models/supplier.dart';
import 'khata_store.dart';
import 'profile_store.dart';
import 'stock_store.dart';

/// Backs up, restores and clears the business records on this device.
class BackupService {
  BackupService(this._prefs, this._khata, this._stock, this._profile);
  final SharedPreferences _prefs;
  final KhataStore _khata;
  final StockStore _stock;
  final ProfileController _profile;

  static const _app = 'sabzimate';
  static const _version = 1;
  static const _savedKey = 'backup_saved';
  static const _undoKey = 'backup_undo';
  static const _preSyncKey = 'backup_before_sync';

  /// Records and backups are kept separately for each account.
  String _scoped(String key) => '$key${_khata.scope}';

  /// Every stored list, with the parser used to reject damaged backups.
  static final Map<String, Object Function(Map<String, dynamic>)> _lists = {
    KhataStore.customersKey: Customer.fromMap,
    KhataStore.entriesKey: KhataEntry.fromMap,
    KhataStore.suppliersKey: Supplier.fromMap,
    KhataStore.purchasesKey: PurchaseRecord.fromMap,
    KhataStore.expensesKey: ExpenseRecord.fromMap,
    KhataStore.pricesKey: (m) => m['itemName'] as String,
    StockStore.storageKey: StockItem.fromMap,
  };

  DateTime? get savedAt => _dateOf(_savedKey);
  DateTime? get undoAt => _dateOf(_undoKey);
  DateTime? get beforeSyncAt => _dateOf(_preSyncKey);

  DateTime? _dateOf(String slot) {
    final raw = _prefs.getString(_scoped(slot));
    if (raw == null) return null;
    try {
      return DateTime.tryParse((jsonDecode(raw) as Map)['createdAt'] as String);
    } catch (_) {
      return null;
    }
  }

  /// All records as JSON. Photos are left out of shareable text because they
  /// make it too large for the clipboard.
  String export({required bool includePhotos}) {
    final data = <String, dynamic>{};
    for (final key in _lists.keys) {
      final raw = _prefs.getString(_scoped(key));
      data[key] = raw == null || raw.isEmpty ? <dynamic>[] : jsonDecode(raw);
    }
    final profile = _profile.profile.toMap()..remove('email');
    if (!includePhotos) {
      profile..remove('photoData')..remove('shopLogo');
      for (final c in data[KhataStore.customersKey] as List) {
        (c as Map).remove('photoData');
      }
    }
    return jsonEncode({'app': _app, 'version': _version, 'createdAt': DateTime.now().toIso8601String(), 'profile': profile, 'data': data});
  }

  Future<void> saveOnDevice() => _write(_savedKey);
  Future<void> restoreSaved() => _restoreSlot(_savedKey);
  Future<void> undo() => _restoreSlot(_undoKey);

  /// A copy of the records as they were before cloud sync first ran.
  Future<void> saveBeforeSync() async {
    if (beforeSyncAt == null) await _write(_preSyncKey);
  }

  Future<void> restoreBeforeSync() => _restoreSlot(_preSyncKey);

  Future<void> _write(String slot) async {
    if (!await _prefs.setString(_scoped(slot), export(includePhotos: true))) {
      throw StateError('Could not write backup');
    }
  }

  Future<void> _restoreSlot(String slot) async {
    final raw = _prefs.getString(_scoped(slot));
    if (raw == null) throw const FormatException('No backup');
    await restore(raw);
  }

  /// Replaces all records. Throws [FormatException], changing nothing, when
  /// [raw] is not a complete SabziMate backup.
  Future<void> restore(String raw) async {
    final Map<String, dynamic> data;
    final UserProfile? profile;
    try {
      final root = jsonDecode(raw.trim()) as Map<String, dynamic>;
      if (root['app'] != _app || (root['version'] as int) > _version) throw const FormatException('Not a SabziMate backup');
      data = root['data'] as Map<String, dynamic>;
      _lists.forEach((key, parse) {
        for (final item in data[key] as List) {
          parse(item as Map<String, dynamic>);
        }
      });
      final p = root['profile'] as Map<String, dynamic>?;
      profile = p == null ? null : UserProfile.fromMap(p);
    } catch (_) {
      throw const FormatException('Invalid backup');
    }

    // Saved first: if storage is full this throws before anything is replaced.
    await _write(_undoKey);
    for (final key in _lists.keys) {
      await _prefs.setString(_scoped(key), jsonEncode(data[key]));
    }
    _reload();
    if (profile != null && _profile.isSignedIn) {
      final current = _profile.profile;
      await _profile.save(profile.copyWith(
        email: current.email,
        photoData: profile.photoData ?? current.photoData,
        shopLogo: profile.shopLogo ?? current.shopLogo,
      ));
    }
  }

  /// Removes all business records. Profile and settings are kept.
  Future<void> clearRecords() async {
    await _write(_undoKey);
    for (final key in _lists.keys) {
      await _prefs.remove(_scoped(key));
    }
    _reload();
  }

  void _reload() {
    _khata.reload();
    _stock.reload();
  }
}
