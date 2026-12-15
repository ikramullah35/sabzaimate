import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/models/khata_entry.dart';
import 'package:my_app/core/notifications/notice_planner.dart';
import 'package:my_app/core/notifications/phone_notifier.dart';
import 'package:my_app/core/services/alert_settings.dart';
import 'package:my_app/core/services/business_report.dart';
import 'package:my_app/core/services/khata_store.dart';
import 'package:my_app/core/services/stock_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Notifier implements PhoneNotifier {
  bool allow = true;
  @override
  bool get supported => true;
  @override
  Future<bool> requestPermission() async => allow;
  @override
  Future<void> replaceAll(List<PlannedNotice> notices) async {}
}

void main() {
  late KhataStore khata;
  late StockStore stock;
  late AlertSettings settings;
  late _Notifier notifier;
  late String bilal;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    khata = KhataStore(prefs);
    stock = StockStore(prefs);
    notifier = _Notifier();
    settings = AlertSettings(prefs, phone: notifier);
    await khata.addCustomer(name: 'Bilal', phone: '');
    bilal = khata.customers.single.id;
  });

  Future<void> sale(DateTime date, double amount, {double paid = 0, String item = 'Aloo'}) =>
      khata.addSale(customerId: bilal, itemName: item, quantity: 1, unit: 'kg', rate: amount, paidAmount: paid, status: PaymentStatus.partial, date: date);

  test('monthly report counts only its own month', () async {
    await sale(DateTime(2026, 11, 30, 23, 59, 59), 1000, paid: 1000);
    await sale(DateTime(2026, 12, 1), 500, paid: 200);
    await sale(DateTime(2026, 12, 31, 23, 59, 59, 999), 300, item: 'aloo ');
    await sale(DateTime(2027, 1, 1), 9999);
    await khata.addPayment(customerId: bilal, amount: 100, date: DateTime(2026, 12, 5));
    await khata.addWaste(itemName: 'Tamatar', quantity: 1, unit: 'kg', amount: 50, date: DateTime(2026, 12, 6));
    await khata.addExpense(title: 'Bijli', category: 'Electricity', amount: 70, paymentMethod: 'Cash', date: DateTime(2026, 12, 7));
    await khata.addSupplier(name: 'Mandi', phone: '');
    await khata.addPurchase(supplierId: khata.suppliers.single.id, itemName: 'Pyaz', quantity: 1, unit: 'kg', unitPrice: 400, amountPaid: 0, date: DateTime(2026, 12, 8));

    final r = BusinessReport.month(khata, DateTime(2026, 12, 15));
    expect([r.sales, r.saleCount, r.received, r.udharGiven, r.purchases, r.expenses, r.waste], [800, 2, 300, 600, 400, 70, 50]);
    expect(r.profit, 280);
    expect(r.topItems, [('Aloo', 800.0)]);
    expect(r.topCustomers, [('Bilal', 800.0)]);
    expect(r.expensesByCategory, [('Electricity', 70.0)]);
    expect(BusinessReport.change(r.sales, BusinessReport.month(khata, DateTime(2026, 11)).sales), -20);
    expect(BusinessReport.change(5, 0), isNull);
  });

  test('payments settle the oldest sale first', () async {
    await sale(DateTime(2026, 12, 1), 100);
    await sale(DateTime(2026, 12, 5), 100);
    expect(oldestUnpaid(khata, bilal), DateTime(2026, 12, 1));
    await khata.addPayment(customerId: bilal, amount: 100, date: DateTime(2026, 12, 6));
    expect(oldestUnpaid(khata, bilal), DateTime(2026, 12, 5));
    await khata.addPayment(customerId: bilal, amount: 100, date: DateTime(2026, 12, 7));
    expect(oldestUnpaid(khata, bilal), isNull);
  });

  group('phone notifications', () {
    final now = DateTime(2026, 12, 15, 12);
    List<PlannedNotice> plan({String lang = 'en', DateTime? at}) => planNotices(now: at ?? now, khata: khata, stock: stock, settings: settings, lang: lang, currency: 'PKR');

    test('are off until allowed', () async {
      expect(plan(), isEmpty);
      notifier.allow = false;
      expect(await settings.setPhoneEnabled(true), isFalse);
      expect(plan(), isEmpty);
      notifier.allow = true;
      expect(await settings.setPhoneEnabled(true), isTrue);
      expect(plan(), isNotEmpty);
    });

    test('carry the right figures at the right times, without names', () async {
      await settings.setPhoneEnabled(true);
      await sale(DateTime(2026, 12, 10), 1500, paid: 500);
      await sale(DateTime(2026, 12, 15, 9), 200, paid: 200);
      await stock.add(name: 'Aloo', quantity: 3, unit: 'kg');
      final notices = plan();
      expect(notices.every((n) => n.when.isAfter(now)), isTrue);
      expect(notices.map((n) => n.id).toSet(), hasLength(notices.length));
      PlannedNotice of(int id) => notices.firstWhere((n) => n.id == id);

      expect(of(100).when, DateTime(2026, 12, 15, 21));
      expect(of(100).body, 'Sales PKR 200, received PKR 200, expenses PKR 0');
      expect(of(101).body, contains('Nothing recorded'));
      final reminders = notices.where((n) => n.id ~/ 100 == 2).toList();
      expect(reminders.first.when, DateTime(2026, 12, 17, 10), reason: 'seven full days after the sale');
      expect(reminders.first.body, '1 customers have owed PKR 1,000 for over 7 days');
      expect(of(300).when, DateTime(2026, 12, 16, 9));
      expect(of(400).when, DateTime(2027, 1, 1, 9));
      expect(of(400).body, 'Dec 2026: sales PKR 1,700, profit PKR 1,700');
      expect(notices.any((n) => n.body.contains('Bilal')), isFalse);
      expect(plan(lang: 'ur').first.title, 'روزانہ خلاصہ');
    });

    test('early on the 1st, last month\'s report is still waiting', () async {
      await settings.setPhoneEnabled(true);
      await sale(DateTime(2026, 11, 10), 900, paid: 900);
      final report = plan(at: DateTime(2026, 12, 1, 7)).firstWhere((n) => n.id == 400);
      expect(report.when, DateTime(2026, 12, 1, 9));
      expect(report.body, startsWith('Nov 2026'));
    });

    test('each kind can be turned off', () async {
      await settings.setPhoneEnabled(true);
      await settings.setPhoneDaily(false);
      await settings.setPhoneMonthly(false);
      expect(plan(), isEmpty);
    });
  });
}
