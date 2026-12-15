import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/backup_service.dart';
import '../services/khata_store.dart';
import '../services/stock_store.dart';
import 'cloud_records.dart';
import 'sync_engine.dart';

/// Gives each account its own records and syncs them while signed in.
class SyncController extends ChangeNotifier {
  SyncController({
    required SharedPreferences prefs,
    required FirebaseAuth auth,
    required KhataStore khata,
    required StockStore stock,
    required CloudRecords cloud,
    required BackupService backup,
  })  : _prefs = prefs,
        _khata = khata,
        _stock = stock,
        _cloud = cloud,
        _backup = backup {
    _onUser(auth.currentUser);
    _sub = auth.userChanges().listen(_onUser);
  }

  final SharedPreferences _prefs;
  final KhataStore _khata;
  final StockStore _stock;
  final CloudRecords _cloud;
  final BackupService _backup;
  late final StreamSubscription<User?> _sub;
  SyncEngine? _engine;

  static const String _ownerKey = 'records_owner';

  SyncPhase get phase => _engine?.phase ?? SyncPhase.off;
  CloudError? get error => _engine?.error;
  DateTime? get lastSynced => _engine?.lastSynced;
  int get pendingCount => _engine?.pendingCount ?? 0;
  int get rejectedCount => _engine?.rejectedCount ?? 0;

  Future<void> syncNow() async => _engine?.syncNow();

  void _onUser(User? user) {
    // Only verified users can open the app or reach the cloud.
    final uid = user != null && user.emailVerified ? user.uid : null;
    if (uid == _engine?.uid) return;
    _engine?.dispose();
    _engine = null;
    if (uid != null) {
      final suffix = _suffixFor(uid);
      _khata.useScope(suffix);
      _stock.useScope(suffix);
      _engine = SyncEngine(
        uid: uid,
        prefs: _prefs,
        cloud: _cloud,
        tables: [..._khata.tables, _stock.table],
        changes: Listenable.merge([_khata, _stock]),
        suffix: suffix,
        onFirstSync: _copyBeforeSync,
        prepare: () => _refreshToken(user!),
      )..addListener(notifyListeners);
      unawaited(_engine!.start());
    }
    notifyListeners();
  }

  /// Records saved before accounts were separated keep their original keys and
  /// belong to the first account that signs in. Other accounts get their own.
  String _suffixFor(String uid) {
    final owner = _prefs.getString(_ownerKey);
    if (owner == null) unawaited(_prefs.setString(_ownerKey, uid));
    return owner == null || owner == uid ? '' : '@$uid';
  }

  Future<void> _copyBeforeSync() async {
    try {
      await _backup.saveBeforeSync();
    } catch (_) {
      // No room for a copy. Sync only merges, so it can still go ahead.
    }
  }

  /// Right after verifying, the saved login token still says "not verified".
  static Future<void> _refreshToken(User user) async {
    final token = await user.getIdTokenResult();
    if (token.claims?['email_verified'] != true) await user.getIdToken(true);
  }

  @override
  void dispose() {
    _sub.cancel();
    _engine?.dispose();
    super.dispose();
  }
}
