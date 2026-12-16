import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/app_scope.dart';
import '../../core/services/lang_controller.dart';
import '../../shared/widgets/voice_sheet.dart';
import '../expenses/expenses_screen.dart';
import '../khata/entry_dialogs.dart';
import '../khata/khata_tab.dart';
import '../people/people_tab.dart';
import '../purchases/purchases_screen.dart';
import '../reports/reports_tab.dart';
import '../stock/stock_screen.dart';
import 'dashboard_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  void _go(int i) => setState(() => _index = i);

  Future<void> _handleVoice(BuildContext context) async {
    final intent = await VoiceSheet.show(context);
    if (intent == null || !intent.isKnown || !context.mounted) return;
    final store = StoreScope.of(context);
    switch (intent.action) {
      case 'addSale': await showAddSaleDialog(context, store, voiceIntent: intent);
      case 'addUdhar': await showAddUdharDialog(context, store, voiceIntent: intent);
      case 'addPayment': await showReceivePaymentDialog(context, store, voiceIntent: intent);
      case 'addWaste': await showRecordWasteDialog(context, store, voiceIntent: intent);
      case 'addCustomer': await showAddCustomerDialog(context, store);
      case 'addExpense': await showExpenseDialog(context, store, voiceIntent: intent);
      case 'addPurchase': await showPurchaseDialog(context, store, voiceIntent: intent);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget body = switch (_index) {
      0 => DashboardTab(onGo: _go),
      1 => const KhataTab(),
      2 => const PeopleTab(),
      3 => const StockScreen(embedded: true),
      4 => const ReportsTab(),
      _ => DashboardTab(onGo: _go),
    };
    final destinations = [
      (Icons.home_outlined, Icons.home_rounded, tr(context, 'Home', separator: '\n')),
      (Icons.receipt_long_outlined, Icons.receipt_long_rounded, tr(context, 'Khata', separator: '\n')),
      (Icons.people_outline_rounded, Icons.people_rounded, tr(context, 'People', separator: '\n')),
      (Icons.inventory_2_outlined, Icons.inventory_2_rounded, tr(context, 'Stock', separator: '\n')),
      (Icons.bar_chart_outlined, Icons.bar_chart_rounded, tr(context, 'Reports', separator: '\n')),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return PopScope(
      // Back returns to the dashboard before leaving the app.
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(0);
      },
      child: Scaffold(
        body: SafeArea(
          child: wide
              ? Row(children: [
                  NavigationRail(
                    selectedIndex: _index,
                    onDestinationSelected: _go,
                    labelType: NavigationRailLabelType.all,
                    destinations: [
                      for (final (icon, selected, label) in destinations)
                        NavigationRailDestination(icon: Icon(icon), selectedIcon: Icon(selected), label: Text(label, textAlign: TextAlign.center)),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: body),
                ])
              : body,
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _handleVoice(context),
          backgroundColor: AppColors.primary,
          tooltip: tr(context, 'Voice Command'),
          child: const Icon(Icons.mic_rounded, color: Colors.white, size: 26),
        ),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                height: LangScope.of(context).isBoth ? 92 : null,
                selectedIndex: _index,
                onDestinationSelected: _go,
                destinations: [
                  for (final (icon, selected, label) in destinations)
                    NavigationDestination(icon: Icon(icon), selectedIcon: Icon(selected), label: label),
                ],
              ),
      ),
    );
  }
}
