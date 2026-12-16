import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_app/app.dart';
import 'package:my_app/core/localization/urdu_strings.dart';
import 'package:my_app/core/models/khata_entry.dart';
import 'package:my_app/core/services/alert_settings.dart';
import 'package:my_app/core/services/backup_service.dart';
import 'package:my_app/core/services/firebase_email_auth_service.dart';
import 'package:my_app/core/services/khata_store.dart';
import 'package:my_app/core/services/lang_controller.dart';
import 'package:my_app/core/services/profile_store.dart';
import 'package:my_app/core/services/stock_store.dart';
import 'package:my_app/core/services/theme_service.dart';
import 'package:my_app/core/notifications/notice_planner.dart';
import 'package:my_app/core/notifications/phone_notifier.dart';
import 'package:my_app/core/sync/cloud_records.dart';
import 'package:my_app/core/sync/sync_controller.dart';
import 'package:my_app/features/reports/monthly_report_screen.dart';
import 'package:my_app/features/authentication/email_verification_screen.dart';
import 'package:my_app/features/authentication/login_screen.dart';
import 'package:my_app/features/authentication/signup_screen.dart';
import 'package:my_app/features/home/home_screen.dart';
import 'package:my_app/features/expenses/expenses_screen.dart';
import 'package:my_app/features/khata/khata_tab.dart';
import 'package:my_app/features/khata/sales_screen.dart';
import 'package:my_app/features/khata/waste_screen.dart';
import 'package:my_app/features/people/customer_detail_screen.dart';
import 'package:my_app/features/people/people_tab.dart';
import 'package:my_app/features/prices/daily_prices_screen.dart';
import 'package:my_app/features/purchases/purchases_screen.dart';
import 'package:my_app/features/purchases/suppliers_screen.dart';
import 'package:my_app/features/reports/reports_tab.dart';
import 'package:my_app/features/search/search_screen.dart';
import 'package:my_app/features/stock/stock_screen.dart';
import 'package:my_app/features/onboarding/welcome_screen.dart';
import 'package:my_app/features/settings/data_screen.dart';
import 'package:my_app/features/settings/personal_profile_screen.dart';
import 'package:my_app/features/settings/settings_screen.dart';
import 'package:my_app/features/settings/shop_profile_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _PasswordSpy extends FirebaseEmailAuthService {
  _PasswordSpy() : super(auth: MockFirebaseAuth());
  String? changedTo;

  @override
  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    if (currentPassword != 'right-one') throw FirebaseAuthException(code: 'wrong-password');
    changedTo = newPassword;
  }
}

class _Phone implements PhoneNotifier {
  bool allow = true;
  @override
  bool get supported => true;
  @override
  Future<bool> requestPermission() async => allow;
  @override
  Future<void> replaceAll(List<PlannedNotice> notices) async {}
}

class _RefusingCloud implements CloudRecords {
  @override
  Stream<CloudSnapshot> watch(String uid, String table, {required int since}) => Stream.error(const CloudException(CloudError.denied));
  @override
  Future<void> write(String uid, List<CloudWrite> writes) async {}
}

class _Env {
  _Env(this.prefs)
      : auth = FirebaseEmailAuthService(auth: _firebase()),
        lang = LangController(prefs),
        theme = ThemeController(prefs),
        khata = KhataStore(prefs),
        stock = StockStore(prefs),
        alerts = AlertSettings(prefs, phone: _phone),
        profile = ProfileController(prefs, _firebase());

  static MockFirebaseAuth _firebase() => MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'u1', email: 'ali@example.com', displayName: 'Ali'));

  static Future<_Env> create({Map<String, Object> saved = const {}}) async {
    SharedPreferences.setMockInitialValues(saved);
    return _Env(await SharedPreferences.getInstance());
  }

  static final _phone = _Phone();
  final SharedPreferences prefs;
  final FirebaseEmailAuthService auth;
  final LangController lang;
  final ThemeController theme;
  final KhataStore khata;
  final StockStore stock;
  final AlertSettings alerts;
  final ProfileController profile;

  BackupService get backup => BackupService(prefs, khata, stock, profile);

  Widget app(Widget home, {SyncController? sync}) => SabziMateApp(syncController: sync, themeController: theme, langController: lang, store: khata, stockStore: stock, profileController: profile, alertSettings: alerts, home: home);

  Future<void> seed() async {
    await khata.addCustomer(name: 'Bilal Ahmed', phone: '0300 1234567', address: 'Main Bazar');
    final id = khata.customers.first.id;
    await khata.addSale(customerId: id, itemName: 'Aloo', quantity: 12, unit: 'kg', rate: 123456, paidAmount: 1000, status: PaymentStatus.partial);
    await khata.addPayment(customerId: id, amount: 500);
    await khata.addWaste(itemName: 'Tamatar', quantity: 2, unit: 'kg', amount: 300);
    await khata.addSupplier(name: 'Mandi', phone: '0321');
    await khata.addPurchase(supplierId: khata.suppliers.first.id, itemName: 'Pyaz', quantity: 5, unit: 'man', unitPrice: 900, amountPaid: 100);
    await khata.addExpense(title: 'Bijli', category: 'Electricity', amount: 250, paymentMethod: 'Cash');
    await khata.upsertPrice(itemName: 'Aloo', unit: 'kg', purchasePrice: 60, sellingPrice: 80);
    await stock.add(name: 'Aloo', quantity: 3, unit: 'kg');
  }
}

void _size(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(() async {
    final bytes = File('assets/fonts/NotoNaskhArabic.ttf').readAsBytesSync();
    await (FontLoader('NotoNaskhArabic')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  });

  group('every screen lays out', () {
    final screens = <String, Widget Function(_Env)>{
      'home': (_) => const HomeScreen(),
      'khata': (_) => const Scaffold(body: KhataTab()),
      'people': (_) => const Scaffold(body: PeopleTab()),
      'stock': (_) => const StockScreen(),
      'reports': (_) => const Scaffold(body: ReportsTab()),
      'customer': (e) => CustomerDetailScreen(customerId: e.khata.customers.isEmpty ? 'none' : e.khata.customers.first.id),
      'purchases': (_) => const PurchasesScreen(),
      'suppliers': (_) => const SuppliersScreen(),
      'sales': (_) => const SalesScreen(),
      'waste': (_) => const WasteScreen(),
      'expenses': (_) => const ExpensesScreen(),
      'prices': (_) => const DailyPricesScreen(),
      'search': (_) => const SearchScreen(),
      'settings': (e) => SettingsScreen(authService: e.auth),
      'shop': (_) => const ShopProfileScreen(),
      'personal': (e) => PersonalProfileScreen(authService: e.auth),
      'data': (_) => const DataScreen(),
      'monthly report': (_) => const MonthlyReportScreen(),
      'welcome': (_) => const WelcomeScreen(),
      'login': (e) => LoginScreen(authService: e.auth),
      'signup': (e) => SignupScreen(authService: e.auth),
      'verify': (e) => EmailVerificationScreen(authService: e.auth),
    };
    for (final lang in LangController.supported) {
      for (final size in const [Size(320, 640), Size(390, 844), Size(1100, 800)]) {
        for (final seeded in const [true, false]) {
          testWidgets('$lang ${size.width.toInt()}px ${seeded ? 'with data' : 'empty'}', (tester) async {
            _size(tester, size);
            for (final screen in screens.entries) {
              final env = await _Env.create(saved: {'app_lang': lang, 'theme_mode': seeded ? 'dark' : 'light', 'alerts_phone': seeded});
              if (seeded) await env.seed();
              await tester.pumpWidget(env.app(screen.value(env)));
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull, reason: screen.key);
              final direction = Directionality.of(tester.element(find.byType(Scaffold).first));
              expect(direction, lang == 'ur' ? TextDirection.rtl : TextDirection.ltr, reason: screen.key);
              await tester.pumpWidget(const SizedBox());
            }
          });
        }
      }
    }
  });

  for (final lang in LangController.supported) {
    testWidgets('quick action forms open in $lang', (tester) async {
      _size(tester, const Size(360, 1800));
      final env = await _Env.create(saved: {'app_lang': lang});
      await env.seed();
      await tester.pumpWidget(env.app(const HomeScreen()));
      await tester.pumpAndSettle();
      for (final icon in [Icons.point_of_sale_rounded, Icons.request_quote_outlined, Icons.payments_outlined, Icons.person_add_alt_1_rounded, Icons.delete_outline_rounded]) {
        await tester.tap(find.byIcon(icon).first);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextButton)).last);
        await tester.pumpAndSettle();
      }
    });
  }

  for (final lang in LangController.supported) {
    testWidgets('sync problems are explained in $lang', (tester) async {
      _size(tester, const Size(320, 1600));
      final env = await _Env.create(saved: {'app_lang': lang});
      await env.seed();
      final sync = SyncController(prefs: env.prefs, auth: MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'u1', isEmailVerified: true)), khata: env.khata, stock: env.stock, profile: env.profile, cloud: _RefusingCloud(), backup: env.backup);
      await tester.pumpWidget(env.app(const DataScreen(), sync: sync));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(find.textContaining(lang == 'ur' ? 'کلاؤڈ نے اجازت نہیں دی' : 'The cloud refused access'), findsOneWidget);
      expect(env.khata.customers, hasLength(1));
      await tester.pumpWidget(const SizedBox());
      sync.dispose();
    });
  }

  testWidgets('phone notifications need permission', (tester) async {
    _size(tester, const Size(390, 2400));
    final env = await _Env.create(saved: {'app_lang': 'en'});
    await tester.pumpWidget(env.app(SettingsScreen(authService: env.auth)));
    await tester.pumpAndSettle();
    _Env._phone.allow = false;
    await tester.tap(find.byKey(const Key('phoneSwitch')));
    await tester.pumpAndSettle();
    expect(env.alerts.phoneEnabled, isFalse);
    expect(find.textContaining('Allow notifications'), findsOneWidget);
    _Env._phone.allow = true;
    await tester.tap(find.byKey(const Key('phoneSwitch')));
    await tester.pumpAndSettle();
    expect(env.alerts.phoneEnabled, isTrue);
    expect(find.text('Daily summary'), findsOneWidget);
  });

  testWidgets('monthly report opens from Reports and changes month', (tester) async {
    _size(tester, const Size(390, 2400));
    final env = await _Env.create(saved: {'app_lang': 'en'});
    await env.seed();
    await tester.pumpWidget(env.app(const Scaffold(body: ReportsTab())));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('monthlyReport')));
    await tester.pumpAndSettle();
    // 1,481,472 sales − 4,500 purchases − 250 expenses − 300 waste
    expect(find.text('PKR 1,476,422'), findsOneWidget);
    await tester.tap(find.byKey(const Key('previousMonth')));
    await tester.pumpAndSettle();
    expect(find.text('Nothing recorded this month'), findsOneWidget);
  });

  testWidgets('language switches live, mirrors the layout and is saved', (tester) async {
    _size(tester, const Size(390, 1600));
    final env = await _Env.create(saved: {'app_lang': 'en'});
    await tester.pumpWidget(env.app(SettingsScreen(authService: env.auth)));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.byKey(const Key('lang_ur')));
    await tester.pumpAndSettle();
    expect(find.text('سیٹنگز'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
    expect(Directionality.of(tester.element(find.text('سیٹنگز'))), TextDirection.rtl);

    await tester.tap(find.byKey(const Key('lang_both')));
    await tester.pumpAndSettle();
    final title = find.textContaining('Settings |');
    expect(title, findsOneWidget);
    expect(tester.widget<Text>(title).data, contains('سیٹنگز'));
    expect(Directionality.of(tester.element(title)), TextDirection.ltr);
    expect(LangController(env.prefs).lang, 'both');
  });

  testWidgets('language change reaches screens underneath settings', (tester) async {
    _size(tester, const Size(390, 1600));
    final env = await _Env.create(saved: {'app_lang': 'en'});
    await env.seed();
    await tester.pumpWidget(env.app(const HomeScreen()));
    await tester.pumpAndSettle();
    await env.lang.setLang('ur');
    await tester.pumpAndSettle();
    expect(find.text('فوری اعمال'), findsOneWidget);
    expect(find.text('Quick actions'), findsNothing);
  });

  testWidgets('shop profile saves, persists and updates currency', (tester) async {
    _size(tester, const Size(390, 1600));
    final env = await _Env.create(saved: {'app_lang': 'en'});
    await env.seed();
    await tester.pumpWidget(env.app(const HomeScreen()));
    await tester.pumpAndSettle();
    expect(find.textContaining('PKR'), findsWidgets);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shop profile'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('saveShop')));
    await tester.pumpAndSettle();
    expect(find.text('Shop name is required.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('shopNameField')), 'Ali Sabzi');
    await tester.tap(find.byKey(const Key('currencyField')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('AED').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saveShop')));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Ali Sabzi'), findsOneWidget);
    expect(find.textContaining('AED'), findsWidgets);
    expect(find.textContaining('PKR'), findsNothing);
    final saved = ProfileStore(env.prefs).load('u1')!;
    expect((saved.shopName, saved.currency, saved.name), ('Ali Sabzi', 'AED', 'Ali'));
  });

  testWidgets('personal name saves without changing the shop owner name', (tester) async {
    _size(tester, const Size(390, 1400));
    final env = await _Env.create(saved: {'app_lang': 'en'});
    await env.profile.save(env.profile.profile.copyWith(ownerName: 'Hassan'));
    await tester.pumpWidget(env.app(PersonalProfileScreen(authService: env.auth)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('personalNameField')), 'Ali Raza');
    await tester.tap(find.byKey(const Key('savePersonal')));
    await tester.pumpAndSettle();
    final saved = ProfileStore(env.prefs).load('u1')!;
    expect((saved.name, saved.ownerName), ('Ali Raza', 'Hassan'));
  });

  testWidgets('password change checks the current password', (tester) async {
    _size(tester, const Size(390, 1400));
    final env = await _Env.create(saved: {'app_lang': 'en'});
    final spy = _PasswordSpy();
    await tester.pumpWidget(env.app(PersonalProfileScreen(authService: spy)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('changePassword')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('currentPassword')), 'wrong');
    await tester.enterText(find.byKey(const Key('newPassword')), 'NewPass1');
    await tester.enterText(find.byKey(const Key('confirmPassword')), 'Different');
    await tester.tap(find.byKey(const Key('submitAccount')));
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('confirmPassword')), 'NewPass1');
    await tester.tap(find.byKey(const Key('submitAccount')));
    await tester.pumpAndSettle();
    expect(find.text('Incorrect email or password.'), findsOneWidget);
    expect(spy.changedTo, isNull);

    await tester.enterText(find.byKey(const Key('currentPassword')), 'right-one');
    await tester.tap(find.byKey(const Key('submitAccount')));
    await tester.pumpAndSettle();
    expect(spy.changedTo, 'NewPass1');
    expect(find.text('Password changed'), findsOneWidget);
  });

  testWidgets('alert settings control the dashboard bell', (tester) async {
    _size(tester, const Size(390, 1600));
    final env = await _Env.create(saved: {'app_lang': 'en'});
    await env.seed();
    await tester.pumpWidget(env.app(const HomeScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.notifications_none_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Low stock'), findsOneWidget);

    await env.alerts.setLowStockLimit(2);
    await tester.pumpAndSettle();
    expect(find.text('Low stock'), findsNothing);
    expect(find.text('Outstanding udhar'), findsOneWidget);

    await env.alerts.setEnabled(false);
    await tester.pumpAndSettle();
    expect(find.text('Notifications are off'), findsOneWidget);
    expect(AlertSettings(env.prefs).enabled, isFalse);
  });

  testWidgets('delete all asks first and can be undone', (tester) async {
    _size(tester, const Size(390, 1800));
    final env = await _Env.create(saved: {'app_lang': 'en'});
    await env.seed();
    await tester.pumpWidget(env.app(const DataScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deleteAll')));
    await tester.pumpAndSettle();
    expect(env.khata.customers, hasLength(1));
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    expect(env.khata.customers, isEmpty);
    expect(env.stock.items, isEmpty);

    await tester.tap(find.text('Undo last restore or delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    expect(env.khata.customers.single.name, 'Bilal Ahmed');
    expect(env.stock.items, hasLength(1));
  });

  group('backup', () {
    test('text backup restores records on another device', () async {
      final a = await _Env.create();
      await a.seed();
      await a.profile.save(a.profile.profile.copyWith(shopName: 'Ali Sabzi', shopLogo: 'abcd'));
      final text = a.backup.export(includePhotos: false);
      expect(text, isNot(contains('abcd')));
      expect(text, isNot(contains('ali@example.com')));

      final b = await _Env.create();
      await b.backup.restore(text);
      expect(b.khata.totalUdhar, a.khata.totalUdhar);
      expect(b.khata.entries, hasLength(3));
      expect(b.khata.prices, hasLength(1));
      expect(b.stock.items.single.name, 'Aloo');
      expect(b.profile.profile.shopName, 'Ali Sabzi');
      expect(KhataStore(b.prefs).customers, hasLength(1));
    });

    test('damaged backups are rejected without touching records', () async {
      final env = await _Env.create();
      await env.seed();
      final good = jsonDecode(env.backup.export(includePhotos: false)) as Map<String, dynamic>;
      final missing = {...good, 'data': {...good['data'] as Map}..remove(KhataStore.entriesKey)};
      final broken = {...good, 'data': {...good['data'] as Map, KhataStore.customersKey: [{'id': 5}]}};
      for (final bad in ['', 'hello', '{}', '[]', jsonEncode(missing), jsonEncode(broken), jsonEncode({...good, 'app': 'x'})]) {
        await expectLater(env.backup.restore(bad), throwsFormatException);
      }
      expect(env.khata.customers, hasLength(1));
      expect(env.backup.undoAt, isNull);
    });
  });

  test('profiles saved by the previous version still load', () {
    final old = UserProfile.decode('{"name":"Ali","phone":"1","email":"a@b.c","shopName":"S","shopAddress":"A"}')!;
    expect((old.ownerName, old.currency, old.businessType), ('Ali', 'PKR', 'Vegetable shop'));
  });

  test('every translated string has Urdu with the same placeholders', () {
    final literal = RegExp(r'''(?:Tr(?:Text|Label)\(|SettingsHeading\(|\btr\((?:context|ctx),|showNote\(context,|(?:confirmDialog|_confirmRun)\((?:context,)?|_row\(context,|(?:title|subtitle|tooltip|label|note|body|status|deleteTitle|deleteBody):|\breturn |\? null : )\s*(?:const )?(?:'((?:[^'\\\n]|\\.)*)'|"((?:[^"\\\n]|\\.)*)")''');
    final missing = <String>{};
    for (final dir in ['lib/features', 'lib/shared']) {
      for (final file in Directory(dir).listSync(recursive: true).whereType<File>()) {
        for (final m in literal.allMatches(file.readAsStringSync())) {
          final key = m[1] ?? m[2]!;
          if (RegExp('[A-Za-z]{2}').hasMatch(key) && !key.contains(r'$') && !urduStrings.containsKey(key)) missing.add(key);
        }
      }
    }
    expect(missing, isEmpty);
    final slot = RegExp(r'\{\w+\}');
    urduStrings.forEach((en, ur) {
      expect(slot.allMatches(ur).map((m) => m[0]).toSet(), slot.allMatches(en).map((m) => m[0]).toSet(), reason: en);
    });
  });
}
