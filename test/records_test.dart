import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_app/app.dart';
import 'package:my_app/core/models/khata_entry.dart';
import 'package:my_app/core/services/alert_settings.dart';
import 'package:my_app/core/services/khata_store.dart';
import 'package:my_app/core/services/lang_controller.dart';
import 'package:my_app/core/services/profile_store.dart';
import 'package:my_app/core/services/stock_store.dart';
import 'package:my_app/core/services/theme_service.dart';
import 'package:my_app/core/services/voice_command_parser.dart';
import 'package:my_app/core/utils/formatters.dart';
import 'package:my_app/core/utils/numbers.dart';
import 'package:my_app/features/expenses/expenses_screen.dart';
import 'package:my_app/features/khata/entry_dialogs.dart';
import 'package:my_app/features/people/customer_detail_screen.dart';
import 'package:my_app/features/purchases/suppliers_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Opens [screen], or a button that runs [tap], with an empty khata.
Future<KhataStore> _pump(WidgetTester tester, {Widget? screen, Future<void> Function(BuildContext, KhataStore)? tap, Future<void> Function(KhataStore)? seed}) async {
  tester.view.physicalSize = const Size(400, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'app_lang': 'en'});
  final prefs = await SharedPreferences.getInstance();
  final store = KhataStore(prefs);
  await seed?.call(store);
  await tester.pumpWidget(SabziMateApp(
    themeController: ThemeController(prefs),
    langController: LangController(prefs),
    store: store,
    stockStore: StockStore(prefs),
    profileController: ProfileController(prefs, MockFirebaseAuth()),
    alertSettings: AlertSettings(prefs),
    home: screen ?? Scaffold(body: Builder(builder: (context) => TextButton(onPressed: () => tap!(context, store), child: const Text('open')))),
  ));
  await tester.pumpAndSettle();
  if (tap != null) {
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }
  return store;
}

Finder _field(String label) => find.ancestor(of: find.text(label), matching: find.byType(TextFormField));

Future<void> _save(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('saveForm')));
  await tester.pumpAndSettle();
}

Future<void> _sale(KhataStore s, {double qty = 1.25, double rate = 12.5, PaymentStatus status = PaymentStatus.udhar}) async {
  await s.addCustomer(name: 'Bilal', phone: '0300');
  await s.addSale(customerId: s.customers.first.id, itemName: 'Aloo', quantity: qty, unit: 'kg', rate: rate, paidAmount: 0, status: status);
}

void main() {
  test('typed numbers may use Urdu digits and separators', () {
    expect(parseNumber('۱۲۳'), 123);
    expect(parseNumber('٤٫٥'), 4.5);
    expect(parseNumber('1,50,000'), 150000);
    expect(parseNumber(' 2.5 '), 2.5);
    for (final bad in ['', '.', 'abc', '1.2.3', '-5', '9' * 20]) {
      expect(parseNumber(bad), isNull, reason: bad);
    }
    expect([numberText(5), numberText(12.5), numberText(0.125)], ['5', '12.5', '0.125']);
    expect([fmtQty(100), fmtQty(1.25), fmtQty(0.5)], ['100', '1.25', '0.5']);
  });

  group('voice commands', () {
    VoiceIntent parse(String s) => VoiceCommandParser.parse(s);

    test('number words combine', () {
      expect(parse('paanch sau rupay kharcha').number('amount'), 500);
      expect(parse('do hazar paanch sau ka udhar').number('amount'), 2500);
      expect(parse('دو سو پچاس روپے وصول').number('amount'), 250);
      expect(parse('۵۰۰ روپے خرچہ').number('amount'), 500);
    });

    test('a sale keeps decimals, unit and rate', () {
      final v = parse('2.5 kilo aloo 100 rupay');
      expect((v.action, v.number('qty'), v.unit, v.number('rate'), v.text('item')), ('addSale', 2.5, 'kg', 100.0, 'آلو'));
      final swapped = parse('aloo 100 rupay 5 kilo');
      expect((swapped.number('qty'), swapped.number('rate')), (5.0, 100.0));
    });

    test('a lone quantity is not read as a price', () {
      final v = parse('5 kilo aloo');
      expect((v.number('qty'), v.number('rate')), (5.0, null));
    });

    test('mandi is a market, not the unit man', () {
      final v = parse('mandi se aloo laya 10 kilo 50 rupay');
      expect((v.action, v.unit, v.number('qty'), v.number('rate')), ('addPurchase', 'kg', 10.0, 50.0));
    });

    test('a credit sale keeps its goods', () {
      final v = parse('3 kilo pyaz 80 rupay udhar');
      expect((v.action, v.text('payStatus'), v.number('rate')), ('addSale', 'udhar', 80.0));
    });

    test('the cost of waste is never invented', () => expect(parse('2 kilo tamatar kharab').number('amount'), isNull));

    test('wrong types from an AI model are tolerated', () {
      const v = VoiceIntent(action: 'addSale', fields: {'qty': '2', 'rate': null, 'item': 5, 'unit': 'kilo', 'amount': 0}, displayText: '');
      expect((v.number('qty'), v.number('rate'), v.text('item'), v.unit, v.number('amount')), (2.0, null, '', 'kg', null));
    });
  });

  testWidgets('a spoken payment without an amount opens an empty form', (tester) async {
    await _pump(tester, seed: _sale, tap: (c, s) => showReceivePaymentDialog(c, s, voiceIntent: VoiceCommandParser.parse('payment wasool')));
    expect(tester.takeException(), isNull);
    expect(find.text('Receive Payment'), findsOneWidget);
  });

  testWidgets('a spoken expense is filled in', (tester) async {
    final store = await _pump(tester, tap: (c, s) => showExpenseDialog(c, s, voiceIntent: VoiceCommandParser.parse('500 rupay bijli kharcha')));
    await _save(tester);
    expect((store.expenses.single.amount, store.expenses.single.category), (500.0, 'Electricity'));
  });

  testWidgets('saving an entry unchanged keeps its exact amounts', (tester) async {
    final store = await _pump(tester, seed: _sale, tap: (c, s) => showEditEntryDialog(c, s, s.entries.single));
    await _save(tester);
    final e = store.entries.single;
    expect((e.quantity, e.rate, e.totalAmount, e.status), (1.25, 12.5, 15.625, PaymentStatus.udhar));
  });

  testWidgets('an invalid form stays open with what was typed', (tester) async {
    final store = await _pump(
      tester,
      seed: (s) async {
        await s.addCustomer(name: 'Bilal', phone: '');
        await s.addCustomer(name: 'Hamza', phone: '');
      },
      tap: (c, s) => showAddSaleDialog(c, s),
    );
    await tester.enterText(_field('Item *'), 'Gajar');
    await _save(tester);
    expect(store.entries, isEmpty);
    expect(find.text('Gajar'), findsOneWidget);
    // With several customers none is chosen silently.
    expect(find.text('Choose a customer.'), findsOneWidget);
    expect(find.text('This is required.'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hamza').last);
    await tester.pumpAndSettle();
    await tester.enterText(_field('Rate (PKR)'), '۸۰');
    await _save(tester);
    expect(store.entries.single.totalAmount, 80);
    expect(store.customerById(store.entries.single.customerId)!.name, 'Hamza');
    expect(find.text('Sale saved'), findsOneWidget);
  });

  testWidgets('supplier payments settle the oldest purchases', (tester) async {
    final store = await _pump(
      tester,
      screen: const SuppliersScreen(),
      seed: (s) async {
        await s.addSupplier(name: 'Mandi', phone: '');
        final id = s.suppliers.single.id;
        await s.addPurchase(supplierId: id, itemName: 'new', quantity: 1, unit: 'kg', unitPrice: 300, amountPaid: 0, date: DateTime(2026, 2));
        await s.addPurchase(supplierId: id, itemName: 'old', quantity: 1, unit: 'kg', unitPrice: 200, amountPaid: 50, date: DateTime(2026));
      },
    );
    await tester.tap(find.text('Record payment'));
    await tester.pumpAndSettle();
    await tester.enterText(_field('Amount (PKR) *'), '500');
    await _save(tester);
    expect(find.text('This is more than the total.'), findsOneWidget);
    await tester.enterText(_field('Amount (PKR) *'), '250');
    await _save(tester);
    expect({for (final p in store.purchases) p.itemName: p.remaining}, {'new': 200.0, 'old': 0.0});
  });

  test('balances follow every change and settle to exactly zero', () async {
    SharedPreferences.setMockInitialValues({});
    final s = KhataStore(await SharedPreferences.getInstance());
    await s.addCustomer(name: 'A', phone: '');
    final id = s.customers.single.id;
    for (final a in [0.1, 0.2]) {
      await s.addUdhar(customerId: id, itemName: '', amount: a);
    }
    expect(s.balanceForCustomer(id), closeTo(0.3, 1e-9));
    await s.addPayment(customerId: id, amount: 0.3);
    expect(s.balanceForCustomer(id), 0);
    expect(s.customersWithUdhar, 0);
    await s.deleteEntry(s.entries.firstWhere((e) => e.isPayment).id);
    expect(s.customersWithUdhar, 1);
    await s.deleteCustomer(id);
    expect((s.customerById(id), s.balanceForCustomer(id)), (null, 0.0));
  });

  test('WhatsApp numbers', () {
    expect(whatsAppNumber('0300 1234567', 'PKR'), '923001234567');
    expect(whatsAppNumber('0092-300-1234567', 'PKR'), '923001234567');
    expect(whatsAppNumber('+971 50 1234567', 'PKR'), '971501234567');
    expect(whatsAppNumber('050 1234567', 'AED'), '971501234567');
    expect(whatsAppNumber('923001234567', 'PKR'), '923001234567');
  });
}
