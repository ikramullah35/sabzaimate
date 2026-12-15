import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/services/alert_settings.dart';
import 'core/services/khata_store.dart';
import 'core/services/lang_controller.dart';
import 'core/services/profile_store.dart';
import 'core/services/stock_store.dart';
import 'core/services/theme_service.dart';
import 'features/splash/splash_screen.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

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

  runApp(SabziMateApp(
    themeController: themeController,
    langController: langController,
    store: store,
    stockStore: stockStore,
    profileController: ProfileController(prefs, FirebaseAuth.instance),
    alertSettings: AlertSettings(prefs),
    home: const SplashScreen(),
  ));
}
