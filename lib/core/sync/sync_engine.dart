import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cloud_records.dart';
import 'record_table.dart';

enum SyncPhase { off, connecting, syncing, synced, offline, error }

/// A local change the cloud does not have yet. [hash] is null for a deletion.
class _Pending {
  const _Pending(this.at, this.hash);
  final int at;
  final String? hash;
}

class _TableState {
  int cursor = 0;

  /// Newest change time seen. New local edits are always dated after it, so
  /// a slow device clock cannot make a later edit lose.
  int latest = 0;

  /// Fingerprint of each record when this device and the cloud last agreed.
  final Map<String, String> base = {};
  final Map<String, _Pending> pending = {};

  // Not saved:
  final Set<String> attempted = {};

  /// This table never synced on this device, so its edit times are unknown.
  bool isNew = true;
  bool online = false;
}

/// Keeps the records on this device and in the cloud the same for one user.
///
/// Every record is compared with the version both sides last agreed on:
/// changed here only → uploaded; changed there only → downloaded; changed on
/// both → the later change wins. A record is only ever removed from the device
/// because of an explicit deletion marker, never because it is missing.
class SyncEngine extends ChangeNotifier {
  SyncEngine({
    required this.uid,
    required this._prefs,
    required this._cloud,
    required this.tables,
    required this.changes,
    this.suffix = '',
    this.onFirstSync,
    this.prepare,
    DateTime Function()? clock,
    this.debounce = const Duration(milliseconds: 600),
    this.writeTimeout = const Duration(seconds: 45),
    this.retryAfter = const Duration(seconds: 30),
  })  : _clock = clock ?? DateTime.now;

  final String uid;
  final List<RecordTable<Object>> tables;

  /// Fires whenever any local record changes.
  final Listenable changes;
  final String suffix;

  /// Runs before anything is changed, the first time a device syncs.
  final Future<void> Function()? onFirstSync;

  /// Runs before connecting, e.g. to refresh the login token.
  final Future<void> Function()? prepare;
  final Duration debounce;
  final Duration writeTimeout;
  final Duration retryAfter;

  final SharedPreferences _prefs;
  final CloudRecords _cloud;
  final DateTime Function() _clock;

  static const int _maxBatch = 200;
  static const int _maxBatchChars = 3000000;
  static const Duration _maxRetry = Duration(minutes: 15);

  final Map<String, _TableState> _state = {};
  final List<StreamSubscription<CloudSnapshot>> _subs = [];
  final Set<String> _rejected = {};
  Timer? _scanTimer;
  Timer? _retryTimer;
  int _failures = 0;
  bool _started = false;
  bool _stopped = false;
  bool _pushing = false;
  bool _pushAgain = false;
  Future<void> _saving = Future.value();
  Future<void> _merging = Future.value();
  bool _storageFailed = false;

  SyncPhase _phase = SyncPhase.off;
  SyncPhase get phase => _phase;
  CloudError? _error;
  CloudError? get error => _error;
  DateTime? _lastSynced;
  DateTime? get lastSynced => _lastSynced;

  /// Changes waiting to be uploaded.
  int get pendingCount => _state.values.fold(0, (s, t) => s + t.pending.length);

  /// Records the cloud refused. They stay safe on the device.
  int get rejectedCount => _rejected.length;

  String get _stateKey => 'sync_state_$uid';

  // ── Lifecycle ──

  Future<void> start() async {
    if (_started || _stopped) return;
    _started = true;
    final first = !_load();
    if (first && tables.any((t) => !t.isEmpty)) await onFirstSync?.call();
    if (_stopped) return;
    await _restoreMissing();
    if (_stopped) return;
    _scan(starting: true);
    await _save();
    if (_stopped) return;
    changes.addListener(_onLocalChange);
    await _connect();
  }

  /// Retries immediately.
  Future<void> syncNow() async {
    if (!_started || _stopped || _storageFailed) return;
    _failures = 0;
    _rejected.clear();
    _scan();
    if (_phase == SyncPhase.error || _phase == SyncPhase.offline) {
      await _connect();
    } else {
      await _push();
    }
  }

  void stop() {
    if (_stopped) return;
    _stopped = true;
    _scanTimer?.cancel();
    _retryTimer?.cancel();
    changes.removeListener(_onLocalChange);
    _disconnect();
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }

  void _disconnect() {
    for (final s in _subs) {
      // A refused connection reports its error again when cancelled.
      s.cancel().ignore();
    }
    _subs.clear();
    for (final t in _state.values) {
      t.online = false;
    }
  }

  Future<void> _connect() async {
    _retryTimer?.cancel();
    _disconnect();
    _setPhase(SyncPhase.connecting);
    try {
      await prepare?.call();
    } catch (_) {
      // Offline, most likely. Connecting below reports the real problem.
    }
    if (_stopped || _subs.isNotEmpty) return;
    for (final table in tables) {
      _subs.add(_cloud.watch(uid, table.name, since: _state[table.name]!.cursor).listen(
            (snap) => _receive(table, snap),
            onError: (Object e) => _fail(e),
            cancelOnError: true,
          ));
    }
  }

  void _fail(Object e) {
    if (_stopped) return;
    final error = e is CloudException ? e.error : CloudError.unknown;
    _disconnect();
    _error = error;
    _setPhase(error == CloudError.offline ? SyncPhase.offline : SyncPhase.error);
    final wait = retryAfter * (1 << _failures.clamp(0, 10));
    _failures++;
    _retryTimer?.cancel();
    _retryTimer = Timer(wait > _maxRetry ? _maxRetry : wait, _connect);
  }

  void _setPhase(SyncPhase phase) {
    if (_stopped) return;
    _phase = phase;
    if (phase != SyncPhase.error && phase != SyncPhase.offline) _error = null;
    notifyListeners();
  }

  // ── Saved bookkeeping ──

  /// Returns false when this device has never synced for this user.
  bool _load() {
    for (final t in tables) {
      _state[t.name] = _TableState();
    }
    final raw = _prefs.getString(_stateKey);
    if (raw == null) return false;
    try {
      final saved = (jsonDecode(raw) as Map<String, dynamic>)['tables'] as Map<String, dynamic>;
      for (final t in tables) {
        final s = saved[t.name] as Map<String, dynamic>?;
        if (s == null) continue;
        final next = _TableState()
          ..isNew = false
          ..cursor = (s['cursor'] as num).toInt()
          ..latest = (s['latest'] as num).toInt()
          ..base.addAll((s['base'] as Map<String, dynamic>).cast<String, String>());
        (s['pending'] as Map<String, dynamic>).forEach((id, v) {
          next.pending[id] = _Pending(((v as List)[0] as num).toInt(), v[1] as String?);
        });
        _state[t.name] = next;
      }
      return true;
    } catch (_) {
      // Unreadable: start over. Nothing is lost, records are compared again.
      for (final t in tables) {
        _state[t.name] = _TableState();
      }
      return false;
    }
  }

  String _encode() => jsonEncode({
        'version': 1,
        'tables': {
          for (final e in _state.entries)
            e.key: {
              'cursor': e.value.cursor,
              'latest': e.value.latest,
              'base': e.value.base,
              'pending': {for (final p in e.value.pending.entries) p.key: [p.value.at, p.value.hash]},
            },
        },
      });

  /// Saves the bookkeeping, but never ahead of the records it describes.
  Future<void> _save() => _saving = _saving.then((_) async {
        Future<void> merging;
        do {
          merging = _merging;
          await merging;
        } while (!identical(merging, _merging));
        if (_storageFailed) return;
        await _prefs.setString(_stateKey, _encode());
      }).then((_) {}, onError: (_) {});

  /// Records can be missing at startup because the device could not save them
  /// or their list became unreadable. That must not look like the user deleted
  /// them, so they are downloaded again. Real deletions are already pending.
  Future<void> _restoreMissing() async {
    for (final t in tables) {
      final key = '${t.storageKey}$suffix';
      final raw = _prefs.getString(key);
      if (t.isEmpty && raw != null && raw.isNotEmpty && raw.trim() != '[]') await _prefs.setString('$key.damaged', raw);
      final s = _state[t.name]!;
      final local = t.fingerprints();
      bool missing(String id) => !local.containsKey(id) && !(s.pending.containsKey(id) && s.pending[id]!.hash == null);
      if (s.base.keys.any(missing)) {
        s.base.removeWhere((id, _) => missing(id));
        s.pending.removeWhere((id, _) => missing(id));
        s.cursor = 0;
      }
    }
  }

  // ── Local changes ──

  void _onLocalChange() {
    _scanTimer?.cancel();
    _scanTimer = Timer(debounce, () {
      if (_scan()) {
        unawaited(_save());
        notifyListeners();
      }
      unawaited(_push());
    });
  }

  /// Finds records that differ from the last agreed version.
  bool _scan({bool starting = false}) {
    if (_stopped) return false;
    bool changed = false;
    final now = _clock().millisecondsSinceEpoch;
    for (final table in tables) {
      final s = _state[table.name]!;
      final local = table.fingerprints();
      void mark(String id, String? hash) {
        final old = s.pending[id];
        if (old != null && old.hash == hash) return;
        s.pending[id] = _Pending(starting && s.isNew ? 0 : max(now, s.latest + 1), hash);
        changed = true;
      }

      local.forEach((id, hash) {
        if (s.base[id] != hash) mark(id, hash);
      });
      for (final id in s.base.keys) {
        if (!local.containsKey(id)) mark(id, null);
      }
      s.pending.removeWhere((id, p) {
        final agreed = s.base[id] == local[id] && !s.attempted.contains(id);
        if (agreed) changed = true;
        return agreed;
      });
      for (final id in s.attempted) {
        // Uploaded, possibly without an answer, then deleted or changed back.
        if (s.pending.containsKey(id)) mark(id, local[id]);
      }
    }
    return changed;
  }

  // ── Cloud changes ──

  Future<void> _receive(RecordTable<Object> table, CloudSnapshot snap) async {
    if (_stopped) return;
    final s = _state[table.name]!;
    if (!snap.online) {
      s.online = false;
      _error = CloudError.offline;
      _setPhase(SyncPhase.offline);
      return;
    }
    _scan();
    final local = table.fingerprints();
    final apply = <String, Map<String, dynamic>?>{};
    for (final doc in snap.docs) {
      s.latest = max(s.latest, doc.changedAt);
      String? hash;
      Map<String, dynamic>? data;
      if (doc.data != null) {
        try {
          data = table.normalize(doc.id, doc.data!);
        } catch (_) {
          continue; // Unreadable here; leave both copies alone.
        }
        hash = RecordTable.fingerprint(data);
      }
      final pending = s.pending[doc.id];
      if (hash != local[doc.id]) {
        // Ties go to the cloud, so a device with old data cannot undo edits.
        if (pending != null && pending.at > doc.changedAt) {
          if (hash == null) {
            s.base.remove(doc.id);
          } else {
            s.base[doc.id] = hash;
          }
          continue;
        }
        apply[doc.id] = data;
      }
      s.pending.remove(doc.id);
      s.attempted.remove(doc.id);
      if (hash == null) {
        s.base.remove(doc.id);
      } else {
        s.base[doc.id] = hash;
      }
    }
    for (final doc in snap.docs) {
      if (doc.syncedAt > s.cursor) s.cursor = doc.syncedAt;
    }
    s.online = true;
    final merged = table.merge(apply);
    _merging = Future.wait([_merging, merged]).then((_) {}, onError: (_) {});
    try {
      await merged;
    } catch (_) {
      // Storage is full. Stop here; the next start continues from the last
      // saved point.
      _storageFailed = true;
      _fail(const CloudException(CloudError.storage));
      _retryTimer?.cancel();
      return;
    }
    if (_stopped) return;
    unawaited(_save());
    await _push();
  }

  // ── Uploading ──

  bool get _allOnline => _state.values.every((t) => t.online);

  List<(CloudWrite, String?)> _collect() {
    final out = <(CloudWrite, String?)>[];
    int size = 0;
    for (final table in tables) {
      final s = _state[table.name]!;
      for (final e in s.pending.entries) {
        if (_rejected.contains(_rejectKey(table.name, e.key, e.value.hash))) continue;
        final data = e.value.hash == null ? null : table.read(e.key);
        if (e.value.hash != null && data == null) continue; // Changed since the last scan.
        size += 300;
        for (final field in RecordTable.photoFields) {
          size += (data?[field] as String?)?.length ?? 0;
        }
        if (out.isNotEmpty && size > _maxBatchChars) return out;
        out.add((CloudWrite(table: table.name, id: e.key, data: data, changedAt: e.value.at), data == null ? null : RecordTable.fingerprint(data)));
        if (out.length == _maxBatch) return out;
      }
    }
    return out;
  }

  static String _rejectKey(String table, String id, String? hash) => '$table/$id/$hash';

  Future<void> _push() async {
    if (_stopped || !_started || _storageFailed) return;
    if (_pushing) {
      _pushAgain = true;
      return;
    }
    // Wait until the cloud's version of every table is known.
    if (!_allOnline) return;
    _pushing = true;
    try {
      do {
        _pushAgain = false;
        while (!_stopped && _allOnline) {
          final batch = _collect();
          if (batch.isEmpty) break;
          _setPhase(SyncPhase.syncing);
          await _upload(batch);
          if (_scan()) _pushAgain = true;
          await _save();
        }
      } while (_pushAgain && !_stopped && _allOnline);
      if (_stopped || !_allOnline) return;
      _failures = 0;
      _lastSynced = _clock();
      _setPhase(SyncPhase.synced);
    } catch (e) {
      _fail(e);
    } finally {
      _pushing = false;
    }
  }

  Future<void> _upload(List<(CloudWrite, String?)> batch) async {
    try {
      await _send(batch);
    } on CloudException catch (e) {
      if (e.error != CloudError.denied) rethrow;
      // One unacceptable record refuses the whole batch. Find it, so it does
      // not hold up the rest.
      int accepted = 0;
      final refused = <String>{};
      for (final item in batch) {
        try {
          await _send([item]);
          accepted++;
        } on CloudException catch (e) {
          if (e.error != CloudError.denied) rethrow;
          refused.add(_rejectKey(item.$1.table, item.$1.id, item.$2));
          // Everything is refused: this is about access, not about a record.
          if (accepted == 0 && refused.length >= 5) rethrow;
        }
        if (_stopped) return;
      }
      if (accepted == 0) rethrow;
      _rejected.addAll(refused);
    }
  }

  Future<void> _send(List<(CloudWrite, String?)> batch) async {
    for (final (w, _) in batch) {
      _state[w.table]!.attempted.add(w.id);
    }
    await _cloud.write(uid, [for (final (w, _) in batch) w]).timeout(writeTimeout, onTimeout: () => throw const CloudException(CloudError.offline, 'timeout'));
    for (final (w, hash) in batch) {
      final s = _state[w.table]!;
      s.attempted.remove(w.id);
      if (hash == null) {
        s.base.remove(w.id);
      } else {
        s.base[w.id] = hash;
      }
      if (s.pending[w.id]?.hash == hash) s.pending.remove(w.id);
    }
  }
}
