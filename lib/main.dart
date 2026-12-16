import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/notifications/phone_notifier.dart';
import 'core/notifications/reminder_scheduler.dart';
import 'core/services/alert_settings.dart';
import 'core/services/backup_service.dart';
import 'core/services/khata_store.dart';
import 'core/services/lang_controller.dart';
import 'core/services/profile_store.dart';
import 'core/services/stock_store.dart';
import 'core/services/theme_service.dart';
import 'core/sync/firestore_records.dart';
import 'core/sync/sync_controller.dart';
import 'features/splash/splash_screen.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Diagnostics are for development; release builds keep the phone log clean.
  if (kReleaseMode) debugPrint = (String? message, {int? wrapWidth}) {};

  // Initialize Firebase before runApp so FirebaseAuth is ready when any
  // screen first builds. Without this, signIn() on Chrome throws
  // network-request-failed because the SDK isn't initialized yet.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } on FirebaseException catch (e) {
    if (e.code != 'duplicate-app') rethrow;
    // Already initialized on hot restart — safe to continue.
  }

  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final ThemeController themeController = ThemeController(prefs);
  final LangController langController = LangController(prefs);
  final KhataStore store = KhataStore(prefs);
  final StockStore stockStore = StockStore(prefs);
  final ProfileController profileController = ProfileController(prefs, FirebaseAuth.instance);
  final PhoneNotifier phoneNotifier = LocalPhoneNotifier();
  final AlertSettings alertSettings = AlertSettings(prefs, phone: phoneNotifier);
  final SyncController syncController = SyncController(
    prefs: prefs,
    auth: FirebaseAuth.instance,
    khata: store,
    stock: stockStore,
    profile: profileController,
    cloud: FirestoreRecords.standard(),
    backup: BackupService(prefs, store, stockStore, profileController),
  );
  // Lives as long as the app; it listens to the stores by itself.
  ReminderScheduler(notifier: phoneNotifier, khata: store, stock: stockStore, settings: alertSettings, lang: langController, profile: profileController);

  runApp(SabziMateApp(
    themeController: themeController,
    langController: langController,
    store: store,
    stockStore: stockStore,
    profileController: profileController,
    alertSettings: alertSettings,
    syncController: syncController,
    home: const SplashScreen(),
  ));
}
