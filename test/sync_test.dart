import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/models/khata_entry.dart';
import 'package:my_app/core/services/backup_service.dart';
import 'package:my_app/core/services/khata_store.dart';
import 'package:my_app/core/services/profile_store.dart';
import 'package:my_app/core/services/stock_store.dart';
import 'package:my_app/core/sync/cloud_records.dart';
import 'package:my_app/core/sync/firestore_records.dart';
import 'package:my_app/core/sync/sync_controller.dart';
import 'package:my_app/core/sync/sync_engine.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A cloud in memory that can go offline, refuse records or lose answers.
class _Cloud implements CloudRecords {
  final Map<String, Map<String, CloudDoc>> tables = {};
  final List<(String, StreamController<CloudSnapshot>)> _open = [];
  int _serverTime = 1000000000;
  bool online = true;
  bool loseAnswers = false;
  bool Function(CloudWrite)? refuse;
  int writes = 0;

  String _path(String uid, String table) => '$uid/$table';
  Map<String, CloudDoc> of(String uid, String table) => tables[_path(uid, table)] ?? {};

  @override
  Stream<CloudSnapshot> watch(String uid, String table, {required int since}) {
    final path = _path(uid, table);
    late final StreamController<CloudSnapshot> c;
    c = StreamController(
      onListen: () {
        _open.add((path, c));
        c.add(online ? CloudSnapshot(of(uid, table).values.where((d) => d.syncedAt > since).toList()) : const CloudSnapshot([], online: false));
      },
      onCancel: () => _open.removeWhere((e) => identical(e.$2, c)),
    );
    return c.stream;
  }

  @override
  Future<void> write(String uid, List<CloudWrite> batch) async {
    await Future<void>.delayed(Duration.zero);
    if (!online) throw const CloudException(CloudError.offline);
    if (refuse != null && batch.any(refuse!)) throw const CloudException(CloudError.denied);
    writes += batch.length;
    final changed = <String, List<CloudDoc>>{};
    for (final w in batch) {
      final doc = CloudDoc(id: w.id, data: w.data, changedAt: w.changedAt, syncedAt: ++_serverTime);
      (tables[_path(uid, w.table)] ??= {})[w.id] = doc;
      (changed[_path(uid, w.table)] ??= []).add(doc);
    }
    for (final (path, c) in _open.toList()) {
      if (changed[path] != null) c.add(CloudSnapshot(changed[path]!));
    }
    if (loseAnswers) await Completer<void>().future;
  }

  void setOnline(bool value) {
    online = value;
    for (final (_, c) in _open.toList()) {
      c.add(CloudSnapshot(const [], online: value));
    }
  }
}

class _Phone {
  _Phone(this.prefs, this.cloud, {this.clock})
      : khata = KhataStore(prefs),
        stock = StockStore(prefs) {
    engine = SyncEngine(
      uid: 'u1',
      prefs: prefs,
      cloud: cloud,
      tables: [...khata.tables, stock.table],
      changes: Listenable.merge([khata, stock]),
      debounce: const Duration(milliseconds: 5),
      writeTimeout: const Duration(milliseconds: 40),
      retryAfter: const Duration(milliseconds: 30),
      clock: clock,
    );
  }

  /// Each instance reads from its own cache, like a separate device.
  static Future<_Phone> create(CloudRecords cloud, {Map<String, Object> saved = const {}, DateTime Function()? clock, bool start = true}) async {
    SharedPreferences.setMockInitialValues(saved);
    final phone = _Phone(await SharedPreferences.getInstance(), cloud, clock: clock);
    addTearDown(phone.engine.stop);
    if (start) {
      await phone.engine.start();
      await _settle();
    }
    return phone;
  }

  Map<String, Object> get disk => {for (final k in prefs.getKeys()) k: prefs.get(k)!};

  /// Closes the app and opens it again with what was saved.
  Future<_Phone> restart({CloudRecords? cloud, Map<String, Object> overwrite = const {}}) {
    engine.stop();
    return create(cloud ?? this.cloud, saved: {...disk, ...overwrite}, clock: clock);
  }

  final SharedPreferences prefs;
  final CloudRecords cloud;
  final DateTime Function()? clock;
  final KhataStore khata;
  final StockStore stock;
  late final SyncEngine engine;

  List<String> get names => khata.customers.map((c) => c.name).toList();
}

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 60));

Future<void> _seed(KhataStore khata, StockStore stock) async {
  await khata.addCustomer(name: 'Bilal', phone: '0300', photoData: 'cGhvdG8=');
  await khata.addSale(customerId: khata.customers.first.id, itemName: 'Aloo', quantity: 2, unit: 'kg', rate: 80, paidAmount: 60, status: PaymentStatus.partial);
  await khata.addSupplier(name: 'Mandi', phone: '0321');
  await khata.addPurchase(supplierId: khata.suppliers.first.id, itemName: 'Pyaz', quantity: 5, unit: 'man', unitPrice: 900, amountPaid: 100);
  await khata.addExpense(title: 'Bijli', category: 'Electricity', amount: 250, paymentMethod: 'Cash');
  await khata.upsertPrice(itemName: 'آلو / Aloo', unit: 'kg', purchasePrice: 60, sellingPrice: 80);
  await stock.add(name: 'Aloo', quantity: 3, unit: 'kg');
}

Map<String, Map<String, String>> _all(KhataStore khata, StockStore stock) => {for (final t in [...khata.tables, stock.table]) t.name: t.fingerprints()};

void main() {
  group('two phones', () {
    test('existing records upload once and appear on a new phone', () async {
      final cloud = _Cloud();
      final a = await _Phone.create(cloud, start: false);
      await _seed(a.khata, a.stock);
      await a.engine.start();
      await _settle();
      expect(a.engine.phase, SyncPhase.synced);
      expect(a.engine.pendingCount, 0);
      expect(cloud.writes, 7);

      final b = await _Phone.create(cloud);
      expect(_all(b.khata, b.stock), _all(a.khata, a.stock));
      expect(b.khata.balanceForCustomer(b.khata.customers.single.id), 100);

      final a2 = await a.restart();
      final b2 = await b.restart();
      expect(cloud.writes, 7, reason: 'nothing is uploaded twice');
      expect(_all(a2.khata, a2.stock), _all(b2.khata, b2.stock));
      expect(a2.khata.entries, hasLength(1));
    });

    test('edits and deletions travel both ways', () async {
      final cloud = _Cloud();
      final a = await _Phone.create(cloud);
      final b = await _Phone.create(cloud);
      await _seed(a.khata, a.stock);
      await _settle();
      await b.khata.updateCustomer(b.khata.customers.single.copyWith(name: 'Bilal Ahmed'));
      await _settle();
      expect(a.names, ['Bilal Ahmed']);

      await a.khata.deleteCustomer(a.khata.customers.single.id);
      await _settle();
      expect(b.khata.customers, isEmpty);
      expect(b.khata.entries, isEmpty);
      expect(cloud.of('u1', 'customers').values.single.data, isNull, reason: 'the content is gone from the cloud');
      expect((await b.restart()).khata.customers, isEmpty);
    });

    test('the later edit wins when both changed offline', () async {
      final cloud = _Cloud();
      final a = await _Phone.create(cloud);
      final b = await _Phone.create(cloud);
      await a.khata.addCustomer(name: 'Bilal', phone: '');
      await _settle();
      cloud.setOnline(false);
      await a.khata.updateCustomer(a.khata.customers.single.copyWith(name: 'Earlier'));
      await _settle();
      await b.khata.updateCustomer(b.khata.customers.single.copyWith(name: 'Later'));
      await _settle();
      expect(a.engine.phase, SyncPhase.offline);
      expect(a.engine.pendingCount, 1);
      cloud.setOnline(true);
      await _settle();
      await _settle();
      expect([a.names, b.names], [['Later'], ['Later']]);
      expect(a.engine.phase, SyncPhase.synced);
    });

    test('a phone with a slow clock can still edit what it has seen', () async {
      final cloud = _Cloud();
      final a = await _Phone.create(cloud);
      final b = await _Phone.create(cloud, clock: () => DateTime(2001));
      await a.khata.addCustomer(name: 'Bilal', phone: '');
      await _settle();
      await b.khata.updateCustomer(b.khata.customers.single.copyWith(name: 'Fixed'));
      await _settle();
      expect([a.names, b.names], [['Fixed'], ['Fixed']]);
    });

    test('a phone with an old copy does not undo newer edits', () async {
      final cloud = _Cloud();
      final a = await _Phone.create(cloud);
      await a.khata.addCustomer(name: 'Old', phone: '');
      final old = {KhataStore.customersKey: a.prefs.getString(KhataStore.customersKey)!};
      await a.khata.updateCustomer(a.khata.customers.single.copyWith(name: 'New'));
      await _settle();
      final b = await _Phone.create(cloud, saved: old);
      expect([a.names, b.names], [['New'], ['New']]);
    });
  });

  group('nothing is lost when', () {
    test('changes are made offline and the app restarts', () async {
      final cloud = _Cloud();
      final a = await _Phone.create(cloud);
      await a.khata.addCustomer(name: 'Keep', phone: '');
      await a.khata.addCustomer(name: 'Remove', phone: '');
      await _settle();
      cloud.setOnline(false);
      await a.khata.addCustomer(name: 'Added offline', phone: '');
      await a.khata.deleteCustomer(a.khata.customers.firstWhere((c) => c.name == 'Remove').id);
      await _settle();
      final a2 = await a.restart();
      expect(a2.names, ['Added offline', 'Keep']);
      cloud.setOnline(true);
      await _settle();
      final b = await _Phone.create(cloud);
      expect(b.names, ['Added offline', 'Keep']);
    });

    test('stored records are damaged or vanish', () async {
      for (final broken in ['{not json', '[]']) {
        final cloud = _Cloud();
        final a = await _Phone.create(cloud);
        await _seed(a.khata, a.stock);
        await _settle();
        final a2 = await a.restart(overwrite: {KhataStore.customersKey: broken});
        expect(a2.names, ['Bilal'], reason: broken);
        expect(cloud.of('u1', 'customers').values.single.data, isNotNull, reason: broken);
      }
    });

    test('the cloud is empty', () async {
      final a = await _Phone.create(_Cloud());
      await _seed(a.khata, a.stock);
      await _settle();
      final a2 = await a.restart(cloud: _Cloud());
      expect(a2.names, ['Bilal']);
      expect(a2.khata.entries, hasLength(1));
    });

    test('an upload succeeds but its answer is lost', () async {
      final cloud = _Cloud()..loseAnswers = true;
      final a = await _Phone.create(cloud);
      await a.khata.addCustomer(name: 'Once', phone: '');
      await _settle();
      cloud.loseAnswers = false;
      await _settle();
      await _settle();
      expect(a.names, ['Once']);
      expect(cloud.of('u1', 'customers'), hasLength(1));
      expect(a.engine.pendingCount, 0);
    });

    test('one record is refused by the cloud', () async {
      final cloud = _Cloud()..refuse = (w) => w.data?['name'] == 'Bad';
      final a = await _Phone.create(cloud);
      await a.khata.addCustomer(name: 'Bad', phone: '');
      await a.khata.addCustomer(name: 'Good', phone: '');
      await _settle();
      expect(cloud.of('u1', 'customers').values.map((d) => d.data!['name']), ['Good']);
      expect(a.names, ['Bad', 'Good']);
      expect(a.engine.rejectedCount, 1);
      expect(a.engine.phase, SyncPhase.synced);
    });

    test('access is refused, until it works again', () async {
      final cloud = _Cloud()..refuse = (_) => true;
      final a = await _Phone.create(cloud);
      await _seed(a.khata, a.stock);
      await _settle();
      expect(a.engine.phase, SyncPhase.error);
      expect(a.engine.error, CloudError.denied);
      expect(a.names, ['Bilal']);
      cloud.refuse = null;
      await a.engine.syncNow();
      await _settle();
      expect(a.engine.phase, SyncPhase.synced);
      expect(cloud.of('u1', 'customers'), hasLength(1));
    });

    test('a photo is too large for the cloud', () async {
      final cloud = _Cloud();
      final a = await _Phone.create(cloud);
      final b = await _Phone.create(cloud);
      final photo = 'A' * (a.khata.tables.first.photoLimit + 4);
      await a.khata.addCustomer(name: 'Bilal', phone: '', photoData: photo);
      await _settle();
      await b.khata.updateCustomer(b.khata.customers.single.copyWith(phone: '0300'));
      await _settle();
      expect(a.khata.customers.single.phone, '0300');
      expect(a.khata.customers.single.photoData == photo, isTrue);
    });

    test('records are deleted by mistake and brought back', () async {
      final cloud = _Cloud();
      final a = await _Phone.create(cloud);
      final b = await _Phone.create(cloud);
      await _seed(a.khata, a.stock);
      await _settle();
      final before = _all(a.khata, a.stock);
      final auth = MockFirebaseAuth();
      final backup = BackupService(a.prefs, a.khata, a.stock, ProfileController(a.prefs, auth));
      await backup.clearRecords();
      await _settle();
      expect(b.khata.customers, isEmpty);
      await backup.undo();
      await _settle();
      expect(_all(b.khata, b.stock), before);
      expect(_all(a.khata, a.stock), before);
    });
  });

  group('Firestore', () {
    test('stores and returns every record at the owner\'s path', () async {
      final db = FakeFirebaseFirestore();
      final a = await _Phone.create(FirestoreRecords(db));
      await _seed(a.khata, a.stock);
      await _settle();
      await _settle();
      expect(a.engine.phase, SyncPhase.synced);
      final customers = await db.collection('users/u1/customers').get();
      expect(customers.docs.single.data(), containsPair('name', 'Bilal'));
      expect(customers.docs.single.data(), containsPair('deleted', false));
      final b = await _Phone.create(FirestoreRecords(db));
      await _settle();
      expect(_all(b.khata, b.stock), _all(a.khata, a.stock));

      await a.stock.delete(a.stock.items.single.id);
      await _settle();
      final marker = (await db.collection('users/u1/stock').get()).docs.single.data();
      expect(marker.keys.toSet(), {'deleted', 'changedAt', 'syncedAt'});
      expect(b.stock.items, isEmpty);
    });

    test('ids with unusual characters survive', () {
      for (final id in ['آلو / aloo', '..', '__x__', '100% تازہ']) {
        final doc = FirestoreRecords.docId(id);
        expect(doc, isNot(contains('/')));
        expect(FirestoreRecords.recordId(doc), id);
      }
    });
  });

  group('accounts', () {
    SyncController controller(SharedPreferences prefs, MockFirebaseAuth auth, KhataStore khata, StockStore stock, CloudRecords cloud, {ProfileController? profile}) {
      final p = profile ?? ProfileController(prefs, auth);
      return SyncController(prefs: prefs, auth: auth, khata: khata, stock: stock, profile: p, cloud: cloud, backup: BackupService(prefs, khata, stock, p));
    }

    MockFirebaseAuth user(String uid, {bool verified = true}) => MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: uid, email: '$uid@example.com', isEmailVerified: verified, customClaim: {'email_verified': verified}));

    test('existing records go to the first account and never to another', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final khata = KhataStore(prefs);
      final stock = StockStore(prefs);
      final cloud = _Cloud();
      await _seed(khata, stock);

      final first = controller(prefs, user('ali'), khata, stock, cloud);
      await _settle();
      expect(khata.customers, hasLength(1));
      expect(cloud.of('ali', 'customers'), hasLength(1));
      expect(BackupService(prefs, khata, stock, ProfileController(prefs, MockFirebaseAuth())).beforeSyncAt, isNotNull);
      first.dispose();

      final second = controller(prefs, user('sara'), khata, stock, cloud);
      await _settle();
      expect(khata.customers, isEmpty);
      expect(stock.items, isEmpty);
      expect(BackupService(prefs, khata, stock, ProfileController(prefs, MockFirebaseAuth())).beforeSyncAt, isNull);
      await khata.addCustomer(name: 'Sara only', phone: '');
      await Future<void>.delayed(const Duration(milliseconds: 800));
      expect(cloud.of('sara', 'customers').values.single.data!['name'], 'Sara only');
      expect(cloud.of('ali', 'customers').values.single.data!['name'], 'Bilal');
      second.dispose();

      final again = controller(prefs, user('ali'), khata, stock, cloud);
      expect(khata.customers.single.name, 'Bilal');
      again.dispose();
    });

    test('the shop profile follows the account to a new phone', () async {
      final cloud = _Cloud();
      Future<(ProfileController, SyncController, SharedPreferences)> open(String uid, [Map<String, Object> saved = const {}]) async {
        SharedPreferences.setMockInitialValues(saved);
        final prefs = await SharedPreferences.getInstance();
        final auth = user(uid);
        final profile = ProfileController(prefs, auth);
        final sync = controller(prefs, auth, KhataStore(prefs), StockStore(prefs), cloud, profile: profile);
        await _settle();
        return (profile, sync, prefs);
      }

      const shop = UserProfile(name: 'Ali', shopName: 'Ali Sabzi Mart', currency: 'AED', shopLogo: 'bG9nbw==');
      final (a, syncA, prefsA) = await open('ali', {'profile_ali': shop.encode()});
      expect(a.profile.shopName, 'Ali Sabzi Mart');
      final stored = cloud.of('ali', 'profile')['main']!.data!;
      expect(stored['currency'], 'AED');
      expect(stored.containsKey('email'), isFalse);

      final (b, syncB, prefsB) = await open('ali');
      expect([b.profile.shopName, b.profile.currency, b.profile.shopLogo, b.profile.email], ['Ali Sabzi Mart', 'AED', 'bG9nbw==', 'ali@example.com']);
      expect(ProfileStore(prefsB).load('ali')!.shopName, 'Ali Sabzi Mart');

      // Changing and removing on one phone reaches the other.
      await b.save(b.profile.copyWith(shopName: 'New name', shopLogo: ''));
      await Future<void>.delayed(const Duration(milliseconds: 800));
      expect([a.profile.shopName, a.profile.shopLogo], ['New name', '']);
      expect(ProfileStore(prefsA).load('ali')!.shopName, 'New name');

      final (c, syncC, _) = await open('sara');
      expect(c.profile.shopName, '');
      expect(cloud.of('sara', 'profile'), isEmpty);
      for (final s in [syncA, syncB, syncC]) {
        s.dispose();
      }
    });

    test('updating the app on an old phone keeps the newer cloud profile', () async {
      final cloud = _Cloud();
      await cloud.write('ali', [CloudWrite(table: 'profile', id: 'main', data: const UserProfile(shopName: 'Newer').toMap()..remove('email'), changedAt: 5)]);
      SharedPreferences.setMockInitialValues({'profile_ali': const UserProfile(shopName: 'Stale').encode(), 'records_owner': 'ali', 'sync_state_ali': '{"version":1,"tables":{}}'});
      final prefs = await SharedPreferences.getInstance();
      final auth = user('ali');
      final profile = ProfileController(prefs, auth);
      final sync = controller(prefs, auth, KhataStore(prefs), StockStore(prefs), cloud, profile: profile);
      await _settle();
      expect(profile.profile.shopName, 'Newer');
      sync.dispose();
    });

    test('an unverified account does not sync or claim records', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final khata = KhataStore(prefs);
      final stock = StockStore(prefs);
      final cloud = _Cloud();
      await _seed(khata, stock);
      final c = controller(prefs, user('new', verified: false), khata, stock, cloud);
      await _settle();
      expect(c.phase, SyncPhase.off);
      expect(cloud.writes, 0);
      expect(prefs.getString('records_owner'), isNull);
      c.dispose();
    });
  });
}
