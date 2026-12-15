/// A record as it exists in the cloud.
class CloudDoc {
  const CloudDoc({required this.id, required this.data, required this.changedAt, required this.syncedAt});
  final String id;

  /// Null when the record was deleted on some device.
  final Map<String, dynamic>? data;

  /// When the user made the change (device clock, ms).
  final int changedAt;

  /// When the server stored it (server clock, ms).
  final int syncedAt;
}

class CloudSnapshot {
  const CloudSnapshot(this.docs, {this.online = true});

  /// Documents added or changed since the previous snapshot.
  final List<CloudDoc> docs;

  /// False while the server cannot be reached.
  final bool online;
}

class CloudWrite {
  const CloudWrite({required this.table, required this.id, required this.data, required this.changedAt});
  final String table;
  final String id;
  final Map<String, dynamic>? data;
  final int changedAt;
}

enum CloudError { offline, denied, quota, storage, unknown }

class CloudException implements Exception {
  const CloudException(this.error, [this.detail = '']);
  final CloudError error;
  final String detail;
  @override
  String toString() => 'CloudException(${error.name}): $detail';
}

/// Cloud storage for one user's records. All errors are [CloudException]s.
abstract interface class CloudRecords {
  /// Emits changes stored after [since] (ms), then every later change. The
  /// first online snapshot is emitted even when there is nothing new.
  Stream<CloudSnapshot> watch(String uid, String table, {required int since});

  /// Stores all [writes], or none of them.
  Future<void> write(String uid, List<CloudWrite> writes);
}
