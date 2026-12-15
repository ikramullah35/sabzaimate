import 'package:material_ui/material_ui.dart';

import 'core/navigation/app_router.dart';
import 'core/services/alert_settings.dart';
import 'core/services/app_scope.dart';
import 'core/services/khata_store.dart';
import 'core/services/lang_controller.dart';
import 'core/services/profile_store.dart';
import 'core/services/stock_store.dart';
import 'core/services/theme_service.dart';
import 'core/sync/sync_controller.dart';
import 'core/theme/app_theme.dart';
import 'features/authentication/auth_gate.dart';

class SabziMateApp extends StatelessWidget {
  const SabziMateApp({
    super.key,
    required this.themeController,
    required this.langController,
    required this.store,
    required this.stockStore,
    required this.profileController,
    required this.alertSettings,
    this.syncController,
    this.home,
  });

  final ThemeController themeController;
  final LangController langController;
  final KhataStore store;
  final StockStore stockStore;
  final ProfileController profileController;
  final AlertSettings alertSettings;
  final SyncController? syncController;
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return SyncScope(
      controller: syncController,
      child: LangScope(
      controller: langController,
      child: AppScope(
        theme: themeController,
        store: store,
        stockStore: stockStore,
        child: StoreScope(
          store: store,
          child: StockScope(
            store: stockStore,
            child: ProfileScope(
              controller: profileController,
              child: AlertScope(
                settings: alertSettings,
                child: AnimatedBuilder(
              animation: Listenable.merge(<Listenable>[themeController, langController]),
              builder: (BuildContext context, _) {
                return MaterialApp(
                  title: 'SabziMate',
                  debugShowCheckedModeBanner: false,
                  theme: AppTheme.light,
                  darkTheme: AppTheme.dark,
                  locale: langController.locale,
                  supportedLocales: const [Locale('en'), Locale('ur')],
                  localizationsDelegates: GlobalMaterialLocalizations.delegates,
                  themeMode: themeController.mode,
                  home: home ?? const AuthGate(),
                  onGenerateRoute: AppRouter.onGenerateRoute,
                );
              },
                ),
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}
