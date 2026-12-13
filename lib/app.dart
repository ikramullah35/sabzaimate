import 'package:material_ui/material_ui.dart';

import 'core/navigation/app_router.dart';
import 'core/services/app_scope.dart';
import 'core/services/khata_store.dart';
import 'core/services/lang_controller.dart';
import 'core/services/stock_store.dart';
import 'core/services/theme_service.dart';
import 'core/theme/app_theme.dart';
import 'features/authentication/auth_gate.dart';

class SabziMateApp extends StatelessWidget {
  const SabziMateApp({
    super.key,
    required this.themeController,
    required this.langController,
    required this.store,
    required this.stockStore,
    this.home,
  });

  final ThemeController themeController;
  final LangController langController;
  final KhataStore store;
  final StockStore stockStore;
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return LangScope(
      controller: langController,
      child: AppScope(
        theme: themeController,
        store: store,
        stockStore: stockStore,
        child: StoreScope(
          store: store,
          child: StockScope(
            store: stockStore,
            child: AnimatedBuilder(
              animation: Listenable.merge(<Listenable>[themeController, store, stockStore, langController]),
              builder: (BuildContext context, _) {
                return MaterialApp(
                  title: 'SabziMate',
                  debugShowCheckedModeBanner: false,
                  theme: AppTheme.light,
                  darkTheme: AppTheme.dark,
                  themeMode: themeController.mode,
                  home: home ?? const AuthGate(),
                  onGenerateRoute: AppRouter.onGenerateRoute,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
