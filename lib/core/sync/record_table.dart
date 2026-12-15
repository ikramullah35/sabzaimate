import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Connects one locally stored list to one cloud collection.
///
/// The list itself stays owned by its store; this only reads it and applies
/// changes that arrived from another device.
class RecordTable<T extends Object> {
  RecordTable({
    required this.name,
    required this.storageKey,
    required List<T> list,
    required String Function(T) idOf,
    required Map<String, dynamic> Function(T) toMap,
    required T Function(Map<String, dynamic>) fromMap,
    required Future<void> Function() onMerged,
  })  : _list = list,
        _idOf = idOf,
        _toMap = toMap,
        _fromMap = fromMap,
        _onMerged = onMerged;

  /// Cloud collection name.
  final String name;

  /// Key of the list in SharedPreferences, without the account suffix.
  final String storageKey;

  final List<T> _list;
  final String Function(T) _idOf;
  final Map<String, dynamic> Function(T) _toMap;
  final T Function(Map<String, dynamic>) _fromMap;
  final Future<void> Function() _onMerged;

  /// Firestore documents are limited to 1 MiB, so larger photos stay local.
  static const int photoLimit = 700000;
  static const String photoSkipped = 'photoSkipped';

  final Map<String, (T, String)> _hashes = {};

  bool get isEmpty => _list.isEmpty;

  /// Fingerprint of every record that can be synced, by id.
  Map<String, String> fingerprints() {
    final out = <String, String>{};
    for (final item in _list) {
      final id = _idOf(item);
      if (id.isEmpty) continue;
      final cached = _hashes[id];
      // Models are immutable, so the same object always has the same content.
      final hash = cached != null && identical(cached.$1, item) ? cached.$2 : fingerprint(_forCloud(item));
      _hashes[id] = (item, hash);
      out[id] = hash;
    }
    _hashes.removeWhere((id, _) => !out.containsKey(id));
    return out;
  }

  /// The record as it is stored in the cloud; null when it does not exist.
  Map<String, dynamic>? read(String id) {
    for (final item in _list) {
      if (_idOf(item) == id) return _forCloud(item);
    }
    return null;
  }

  Map<String, dynamic> _forCloud(T item) {
    final map = Map<String, dynamic>.of(_toMap(item));
    final photo = map['photoData'];
    if (photo is String && photo.length > photoLimit) {
      map['photoData'] = null;
      map[photoSkipped] = true;
    }
    return map;
  }

  /// Parses a cloud record the way this app version would store it.
  /// Throws when the record is unreadable.
  Map<String, dynamic> normalize(String id, Map<String, dynamic> raw) {
    final item = _fromMap(raw);
    if (_idOf(item) != id) throw const FormatException('Record id does not match');
    return {..._toMap(item), if (raw[photoSkipped] == true) photoSkipped: true};
  }

  /// Applies cloud changes; null removes a record.
  ///
  /// The list is updated before the first await, so callers may update their
  /// own bookkeeping in the same turn.
  Future<void> merge(Map<String, Map<String, dynamic>?> changes) {
    if (changes.isEmpty) return Future.value();
    changes.forEach((id, data) {
      if (data == null) {
        _list.removeWhere((e) => _idOf(e) == id);
        return;
      }
      final i = _list.indexWhere((e) => _idOf(e) == id);
      final map = Map<String, dynamic>.of(data);
      if (map.remove(photoSkipped) == true && i != -1) map['photoData'] = _toMap(_list[i])['photoData'];
      final item = _fromMap(map);
      if (i == -1) {
        _list.add(item);
      } else {
        _list[i] = item;
      }
    });
    return _onMerged();
  }

  static String fingerprint(Map<String, dynamic> map) => sha1.convert(utf8.encode(jsonEncode(_canonical(map)))).toString();

  /// Sorts keys and unifies 5 and 5.0, which differ between storage layers.
  static Object? _canonical(Object? v) => switch (v) {
        final Map<dynamic, dynamic> m => {for (final k in m.keys.cast<String>().toList()..sort()) if (m[k] != null) k: _canonical(m[k])},
        final List<dynamic> l => l.map(_canonical).toList(),
        final num n => n.toDouble().toString(),
        _ => v,
      };
}
