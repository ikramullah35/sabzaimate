import 'package:cloud_firestore/cloud_firestore.dart';

import 'cloud_records.dart';

/// Stores records at `users/{uid}/{table}/{id}`. See `firestore.rules`.
class FirestoreRecords implements CloudRecords {
  FirestoreRecords(this._db);

  /// Records are already kept on the device by the stores, so Firestore's own
  /// disk cache is turned off. This also leaves nothing behind after logout.
  factory FirestoreRecords.standard() {
    final db = FirebaseFirestore.instance;
    db.settings = const Settings(persistenceEnabled: false);
    return FirestoreRecords(db);
  }

  final FirebaseFirestore _db;

  /// Server timestamps can become visible slightly out of order.
  static const Duration _overlap = Duration(minutes: 5);

  CollectionReference<Map<String, dynamic>> _table(String uid, String table) => _db.collection('users').doc(uid).collection(table);

  /// Ids may contain characters Firestore does not allow, such as '/'.
  static String docId(String id) => 'r_${Uri.encodeComponent(id)}';
  static String recordId(String docId) => Uri.decodeComponent(docId.substring(2));

  @override
  Stream<CloudSnapshot> watch(String uid, String table, {required int since}) async* {
    Query<Map<String, dynamic>> query = _table(uid, table);
    if (since > 0) {
      query = query.where('syncedAt', isGreaterThan: Timestamp.fromMillisecondsSinceEpoch(since - _overlap.inMilliseconds));
    }
    // Changes seen while offline are held until the server confirms them.
    final held = <String, CloudDoc>{};
    try {
      await for (final snap in query.snapshots(includeMetadataChanges: true)) {
        for (final change in snap.docChanges) {
          if (change.type == DocumentChangeType.removed || change.doc.metadata.hasPendingWrites) continue;
          final doc = _read(change.doc);
          if (doc != null) held[doc.id] = doc;
        }
        if (snap.metadata.isFromCache) {
          yield const CloudSnapshot([], online: false);
        } else {
          yield CloudSnapshot(held.values.toList());
          held.clear();
        }
      }
    } on FirebaseException catch (e) {
      throw _wrap(e);
    }
  }

  static CloudDoc? _read(DocumentSnapshot<Map<String, dynamic>> doc) {
    final raw = doc.data();
    final synced = raw?['syncedAt'];
    final changed = raw?['changedAt'];
    if (raw == null || synced is! Timestamp || changed is! num || !doc.id.startsWith('r_')) return null;
    final data = Map<String, dynamic>.of(raw)..remove('syncedAt')..remove('changedAt')..remove('deleted');
    return CloudDoc(id: recordId(doc.id), data: raw['deleted'] == true ? null : data, changedAt: changed.toInt(), syncedAt: synced.millisecondsSinceEpoch);
  }

  @override
  Future<void> write(String uid, List<CloudWrite> writes) async {
    final batch = _db.batch();
    for (final w in writes) {
      // A deleted record leaves a marker without any of its content, so other
      // devices can tell "deleted" apart from "not downloaded yet".
      batch.set(_table(uid, w.table).doc(docId(w.id)), {...?w.data, 'deleted': w.data == null, 'changedAt': w.changedAt, 'syncedAt': FieldValue.serverTimestamp()});
    }
    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      throw _wrap(e);
    }
  }

  static CloudException _wrap(FirebaseException e) => CloudException(
        switch (e.code) {
          'unavailable' || 'deadline-exceeded' || 'aborted' || 'cancelled' => CloudError.offline,
          'permission-denied' || 'unauthenticated' || 'invalid-argument' => CloudError.denied,
          'resource-exhausted' => CloudError.quota,
          _ => CloudError.unknown,
        },
        e.code,
      );
}
