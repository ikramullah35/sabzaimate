// ignore_for_file: avoid_print, invalid_use_of_visible_for_testing_member
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:my_app/core/models/khata_entry.dart';
import 'package:my_app/core/services/khata_store.dart';
import 'package:my_app/core/services/stock_store.dart';
import 'package:my_app/core/sync/firestore_records.dart';
import 'package:my_app/core/sync/sync_engine.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> wait([int ms = 2500]) => Future.delayed(Duration(milliseconds: ms));
Future<(KhataStore, StockStore, SyncEngine)> phone(String uid, FirestoreRecords cloud, [Map<String, Object> saved = const {}]) async {
  SharedPreferences.setMockInitialValues(saved);
  final prefs = await SharedPreferences.getInstance();
  final k = KhataStore(prefs), s = StockStore(prefs);
  return (k, s, SyncEngine(uid: uid, prefs: prefs, cloud: cloud, tables: [...k.tables, s.table], changes: Listenable.merge([k, s])));
}

void check(String name, bool ok, [Object? info]) => print('PROBE ${ok ? 'ok  ' : 'FAIL'} $name ${ok ? '' : info}');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SizedBox());
  try {
    await Firebase.initializeApp(options: const FirebaseOptions(apiKey: 'fake', appId: '1:1:web:1', messagingSenderId: '1', projectId: 'demo-sabzi'));
    await FirebaseAuth.instance.useAuthEmulator('127.0.0.1', 9099);
    final cloud = FirestoreRecords.standard();
    FirebaseFirestore.instance.useFirestoreEmulator('127.0.0.1', 8080);
    final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: 'probe${DateTime.now().millisecondsSinceEpoch}@example.com', password: 'secret1');
    final uid = cred.user!.uid;

    final (k0, _, e0) = await phone(uid, cloud);
    await k0.addCustomer(name: 'Early', phone: '');
    await e0.start();
    await wait();
    check('unverified is refused', e0.phase == SyncPhase.error && k0.customers.length == 1, '${e0.phase} ${e0.error}');
    e0.stop();

    await http.post(Uri.parse('http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/projects/demo-sabzi/accounts:update'), headers: {'Authorization': 'Bearer owner', 'Content-Type': 'application/json'}, body: jsonEncode({'localId': uid, 'emailVerified': true}));
    await cred.user!.reload();
    await FirebaseAuth.instance.currentUser!.getIdToken(true);

    final (ka, sa, ea) = await phone(uid, cloud);
    await ka.addCustomer(name: 'بلال', phone: '0300', photoData: 'cGg=');
    await ka.addSale(customerId: ka.customers.first.id, itemName: 'Aloo', quantity: 2.5, unit: 'kg', rate: 80, paidAmount: 60, status: PaymentStatus.partial);
    await ka.addPayment(customerId: ka.customers.first.id, amount: 10);
    await ka.addWaste(itemName: 'T', quantity: 1, unit: 'kg', amount: 5);
    await ka.addSupplier(name: 'Mandi', phone: '');
    await ka.addPurchase(supplierId: ka.suppliers.first.id, itemName: 'P', quantity: 5, unit: 'man', unitPrice: 900, amountPaid: 100);
    await ka.addExpense(title: 'Bijli', category: 'Electricity', amount: 250, paymentMethod: 'Cash');
    await ka.upsertPrice(itemName: 'آلو / Aloo', unit: 'kg', purchasePrice: 60, sellingPrice: 80);
    await ka.upsertPrice(itemName: 'آلو / Aloo', unit: 'kg', purchasePrice: 61, sellingPrice: 81);
    await sa.add(name: 'Aloo', quantity: 3, unit: 'kg');
    await ea.start();
    await wait();
    check('all record kinds accepted', ea.phase == SyncPhase.synced && ea.pendingCount == 0 && ea.rejectedCount == 0, '${ea.phase} ${ea.error} pending ${ea.pendingCount} rejected ${ea.rejectedCount}');

    final (kb, sb, eb) = await phone(uid, cloud);
    await eb.start();
    await wait();
    String all(KhataStore k, StockStore s) => jsonEncode({for (final t in [...k.tables, s.table]) t.name: (t.fingerprints().entries.toList()..sort((a, b) => a.key.compareTo(b.key))).map((e) => '${e.key}${e.value}').toList()});
    check('second phone is identical', all(ka, sa) == all(kb, sb) && kb.entries.length == 3, '${kb.entries.length}');

    await kb.updateCustomer(kb.customers.first.copyWith(name: 'Edited'));
    await ka.deleteExpense(ka.expenses.first.id);
    await wait();
    check('live edit and delete', ka.customers.first.name == 'Edited' && kb.expenses.isEmpty, '${ka.customers.first.name} ${kb.expenses.length}');

    await FirebaseFirestore.instance.disableNetwork();
    await wait(1500);
    await ka.addCustomer(name: 'Offline', phone: '');
    await wait(1500);
    check('offline is noticed, change waits', ea.phase == SyncPhase.offline && ea.pendingCount == 1, '${ea.phase} ${ea.pendingCount}');
    await FirebaseFirestore.instance.enableNetwork();
    await wait(4000);
    check('catches up when online', kb.customers.length == 2 && ea.phase == SyncPhase.synced && eb.phase == SyncPhase.synced, '${kb.customers.length} ${ea.phase} ${eb.phase}');

    final docs = await FirebaseFirestore.instance.collection('users/$uid/customers').get();
    check('no duplicates', docs.docs.length == 2, docs.docs.length);
    await FirebaseAuth.instance.signOut();
    await wait();
    check('logout keeps records', ka.customers.length == 2);
  } catch (e, s) {
    print('PROBE FAIL exception $e $s');
  }
  print('PROBE DONE');
}
