import 'dart:convert';

import 'package:url_launcher/url_launcher.dart';
import '../../core/services/voice_command_parser.dart';
import '../../shared/widgets/voice_sheet.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/models/customer.dart';
import '../../core/models/khata_entry.dart';
import '../../core/services/app_scope.dart';
import '../../core/services/lang_controller.dart';
import '../../core/services/khata_store.dart';
import '../../core/models/stock_item.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/photo_box.dart';
import '../management/management_screens.dart';
import '../reports/monthly_report_screen.dart';
import '../settings/settings_screen.dart';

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
      case 'addExpense': if (context.mounted) Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ExpensesScreen()));
      case 'addPurchase': if (context.mounted) Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PurchasesScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget body = switch (_index) {
      0 => DashboardTab(onGo: _go),
      1 => const KhataTab(),
      2 => const PeopleTab(),
      3 => const StockTab(),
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

class DashboardTab extends StatelessWidget {
  const DashboardTab({super.key, required this.onGo});
  final ValueChanged<int> onGo;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final alerts = AlertScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final profile = ProfileScope.of(context).profile;
    final String name = profile.name.isNotEmpty ? profile.name : tr(context, 'Trader');
    final todaySales = store.todaySales;
    final todayExpenses = store.todayExpenses;
    final todayProfit = todaySales - todayExpenses - store.todayWaste;
    final lowStock = StockScope.of(context).items.where((i) => i.quantity <= alerts.lowStockLimit).length;
    final title = TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: scheme.onSurface);
    const subtitle = TextStyle(fontSize: 13, color: Color(0xFF7A8780));

    return LayoutBuilder(builder: (ctx, constraints) {
      final cols = constraints.maxWidth > 700 ? 5 : 2;
      return Align(
        alignment: Alignment.topCenter,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

              // ── Header ───────────────────────────────────────────────────────
              Row(children: [
                InkWell(
                  onTap: () => _openSettings(context),
                  borderRadius: BorderRadius.circular(14),
                  child: PhotoBox(data: profile.shopLogo, size: 46, icon: Icons.storefront_rounded),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(profile.shopName.isNotEmpty ? profile.shopName : 'SabziMate', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: scheme.onSurface)),
                  Text(fmtDateShort(context, DateTime.now()), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF7A8780))),
                ])),
                const SizedBox(width: 8),
                const _NotifBell(),
                const SizedBox(width: 8),
                _HeaderButton(icon: Icons.settings_outlined, tooltip: 'Settings', onTap: () => _openSettings(context)),
              ]),
              const SizedBox(height: 16),
              Text(tr(context, 'Assalam o Alaikum, {name}', args: {'name': name}), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: scheme.onSurface, height: 1.4)),
              const TrText("Here is today's business summary", style: subtitle),
              const SizedBox(height: 14),
              _SearchBarButton(onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen()))),
              const SizedBox(height: 14),

              // ── Hero sales card ───────────────────────────────────────────────
              _HeroCard(sales: todaySales, profit: todayProfit, saleCount: store.todaySaleCount, onTap: () => onGo(1)),
              const SizedBox(height: 12),

              // ── 3 financial metrics ───────────────────────────────────────────
              IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(child: _MetricCard(icon: Icons.payments_rounded, bg: const Color(0xFFE8F5E9), iconColor: const Color(0xFF2E7D32), label: 'Cash received', value: fmtPkr(context, store.todayReceived))),
                const SizedBox(width: 10),
                Expanded(child: _MetricCard(icon: Icons.receipt_long_rounded, bg: const Color(0xFFFFF1E8), iconColor: const Color(0xFFE07A2F), label: 'Udhar given', value: fmtPkr(context, store.todayUdhar))),
                const SizedBox(width: 10),
                Expanded(child: _MetricCard(icon: Icons.account_balance_wallet_rounded, bg: const Color(0xFFF3F0FF), iconColor: const Color(0xFF7C3AED), label: "Today's expenses", value: fmtPkr(context, todayExpenses))),
              ])),
              const SizedBox(height: 10),

              // ── Status chips ──────────────────────────────────────────────────
              Wrap(spacing: 8, runSpacing: 8, children: [
                _StatusChip(icon: Icons.people_rounded, label: tr(context, '{n} customers', args: {'n': store.totalCustomers}), color: AppColors.primary, onTap: () => onGo(2)),
                _StatusChip(icon: Icons.warning_amber_rounded, label: lowStock > 0 ? tr(context, '{n} low stock', args: {'n': lowStock}) : tr(context, 'Stock OK'), color: lowStock > 0 ? const Color(0xFFE07A2F) : AppColors.primary, onTap: () => onGo(3)),
                _StatusChip(icon: Icons.pending_actions_rounded, label: tr(context, '{n} pending', args: {'n': store.customersWithUdhar}), color: store.customersWithUdhar > 0 ? const Color(0xFFE07A2F) : AppColors.primary, onTap: () => onGo(1)),
              ]),
              const SizedBox(height: 16),

              // ── Outstanding udhar banner ──────────────────────────────────────
              if (store.totalUdhar > 0) ...[
                _UdharBanner(amount: store.totalUdhar, count: store.customersWithUdhar, onTap: () => onGo(1)),
                const SizedBox(height: 16),
              ],

              // ── Quick actions grid ────────────────────────────────────────────
              TrText('Quick actions', style: title),
              const TrText('Get things done in one tap', style: subtitle),
              const SizedBox(height: 10),
              _QuickActionsGrid(cols: cols, store: store, onGo: onGo),
              const SizedBox(height: 20),

              // ── 7-day chart ───────────────────────────────────────────────────
              _SurfaceCard(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                TrText('Last 7 Days — Sales', style: title.copyWith(fontSize: 15)),
                const TrText('Daily sales chart', style: subtitle),
                const SizedBox(height: 14),
                SizedBox(height: 120, child: _SalesChart(data: ReportsTab._last7DaysSales(store))),
              ]))),
              const SizedBox(height: 16),

              // ── Recent activity ───────────────────────────────────────────────
              Row(children: [
                Expanded(child: TrText('Recent activity', style: title)),
                TextButton(onPressed: () => onGo(1), child: const TrText('See all', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700))),
              ]),
              const SizedBox(height: 8),
              Builder(builder: (ctx) {
                final recent = store.entries.take(5).toList();
                if (recent.isEmpty) {
                  return const _SurfaceCard(child: Padding(padding: EdgeInsets.all(24), child: Center(child: _EmptyState(icon: Icons.history_rounded, title: 'Nothing here yet', subtitle: "Today's sales, udhar and waste will appear here."))));
                }
                return _SurfaceCard(child: Column(children: [
                  for (int i = 0; i < recent.length; i++) ...[
                    _ActivityTile(entry: recent[i], customerName: store.customerById(recent[i].customerId)?.name ?? tr(context, 'Unknown')),
                    if (i < recent.length - 1) const Divider(height: 1, indent: 16, endIndent: 16),
                  ],
                ]));
              }),
            ]),
          ),
        ),
      );
    });
  }
}

void _openSettings(BuildContext context) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: scheme.outlineVariant)),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

// ── Dashboard helper widgets ──────────────────────────────────────────────────

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({required this.icon, required this.tooltip, required this.onTap});
  final IconData icon; final String tooltip; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(message: tr(context, tooltip), child: Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: scheme.outlineVariant)),
      child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(14), child: SizedBox(width: 46, height: 46, child: Icon(icon, color: scheme.onSurface.withValues(alpha: 0.7)))),
    ));
  }
}

class _SearchBarButton extends StatelessWidget {
  const _SearchBarButton({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: scheme.outlineVariant)),
      child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(16), child: const Padding(padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12), child: Row(children: [
        Icon(Icons.search_rounded, color: AppColors.primary, size: 20),
        SizedBox(width: 10),
        Expanded(child: TrText('Search customers, items, records', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: Color(0xFF7A8780)))),
      ]))),
    );
  }
}

class _NotifBell extends StatelessWidget {
  const _NotifBell();

  List<Widget> _alerts(BuildContext context) {
    final settings = AlertScope.of(context);
    final store = StoreScope.of(context);
    final low = StockScope.of(context).items.where((i) => i.quantity <= settings.lowStockLimit).toList();
    Widget tile(IconData icon, Color color, String title, String body) => ListTile(contentPadding: EdgeInsets.zero, leading: Icon(icon, color: color), title: TrText(title, style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text(body));
    return [
      if (settings.udhar && store.customersWithUdhar > 0)
        tile(Icons.pending_actions_rounded, const Color(0xFFE07A2F), 'Outstanding udhar', tr(context, '{n} customers owe {amount}', args: {'n': store.customersWithUdhar, 'amount': fmtPkr(context, store.totalUdhar)})),
      if (settings.lowStock && low.isNotEmpty)
        tile(Icons.inventory_2_outlined, const Color(0xFFE07A2F), 'Low stock', low.map((i) => '${i.name} (${fmtQty(i.quantity)} ${tr(context, i.unit)})').join(', ')),
      if (settings.noSales && store.todaySaleCount == 0)
        tile(Icons.info_outline_rounded, AppColors.primary, 'No sales today', tr(context, "Record today's sales")),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final count = _alerts(context).length;
    return Stack(clipBehavior: Clip.none, children: [
      _HeaderButton(icon: Icons.notifications_none_rounded, tooltip: 'Notifications', onTap: () => _show(context)),
      if (count > 0) PositionedDirectional(end: -4, top: -4, child: IgnorePointer(child: Container(
        width: 18, height: 18, alignment: Alignment.center,
        decoration: const BoxDecoration(color: Color(0xFFE07A2F), shape: BoxShape.circle),
        child: Text('$count', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
      ))),
    ]);
  }

  void _show(BuildContext context) {
    showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (ctx) {
      final alerts = _alerts(ctx);
      final enabled = AlertScope.of(ctx).enabled;
      return SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        TrText('Notifications', style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        ...alerts,
        if (alerts.isEmpty) ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.check_circle_outline_rounded, color: AppColors.primary),
          title: TrText(enabled ? 'All good' : 'Notifications are off'),
          subtitle: TrText(enabled ? 'No important alerts' : 'Turn them on in Settings'),
        ),
      ])));
    });
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.sales, required this.profit, required this.saleCount, required this.onTap});
  final double sales; final double profit; final int saleCount; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final profitPos = profit >= 0;
    final profitColor = profitPos ? const Color(0xFF86EFAC) : const Color(0xFFFCA5A5);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF16834A), Color(0xFF0D5C35)], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8))],
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 3, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Icon(Icons.store_rounded, color: Colors.white.withValues(alpha: 0.8), size: 14), const SizedBox(width: 6), Flexible(child: TrText("Today's sales", style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13, fontWeight: FontWeight.w600)))]),
            const SizedBox(height: 8),
            FittedBox(fit: BoxFit.scaleDown, child: Text(fmtPkr(context, sales), style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900, height: 1.1))),
            const SizedBox(height: 10),
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(14)), child: Text(tr(context, '{n} entries  •  View khata', args: {'n': saleCount}), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600))),
          ])),
          const SizedBox(width: 16),
          Expanded(flex: 2, child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            TrText("Today's profit", textAlign: TextAlign.end, style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11)),
            const SizedBox(height: 4),
            FittedBox(fit: BoxFit.scaleDown, child: Text(fmtPkr(context, profit.abs()), style: TextStyle(color: profitColor, fontSize: 18, fontWeight: FontWeight.w800))),
            const SizedBox(height: 4),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(profitPos ? Icons.trending_up_rounded : Icons.trending_down_rounded, color: profitColor, size: 14),
              const SizedBox(width: 3),
              Flexible(child: TrText(profitPos ? 'Profit' : 'Loss', style: TextStyle(color: profitColor, fontSize: 11, fontWeight: FontWeight.w600))),
            ]),
          ])),
        ]),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.icon, required this.bg, required this.iconColor, required this.label, required this.value});
  final IconData icon; final Color bg; final Color iconColor; final String label; final String value;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: scheme.outlineVariant)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Container(width: 36, height: 36, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: iconColor, size: 18)),
        const SizedBox(height: 8),
        FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: scheme.onSurface))),
        const SizedBox(height: 2),
        TrText(label, stacked: true, style: const TextStyle(fontSize: 11.5, color: Color(0xFF7A8780))),
      ]),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.icon, required this.label, required this.color, required this.onTap});
  final IconData icon; final String label; final Color color; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10), border: Border.all(color: color.withValues(alpha: 0.2))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Flexible(child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color))),
        ]),
      ),
    );
  }
}

class _UdharBanner extends StatelessWidget {
  const _UdharBanner({required this.amount, required this.count, required this.onTap});
  final double amount; final int count; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(color: const Color(0xFFFFF8F1), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFF3DFC8))),
        child: Row(children: [
          Container(width: 44, height: 44, decoration: BoxDecoration(color: const Color(0xFFFFEFE0), borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFFE07A2F))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const TrText('Total outstanding udhar', style: TextStyle(fontSize: 12, color: Color(0xFF7A6A5A), fontWeight: FontWeight.w600)),
            FittedBox(fit: BoxFit.scaleDown, child: Text(fmtPkr(context, amount), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFFE07A2F)))),
            Text(tr(context, '{n} customers', args: {'n': count}), style: const TextStyle(fontSize: 12, color: Color(0xFF7A6A5A))),
          ])),
          const Icon(Icons.chevron_right_rounded, color: Color(0xFFE07A2F)),
        ]),
      ),
    );
  }
}

class _QuickActionsGrid extends StatelessWidget {
  const _QuickActionsGrid({required this.cols, required this.store, required this.onGo});
  final int cols; final KhataStore store; final ValueChanged<int> onGo;
  @override
  Widget build(BuildContext context) {
    void open(Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    const green = Color(0xFFEAF6EE);
    const orange = Color(0xFFFFF1E8);
    const purple = Color(0xFFF3F0FF);
    const blue = Color(0xFFE3F2FD);
    final actions = [
      _QA(icon: Icons.point_of_sale_rounded, bg: green, iconColor: AppColors.primary, title: 'Add Sale', onTap: () => showAddSaleDialog(context, store)),
      _QA(icon: Icons.request_quote_outlined, bg: orange, iconColor: const Color(0xFFE07A2F), title: 'Add Udhar', onTap: () => showAddUdharDialog(context, store)),
      _QA(icon: Icons.payments_outlined, bg: green, iconColor: AppColors.primary, title: 'Receive Payment', onTap: () => showReceivePaymentDialog(context, store)),
      _QA(icon: Icons.person_add_alt_1_rounded, bg: blue, iconColor: const Color(0xFF1565C0), title: 'New Customer', onTap: () => showAddCustomerDialog(context, store)),
      _QA(icon: Icons.inventory_2_rounded, bg: green, iconColor: AppColors.primary, title: 'Add Inventory', onTap: () => open(const StockScreen())),
      _QA(icon: Icons.shopping_bag_rounded, bg: purple, iconColor: const Color(0xFF7C3AED), title: 'Purchases', onTap: () => open(const PurchasesScreen())),
      _QA(icon: Icons.account_balance_wallet_outlined, bg: purple, iconColor: const Color(0xFF7C3AED), title: 'Expenses', onTap: () => open(const ExpensesScreen())),
      _QA(icon: Icons.delete_outline_rounded, bg: orange, iconColor: const Color(0xFFB85C2C), title: 'Record Waste', onTap: () => showRecordWasteDialog(context, store)),
      _QA(icon: Icons.price_change_outlined, bg: blue, iconColor: const Color(0xFF1565C0), title: 'Daily Prices', onTap: () => open(const DailyPricesScreen())),
      _QA(icon: Icons.bar_chart_rounded, bg: green, iconColor: AppColors.primary, title: 'View Reports', onTap: () => onGo(4)),
    ];
    return GridView.builder(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, mainAxisSpacing: 10, crossAxisSpacing: 10, mainAxisExtent: 70 + MediaQuery.textScalerOf(context).scale(40)),
      itemCount: actions.length,
      itemBuilder: (_, i) => _QACard(qa: actions[i]),
    );
  }
}

class _QA { const _QA({required this.icon, required this.bg, required this.iconColor, required this.title, required this.onTap}); final IconData icon; final Color bg; final Color iconColor; final String title; final VoidCallback onTap; }

class _QACard extends StatelessWidget {
  const _QACard({required this.qa});
  final _QA qa;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: scheme.outlineVariant)),
      child: InkWell(
        onTap: qa.onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Container(width: 40, height: 40, decoration: BoxDecoration(color: qa.bg, borderRadius: BorderRadius.circular(12)), child: Icon(qa.icon, color: qa.iconColor, size: 20)),
            TrText(qa.title, stacked: true, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, height: 1.4, fontWeight: FontWeight.w800, color: scheme.onSurface)),
          ]),
        ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.entry, required this.customerName, this.onTap});
  final KhataEntry entry; final String customerName; final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final bool isWaste = entry.isWaste;
    final bool isPayment = entry.isPayment;
    final bool isUdhar = entry.isSale && entry.udharAmount > 0;
    final Color amountColor = isWaste ? const Color(0xFFE07A2F) : (isUdhar ? const Color(0xFFE07A2F) : AppColors.primary);
    final String title = isWaste ? '${entry.itemName} · ${tr(context, 'Waste')}' : isPayment ? '$customerName · ${tr(context, 'Payment')}' : '$customerName · ${tr(context, isUdhar ? 'Udhar' : 'Sale')}';
    final String amount = isWaste ? fmtPkr(context, entry.totalAmount, sign: '-') : isPayment ? fmtPkr(context, entry.paidAmount, sign: '+') : isUdhar ? fmtPkr(context, entry.udharAmount) : fmtPkr(context, entry.totalAmount, sign: '+');
    final IconData icon = isWaste ? Icons.delete_outline_rounded : isPayment ? Icons.south_west_rounded : Icons.receipt_long_rounded;
    final Color iconBg = isWaste || isUdhar ? const Color(0xFFFFF1E8) : const Color(0xFFEAF6EE);
    final Color iconColor = isWaste || isUdhar ? const Color(0xFFE07A2F) : AppColors.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Container(width: 42, height: 42, decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: iconColor, size: 20)),
          const SizedBox(width: 12),
          Expanded(flex: 3, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            TrText(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Theme.of(context).colorScheme.onSurface)),
            const SizedBox(height: 3),
            Text(fmtDateTime(context, entry.date), style: const TextStyle(fontSize: 12, color: Color(0xFF7A8780))),
          ])),
          const SizedBox(width: 10),
          Expanded(flex: 2, child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerEnd, child: Text(amount, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: amountColor)))),
          if (onTap != null) ...[const SizedBox(width: 6), const Icon(Icons.edit_outlined, size: 15, color: Color(0xFFB0BDB8))],
        ]),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.title, required this.subtitle});
  final IconData icon; final String title; final String subtitle;
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Icon(icon, size: 42, color: AppColors.primary),
      const SizedBox(height: 10),
      TrText(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      TrText(subtitle, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
    ]);
  }
}
// ---------------- People ----------------
class PeopleTab extends StatefulWidget { const PeopleTab({super.key}); @override State<PeopleTab> createState() => _PeopleTabState(); }
class _PeopleTabState extends State<PeopleTab> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final list = store.customers.where((c) => '${c.name} ${c.phone}'.toLowerCase().contains(q.toLowerCase())).toList();
    return Padding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t(context, 'لوگ', 'People'), style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
          const SizedBox(height: 4),
          Text(t(context, 'کسٹمر اور ان کا ادھار بیلنس', 'Customers & their khata balances'), style: const TextStyle(color: Color(0xFF6B7A71))),
        ])),
        const SizedBox(width: 8),
        Flexible(child: FilledButton.icon(onPressed: () => showAddCustomerDialog(context, store), icon: const Icon(Icons.person_add_alt_1_rounded), label: Text(t(context, 'شامل کریں', 'Add')))),
      ]),
      const SizedBox(height: 16),
      TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hint: TrLabel('Search by name or phone')), onChanged: (v) => setState(() => q = v)),
      const SizedBox(height: 12),
      Expanded(child: list.isEmpty ? const SingleChildScrollView(child: _SurfaceCard(child: Padding(padding: EdgeInsets.all(24), child: _EmptyState(icon: Icons.people_outline_rounded, title: 'No customers found', subtitle: 'Add a customer to start tracking udhar and payments.')))) : ListView.separated(padding: const EdgeInsets.only(bottom: 84), itemCount: list.length, separatorBuilder: (context, index) => const SizedBox(height: 10), itemBuilder: (context, i) {
        final c = list[i]; final bal = store.balanceForCustomer(c.id);
        return _SurfaceCard(child: ListTile(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CustomerDetailScreen(customerId: c.id))),
          leading: _Avatar(name: c.name, photoData: c.photoData),
          title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(c.phone.isEmpty ? tr(context, 'No phone') : ltr(c.phone)),
          trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(fmtPkr(context, bal.abs()), style: TextStyle(fontWeight: FontWeight.w800, color: bal > 0 ? const Color(0xFFE07A2F) : bal < 0 ? const Color(0xFF7C3AED) : AppColors.primary)),
            TrText(bal > 0 ? 'Udhar' : bal < 0 ? 'Overpaid' : 'Clear', style: TextStyle(fontSize: 11, color: bal > 0 ? const Color(0xFFE07A2F) : bal < 0 ? const Color(0xFF7C3AED) : AppColors.primary)),
          ]),
        ));
      })),
    ]));
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, this.radius = 20, this.photoData});
  final String name; final double radius; final String? photoData;
  @override
  Widget build(BuildContext context) {
    final String initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'S';
    ImageProvider? img;
    if (photoData != null && photoData!.isNotEmpty) { try { img = MemoryImage(base64Decode(photoData!)); } catch (_) {} }
    return CircleAvatar(radius: radius, backgroundColor: AppColors.lightGreen, backgroundImage: img, child: img == null ? Text(initial, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)) : null);
  }
}

// ---------------- Khata ----------------
class KhataTab extends StatefulWidget {
  const KhataTab({super.key});
  @override
  State<KhataTab> createState() => _KhataTabState();
}

class _KhataTabState extends State<KhataTab> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final all = store.entries;
    final entries = _query.trim().isEmpty
        ? all
        : all.where((e) {
            final customerName = store.customerById(e.customerId)?.name ?? '';
            final q = _query.toLowerCase();
            return e.itemName.toLowerCase().contains(q) ||
                customerName.toLowerCase().contains(q) ||
                e.note.toLowerCase().contains(q);
          }).toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t(context, 'کھاتہ', 'Khata'), style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
              const SizedBox(height: 4),
              Text(t(context, 'فروخت، ادھار اور ادائیگی کی تاریخ', 'Sales, udhar and payments history'), style: const TextStyle(color: Color(0xFF6B7A71))),
            ])),
            const SizedBox(width: 8),
            Flexible(child: FilledButton.icon(onPressed: () => showAddSaleDialog(context, store), icon: const Icon(Icons.add_rounded), label: Text(t(context, 'فروخت شامل کریں', 'Add Sale')))),
          ]),
          const SizedBox(height: 16),
          TextField(
            decoration: InputDecoration(prefixIcon: const Icon(Icons.search_rounded), hintText: t(context, 'تلاش کریں...', 'Search entries...')),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: entries.isEmpty
                ? const SingleChildScrollView(child: _SurfaceCard(child: Padding(padding: EdgeInsets.all(24), child: _EmptyState(icon: Icons.receipt_long_outlined, title: 'No khata entries', subtitle: 'Add a sale, udhar or payment to start your records.'))))
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 84),
                    itemCount: entries.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final e = entries[i];
                      final customerName = store.customerById(e.customerId)?.name ?? tr(context, e.isWaste ? 'Waste record' : 'Unknown');
                      return Dismissible(
                        key: ValueKey(e.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: AlignmentDirectional.centerEnd,
                          padding: const EdgeInsetsDirectional.only(end: 20),
                          decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(20)),
                          child: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                        ),
                        confirmDismiss: (_) => confirmDialog(context, 'Delete entry?', 'This will permanently remove this record.'),
                        onDismissed: (_) => store.deleteEntry(e.id),
                        child: _SurfaceCard(child: _ActivityTile(entry: e, customerName: customerName, onTap: () => showEditEntryDialog(context, store, e))),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ---------------- Stock ----------------
class StockTab extends StatelessWidget {
  const StockTab({super.key});
  @override
  Widget build(BuildContext context) => const StockScreen(embedded: true);
}

class StockScreen extends StatefulWidget {
  const StockScreen({super.key, this.embedded = false});
  final bool embedded;
  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  Future<void> _addOrEdit([StockItem? item]) async {
    final stock = StockScope.of(context);
    final name = TextEditingController(text: item?.name ?? '');
    final qty = TextEditingController(text: item == null ? '' : item.quantity.toString());
    String unit = item?.unit ?? 'kg';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setD) => AlertDialog(
          title: TrText(item == null ? 'Add Inventory' : 'Edit Item'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: const InputDecoration(label: TrLabel('Item name *'))),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: qty,
                    decoration: const InputDecoration(label: TrLabel('Quantity')),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    isExpanded: true, 
                    initialValue: unit,
                    decoration: const InputDecoration(label: TrLabel('Unit')),
                    items: const ['kg', 'g', 'man', 'dozen', 'piece', 'bundle']
                        .map((u) => DropdownMenuItem(value: u, child: TrText(u)))
                        .toList(),
                    onChanged: (v) => setD(() => unit = v ?? unit),
                  ),
                ),
              ]),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const TrText('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: TrText(item == null ? 'Add' : 'Save')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final q = double.tryParse(qty.text.trim()) ?? 0;
    if (name.text.trim().isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: TrText('Item name is required.')));
      return;
    }
    if (item == null) {
      await stock.add(name: name.text.trim(), quantity: q, unit: unit);
    } else {
      await stock.update(item.copyWith(name: name.text.trim(), quantity: q, unit: unit));
    }
  }

  @override
  Widget build(BuildContext context) {
    final stock = StockScope.of(context);
    final items = stock.items;
    final body = Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t(context, 'سٹاک', 'Stock'), style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
              const SizedBox(height: 4),
              Text(t(context, 'سبزیوں کا ریکارڈ رکھیں', 'Track your vegetable inventory'), style: const TextStyle(color: Color(0xFF6B7A71))),
            ])),
            const SizedBox(width: 8),
            Flexible(child: FilledButton.icon(onPressed: _addOrEdit, icon: const Icon(Icons.add_rounded), label: Text(t(context, 'شامل کریں', 'Add')))),
          ]),
          const SizedBox(height: 16),
          Expanded(
            child: items.isEmpty
                ? const SingleChildScrollView(child: _SurfaceCard(child: Padding(padding: EdgeInsets.all(24), child: _EmptyState(icon: Icons.inventory_2_outlined, title: 'No stock items', subtitle: 'Add inventory items to keep track of your stock.'))))
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 84),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final item = items[i];
                      return Dismissible(
                        key: ValueKey(item.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: AlignmentDirectional.centerEnd,
                          padding: const EdgeInsetsDirectional.only(end: 20),
                          decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(20)),
                          child: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                        ),
                        confirmDismiss: (_) => confirmDialog(context, 'Delete {name}?', 'This will remove the stock item permanently.', args: {'name': item.name}),
                        onDismissed: (_) => stock.delete(item.id),
                        child: _SurfaceCard(
                          child: ListTile(
                            leading: Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFFEAF6EE), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.inventory_2_outlined, color: AppColors.primary)),
                            title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text('${fmtQty(item.quantity)} ${tr(context, item.unit)}'),
                            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                              IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _addOrEdit(item)),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                                onPressed: () async {
                                  final ok = await confirmDialog(context, 'Delete {name}?', 'This will remove the stock item permanently.', args: {'name': item.name});
                                  if (ok == true) stock.delete(item.id);
                                },
                              ),
                            ]),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
    if (widget.embedded) return body;
    return Scaffold(appBar: AppBar(title: const TrText('Add Inventory')), body: SafeArea(child: body));
  }
}

class CustomerDetailScreen extends StatelessWidget {
  const CustomerDetailScreen({super.key, required this.customerId});
  final String customerId;
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final c = store.customerById(customerId);
    if (c == null) return const Scaffold(body: Center(child: TrText('Customer not found')));
    final entries = store.entriesForCustomer(customerId);
    final bal = store.balanceForCustomer(customerId);
    return Scaffold(
      appBar: AppBar(title: Text(c.name), actions: [
        IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => showAddCustomerDialog(context, store, existing: c)),
        IconButton(icon: const Icon(Icons.delete_outline_rounded), onPressed: () async {
          final ok = await confirmDialog(context, 'Delete customer?', 'This will remove the customer and all khata records.');
          if (ok == true) { await store.deleteCustomer(c.id); if (context.mounted) Navigator.pop(context); }
        }),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        _SurfaceCard(child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
          _Avatar(name: c.name, photoData: c.photoData, radius: 28),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(c.name, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            if (c.phone.isNotEmpty) Text(ltr(c.phone)),
            if (c.address.isNotEmpty) Text(c.address),
          ])),
          Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            TrText(bal > 0 ? 'Owes you' : bal < 0 ? 'Overpaid' : 'Settled', style: const TextStyle(fontSize: 12, color: Color(0xFF6B7A71))),
            Text(fmtPkr(context, bal.abs()), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: bal > 0 ? const Color(0xFFE07A2F) : bal < 0 ? const Color(0xFF7C3AED) : AppColors.primary)),
          ]))),
        ]))),
        const SizedBox(height: 14),
        Wrap(spacing: 10, runSpacing: 10, children: [
          FilledButton.icon(onPressed: () => showAddSaleDialog(context, store, presetCustomerId: c.id), icon: const Icon(Icons.add), label: const TrText('Add Sale')),
          OutlinedButton.icon(onPressed: () => showReceivePaymentDialog(context, store, presetCustomerId: c.id), icon: const Icon(Icons.payments_outlined), label: const TrText('Receive Payment')),
          if (c.phone.isNotEmpty) OutlinedButton.icon(onPressed: () => _launchWhatsApp(context, c.name, c.phone, bal), icon: const Icon(Icons.message_outlined), label: const TrText('Send on WhatsApp')),
        ]),
        const SizedBox(height: 18),
        TrText('Khata History', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        if (entries.isEmpty) const _SurfaceCard(child: Padding(padding: EdgeInsets.all(24), child: _EmptyState(icon: Icons.menu_book_outlined, title: 'No records yet', subtitle: 'Add a sale or payment for this customer.')))
        else ...entries.map((e) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Dismissible(
            key: ValueKey(e.id),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: AlignmentDirectional.centerEnd,
              padding: const EdgeInsetsDirectional.only(end: 20),
              decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(20)),
              child: const Icon(Icons.delete_outline_rounded, color: Colors.red),
            ),
            confirmDismiss: (_) => confirmDialog(context, 'Delete entry?', 'This will permanently remove this record.'),
            onDismissed: (_) => store.deleteEntry(e.id),
            child: _SurfaceCard(child: _ActivityTile(entry: e, customerName: c.name, onTap: () => showEditEntryDialog(context, store, e))),
          ),
        )),
      ]),
    );
  }
}

// ---------------- Reports ----------------
class ReportsTab extends StatelessWidget {
  const ReportsTab({super.key});
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final now = DateTime.now();
    final today = _rangeSum(store, DateTime(now.year, now.month, now.day), DateTime(now.year, now.month, now.day, 23, 59, 59));
    final weekStart = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
    final week = _rangeSum(store, weekStart, DateTime(now.year, now.month, now.day, 23, 59, 59));
    final monthStart = DateTime(now.year, now.month, 1);
    final month = _rangeSum(store, monthStart, DateTime(now.year, now.month, now.day, 23, 59, 59));
    final double totalWaste = store.entries.where((e) => e.isWaste).fold(0.0, (s, e) => s + e.totalAmount);
    final double totalPurchases = store.purchases.fold(0.0, (s, p) => s + p.totalAmount);
    final double netProfit = store.totalSales - totalPurchases - store.totalExpenses - totalWaste;
    return ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 100), children: [
      Text(t(context, 'رپورٹ', 'Reports'), style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
      const SizedBox(height: 4),
      Text(t(context, 'کاروبار کا مکمل جائزہ', 'Quick summary of your business'), style: const TextStyle(color: Color(0xFF6B7A71))),
      const SizedBox(height: 16),
      _ReportCard(title: 'Today', subtitle: fmtDateShort(context, now), sales: today.$1, received: today.$2, udhar: today.$3, waste: today.$4),
      const SizedBox(height: 12),
      _ReportCard(title: 'This Week', subtitle: '${fmtDateShort(context, weekStart)} - ${fmtDateShort(context, now)}', sales: week.$1, received: week.$2, udhar: week.$3, waste: week.$4),
      const SizedBox(height: 12),
      _ReportCard(title: 'This Month', subtitle: fmtMonth(context, now), sales: month.$1, received: month.$2, udhar: month.$3, waste: month.$4),
      const SizedBox(height: 12),
      _SurfaceCard(child: ListTile(key: const Key('monthlyReport'), leading: const Icon(Icons.assessment_outlined, color: AppColors.primary), title: const TrText('Monthly report', style: TextStyle(fontWeight: FontWeight.w700)), subtitle: const TrText('Sales, expenses, and profit or loss'), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MonthlyReportScreen())))),
      const SizedBox(height: 12),
      _SurfaceCard(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TrText('Last 7 Days — Sales', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
        const SizedBox(height: 2),
        const TrText('Daily sales chart', style: TextStyle(fontSize: 12.5, color: Color(0xFF7A8780))),
        const SizedBox(height: 16),
        SizedBox(height: 120, child: _SalesChart(data: _last7DaysSales(store))),
      ]))),
      const SizedBox(height: 16),
      _SurfaceCard(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TrText('Overall', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
        const SizedBox(height: 12),
        _row(context, 'Total sales', fmtPkr(context, store.totalSales)),
        _row(context, 'Total received', fmtPkr(context, store.totalReceived)),
        _row(context, 'Outstanding udhar', fmtPkr(context, store.totalUdhar), valueColor: const Color(0xFFE07A2F)),
        _row(context, 'Total purchases', fmtPkr(context, totalPurchases), valueColor: const Color(0xFFE07A2F)),
        _row(context, 'Total expenses', fmtPkr(context, store.totalExpenses), valueColor: const Color(0xFFE07A2F)),
        _row(context, 'Total waste cost', fmtPkr(context, totalWaste), valueColor: const Color(0xFFE07A2F)),
        _row(context, 'Total customers', '${store.totalCustomers}'),
        const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider()),
        _row(context, 'Est. Net Profit', fmtPkr(context, netProfit), valueColor: netProfit >= 0 ? AppColors.primary : const Color(0xFFD32F2F)),
      ]))),
      const SizedBox(height: 16),
      _SurfaceCard(child: ListTile(leading: const Icon(Icons.settings_outlined, color: AppColors.primary), title: const TrText('Profile & settings', style: TextStyle(fontWeight: FontWeight.w700)), subtitle: const TrText('Language, shop, profile, backup'), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())))),
    ]);
  }

  static List<(String, double)> _last7DaysSales(KhataStore store) {
    final now = DateTime.now();
    return List.generate(7, (i) {
      final day = DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - i));
      final label = '${day.day}/${day.month}';
      final total = store.entries.where((e) => e.isSale && e.date.year == day.year && e.date.month == day.month && e.date.day == day.day).fold(0.0, (s, e) => s + e.totalAmount);
      return (label, total);
    });
  }

  static (double, double, double, double) _rangeSum(KhataStore store, DateTime from, DateTime to) {
    final inRange = store.entries.where((e) => !e.date.isBefore(from) && !e.date.isAfter(to));
    final sales = inRange.where((e) => e.isSale).fold(0.0, (s, e) => s + e.totalAmount);
    final received = inRange.fold(0.0, (s, e) => s + e.paidAmount);
    final udhar = inRange.where((e) => e.isSale).fold(0.0, (s, e) => s + e.udharAmount);
    final waste = inRange.where((e) => e.isWaste).fold(0.0, (s, e) => s + e.totalAmount);
    return (sales, received, udhar, waste);
  }

  static Widget _row(BuildContext context, String k, String v, {Color? valueColor}) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [Expanded(child: TrText(k, style: const TextStyle(color: Color(0xFF5E6E66)))), Text(v, style: TextStyle(fontWeight: FontWeight.w800, color: valueColor ?? Theme.of(context).colorScheme.onSurface))]));
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.title, required this.subtitle, required this.sales, required this.received, required this.udhar, required this.waste});
  final String title; final String subtitle; final double sales; final double received; final double udhar; final double waste;
  @override
  Widget build(BuildContext context) {
    Widget metric(String label, String value, Color color) => Expanded(child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [TrText(label, style: const TextStyle(fontSize: 12, color: Color(0xFF6B7A71))), const SizedBox(height: 6), Text(value, style: TextStyle(fontWeight: FontWeight.w800, color: color, fontSize: 13))])));
    return _SurfaceCard(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      TrText(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
      const SizedBox(height: 2),
      TrText(subtitle, style: const TextStyle(fontSize: 12.5, color: Color(0xFF7A8780))),
      const SizedBox(height: 14),
      Row(children: [metric('Sales', fmtPkr(context, sales), AppColors.primary), const SizedBox(width: 10), metric('Received', fmtPkr(context, received), const Color(0xFF1E88A8))]),
      const SizedBox(height: 10),
      Row(children: [metric('Udhar', fmtPkr(context, udhar), const Color(0xFFE07A2F)), const SizedBox(width: 10), metric('Waste', fmtPkr(context, waste), const Color(0xFFB85C2C))]),
    ])));
  }
}

Future<bool?> confirmDialog(BuildContext context, String title, String message, {Map<String, Object> args = const {}}) {
  return showDialog<bool>(context: context, builder: (context) => AlertDialog(title: Text(tr(context, title, args: args)), content: Text(tr(context, message, args: args)), actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const TrText('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const TrText('Yes'))]));
}

Future<void> showAddCustomerDialog(BuildContext context, KhataStore store, {Customer? existing}) async {
  final name = TextEditingController(text: existing?.name ?? '');
  final phone = TextEditingController(text: existing?.phone ?? '');
  final address = TextEditingController(text: existing?.address ?? '');
  String? photo = existing?.photoData;
  final ok = await showDialog<bool>(context: context, builder: (context) => StatefulBuilder(builder: (context, setD) {
    Future<void> pick() async { final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 60, maxWidth: 512); if (x==null) return; final b = await x.readAsBytes(); setD(()=> photo = base64Encode(b)); }
    return AlertDialog(title: TrText(existing == null ? 'Add Customer' : 'Edit Customer'), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      GestureDetector(onTap: pick, child: CircleAvatar(radius: 32, backgroundColor: AppColors.lightGreen, backgroundImage: (photo!=null && photo!.isNotEmpty)?MemoryImage(base64Decode(photo!)):null, child: (photo==null||photo!.isEmpty)? const Icon(Icons.camera_alt_outlined, color: AppColors.primary):null)),
      const SizedBox(height: 12),
      TextField(controller: name, decoration: const InputDecoration(label: TrLabel('Customer name *'))),
      const SizedBox(height: 10),
      TextField(controller: phone, decoration: const InputDecoration(label: TrLabel('Phone')), keyboardType: TextInputType.phone, textDirection: TextDirection.ltr),
      const SizedBox(height: 10),
      TextField(controller: address, decoration: const InputDecoration(label: TrLabel('Address'))),
    ])), actions: [TextButton(onPressed: ()=>Navigator.pop(context,false), child: const TrText('Cancel')), FilledButton(onPressed: ()=>Navigator.pop(context,true), child: TrText(existing == null ? 'Add' : 'Save'))]);
  }));
  if (ok != true) return;
  if (name.text.trim().isEmpty) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: TrText('Customer name is required'))); return; }
  if (existing == null) { await store.addCustomer(name: name.text, phone: phone.text, address: address.text, photoData: photo); }
  else { await store.updateCustomer(existing.copyWith(name: name.text.trim(), phone: phone.text.trim(), address: address.text.trim(), photoData: photo)); }
}

Future<void> showAddSaleDialog(BuildContext context, KhataStore store, {String? presetCustomerId, VoiceIntent? voiceIntent}) async {
  if (store.customers.isEmpty) {
    final go = await confirmDialog(context, 'No customer yet', 'Add a customer first to record a sale. Add now?');
    if (go == true) { if (!context.mounted) return; await showAddCustomerDialog(context, store); }
    if (!context.mounted || store.customers.isEmpty) return;
  }
  final vItem = voiceIntent?.fields['item'] as String? ?? '';
  final vQty = (voiceIntent?.fields['qty'] as double?) ?? 0.0;
  final vRate = (voiceIntent?.fields['rate'] as double?) ?? 0.0;
  final vUnit = voiceIntent?.fields['unit'] as String? ?? 'kg';
  String customerId = presetCustomerId ?? store.customers.first.id;
  final item = TextEditingController(text: vItem);
  final qty = TextEditingController(text: vQty > 0 ? vQty.toStringAsFixed(0) : '1');
  final rate = TextEditingController(text: vRate > 0 ? vRate.toStringAsFixed(0) : '');
  final paid = TextEditingController(text: '0');
  final note = TextEditingController();
  String unit = vUnit.isNotEmpty ? vUnit : 'kg';
  PaymentStatus status = PaymentStatus.paid;
  DateTime date = DateTime.now();

  final ok = await showDialog<bool>(context: context, builder: (context) => StatefulBuilder(builder: (context, setD) {
    double total() { final q = double.tryParse(qty.text.trim()) ?? 0; final r = double.tryParse(rate.text.trim()) ?? 0; return q * r; }
    return AlertDialog(
      title: const TrText('Add Sale'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: DropdownButtonFormField<String>(isExpanded: true, initialValue: customerId, decoration: const InputDecoration(label: TrLabel('Customer')), items: store.customers.map((c) => DropdownMenuItem<String>(value: c.id, child: Text(c.name))).toList(), onChanged: (v) => setD(() => customerId = v ?? customerId))),
          IconButton(tooltip: 'Add customer', icon: const Icon(Icons.person_add_alt_1_rounded, color: AppColors.primary), onPressed: () async { final prev = store.customers.map((c) => c.id).toSet(); await showAddCustomerDialog(context, store); final added = store.customers.where((c) => !prev.contains(c.id)).toList(); if (added.isNotEmpty) setD(() => customerId = added.first.id); }),
        ]),
        const SizedBox(height: 10),
        TextField(controller: item, decoration: const InputDecoration(label: TrLabel('Item *')), onChanged: (_) => setD(() {})),
        if (store.prices.isNotEmpty) ...[
          const SizedBox(height: 6),
          SizedBox(height: 34, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: store.prices.length, separatorBuilder: (_, _) => const SizedBox(width: 6), itemBuilder: (_, i) { final p = store.prices[i]; final pName = p['itemName'] as String? ?? ''; return ActionChip(label: Text(pName, style: const TextStyle(fontSize: 12)), visualDensity: VisualDensity.compact, onPressed: () { item.text = pName; final r = (p['sellingPrice'] as num?)?.toDouble() ?? 0; if (r > 0) rate.text = r.toStringAsFixed(0); final u = p['unit'] as String?; if (u != null && u.isNotEmpty) unit = u; setD(() {}); }); })),
        ],
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TextField(controller: qty, decoration: const InputDecoration(label: TrLabel('Qty')), keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (_) => setD(() {}))),
          const SizedBox(width: 10),
          Expanded(child: DropdownButtonFormField<String>(isExpanded: true, initialValue: unit, decoration: const InputDecoration(label: TrLabel('Unit')), items: const ['kg','g','man','dozen','piece','bundle'].map((u) => DropdownMenuItem<String>(value: u, child: TrText(u))).toList(), onChanged: (v) => setD(() => unit = v ?? unit))),
        ]),
        const SizedBox(height: 10),
        TextField(controller: rate, decoration: const InputDecoration(label: TrLabel('Rate ({cur})')), keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (_) => setD(() {})),
        const SizedBox(height: 10),
        Align(alignment: AlignmentDirectional.centerStart, child: Text('${tr(context, 'Total')}: ${fmtPkr(context, total())}', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary))),
        const SizedBox(height: 10),
        DropdownButtonFormField<PaymentStatus>(isExpanded: true, initialValue: status, decoration: const InputDecoration(label: TrLabel('Payment')), items: PaymentStatus.values.map((s) => DropdownMenuItem<PaymentStatus>(value: s, child: TrText(s.label))).toList(), onChanged: (v) => setD(() => status = v ?? status)),
        if (status == PaymentStatus.partial) ...[
          const SizedBox(height: 10),
          TextField(controller: paid, decoration: const InputDecoration(label: TrLabel('Paid now ({cur})')), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
        ],
        const SizedBox(height: 10),
        TextField(controller: note, decoration: const InputDecoration(label: TrLabel('Note'))),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: () async { final picked = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2100)); if (picked == null) return; if (!context.mounted) return; final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(date)); setD(() => date = DateTime(picked.year, picked.month, picked.day, time?.hour ?? date.hour, time?.minute ?? date.minute)); }, icon: const Icon(Icons.calendar_today_outlined), label: Text(fmtDateTime(context, date))),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const TrText('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const TrText('Save'))],
    );
  }));
  if (ok != true) return;
  final q = double.tryParse(qty.text.trim()) ?? 0;
  final r = double.tryParse(rate.text.trim()) ?? 0;
  final p = double.tryParse(paid.text.trim()) ?? 0;
  if (item.text.trim().isEmpty || q <= 0 || r < 0) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: TrText('Enter valid item, quantity and rate.'))); return; }
  await store.addSale(customerId: customerId, itemName: item.text, quantity: q, unit: unit, rate: r, paidAmount: p, status: status, note: note.text, date: date);
}

Future<void> showAddUdharDialog(BuildContext context, KhataStore store, {String? presetCustomerId, VoiceIntent? voiceIntent}) async {
  if (store.customers.isEmpty) {
    final go = await confirmDialog(context, 'No customer yet', 'Add a customer first to record udhar. Add now?');
    if (go == true) { if (!context.mounted) return; await showAddCustomerDialog(context, store); }
    if (!context.mounted || store.customers.isEmpty) return;
  }
  final vAmount = (voiceIntent?.fields['amount'] as double?) ?? 0.0;
  String customerId = presetCustomerId ?? store.customers.first.id;
  final item = TextEditingController();
  final amount = TextEditingController(text: vAmount > 0 ? vAmount.toStringAsFixed(0) : '');
  final note = TextEditingController();
  DateTime date = DateTime.now();
  final ok = await showDialog<bool>(context: context, builder: (context) => StatefulBuilder(builder: (context, setD) => AlertDialog(
    title: const TrText('Add Udhar'),
    content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      DropdownButtonFormField<String>(isExpanded: true, initialValue: customerId, decoration: const InputDecoration(label: TrLabel('Customer')), items: store.customers.map((c) => DropdownMenuItem<String>(value: c.id, child: Text(c.name))).toList(), onChanged: (v) => setD(() => customerId = v ?? customerId)),
      const SizedBox(height: 10),
      TextField(controller: item, decoration: const InputDecoration(label: TrLabel('Item/reason'))),
      const SizedBox(height: 10),
      TextField(controller: amount, decoration: const InputDecoration(label: TrLabel('Amount ({cur}) *')), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
      const SizedBox(height: 10),
      TextField(controller: note, decoration: const InputDecoration(label: TrLabel('Note'))),
      const SizedBox(height: 10),
      OutlinedButton.icon(onPressed: () async { final picked = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2100)); if (picked == null) return; if (!context.mounted) return; final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(date)); setD(() => date = DateTime(picked.year, picked.month, picked.day, time?.hour ?? date.hour, time?.minute ?? date.minute)); }, icon: const Icon(Icons.calendar_today_outlined), label: Text(fmtDateTime(context, date))),
    ])),
    actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const TrText('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const TrText('Save'))],
  )));
  if (ok != true) return;
  final a = double.tryParse(amount.text.trim()) ?? 0;
  if (a <= 0) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: TrText('Enter a valid amount.'))); return; }
  await store.addUdhar(customerId: customerId, itemName: item.text, amount: a, note: note.text, date: date);
}

Future<void> showRecordWasteDialog(BuildContext context, KhataStore store, {VoiceIntent? voiceIntent}) async {
  final vItem = voiceIntent?.fields['item'] as String? ?? '';
  final vQty = (voiceIntent?.fields['qty'] as double?) ?? 0.0;
  final vAmount = (voiceIntent?.fields['amount'] as double?) ?? 0.0;
  final vUnit = voiceIntent?.fields['unit'] as String? ?? 'kg';
  final item = TextEditingController(text: vItem);
  final qty = TextEditingController(text: vQty > 0 ? vQty.toStringAsFixed(0) : '1');
  final amount = TextEditingController(text: vAmount > 0 ? vAmount.toStringAsFixed(0) : '');
  final note = TextEditingController();
  String unit = vUnit.isNotEmpty ? vUnit : 'kg';
  DateTime date = DateTime.now();
  final ok = await showDialog<bool>(context: context, builder: (context) => StatefulBuilder(builder: (context, setD) => AlertDialog(
    title: const TrText('Record Waste'),
    content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: item, decoration: const InputDecoration(label: TrLabel('Item *'))),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: TextField(controller: qty, decoration: const InputDecoration(label: TrLabel('Qty')), keyboardType: const TextInputType.numberWithOptions(decimal: true))),
        const SizedBox(width: 10),
        Expanded(child: DropdownButtonFormField<String>(isExpanded: true, initialValue: unit, decoration: const InputDecoration(label: TrLabel('Unit')), items: const ['kg','g','man','dozen','piece','bundle'].map((u) => DropdownMenuItem<String>(value: u, child: TrText(u))).toList(), onChanged: (v) => setD(() => unit = v ?? unit))),
      ]),
      const SizedBox(height: 10),
      TextField(controller: amount, decoration: const InputDecoration(label: TrLabel('Cost ({cur}) *')), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
      const SizedBox(height: 10),
      TextField(controller: note, decoration: const InputDecoration(label: TrLabel('Note'))),
      const SizedBox(height: 10),
      OutlinedButton.icon(onPressed: () async { final picked = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2100)); if (picked == null) return; if (!context.mounted) return; final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(date)); setD(() => date = DateTime(picked.year, picked.month, picked.day, time?.hour ?? date.hour, time?.minute ?? date.minute)); }, icon: const Icon(Icons.calendar_today_outlined), label: Text(fmtDateTime(context, date))),
    ])),
    actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const TrText('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const TrText('Save'))],
  )));
  if (ok != true) return;
  final q = double.tryParse(qty.text.trim()) ?? 0;
  final a = double.tryParse(amount.text.trim()) ?? 0;
  if (item.text.trim().isEmpty || a <= 0) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: TrText('Enter valid item and waste cost.'))); return; }
  await store.addWaste(itemName: item.text, quantity: q <= 0 ? 1 : q, unit: unit, amount: a, note: note.text, date: date);
}

Future<void> showReceivePaymentDialog(BuildContext context, KhataStore store, {String? presetCustomerId, VoiceIntent? voiceIntent}) async {
  if (store.customers.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: TrText('Add a customer first.'))); return; }
  final vAmount = (voiceIntent?.fields['amount'] as double?) ?? 0.0;
  String customerId = presetCustomerId ?? store.customers.first.id;
  final amount = TextEditingController(text: vAmount > 0 ? vAmount.toStringAsFixed(0) : '');
  final note = TextEditingController();
  DateTime date = DateTime.now();
  final ok = await showDialog<bool>(context: context, builder: (context) => StatefulBuilder(builder: (context, setD) => AlertDialog(
    title: const TrText('Receive Payment'),
    content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      DropdownButtonFormField<String>(isExpanded: true, initialValue: customerId, decoration: const InputDecoration(label: TrLabel('Customer')), items: store.customers.map((c) => DropdownMenuItem<String>(value: c.id, child: Text('${c.name} (${fmtPkr(context, store.balanceForCustomer(c.id))})'))).toList(), onChanged: (v) => setD(() => customerId = v ?? customerId)),
      const SizedBox(height: 10),
      TextField(controller: amount, decoration: const InputDecoration(label: TrLabel('Amount ({cur}) *')), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
      const SizedBox(height: 10),
      TextField(controller: note, decoration: const InputDecoration(label: TrLabel('Note'))),
      const SizedBox(height: 10),
      OutlinedButton.icon(onPressed: () async { final picked = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2100)); if (picked == null) return; if (!context.mounted) return; final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(date)); setD(() => date = DateTime(picked.year, picked.month, picked.day, time?.hour ?? date.hour, time?.minute ?? date.minute)); }, icon: const Icon(Icons.calendar_today_outlined), label: Text(fmtDateTime(context, date))),
    ])),
    actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const TrText('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const TrText('Save'))],
  )));
  if (ok != true) return;
  final a = double.tryParse(amount.text.trim()) ?? 0;
  if (a <= 0) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: TrText('Enter a valid amount.'))); return; }
  await store.addPayment(customerId: customerId, amount: a, note: note.text, date: date);
}

Future<void> _launchWhatsApp(BuildContext context, String name, String phone, double balance) async {
  String n = phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');
  if (n.startsWith('0')) n = '92${n.substring(1)}';
  if (!n.startsWith('+') && !n.startsWith('92')) n = '92$n';
  n = n.replaceAll('+', '');
  final text = Uri.encodeComponent('Assalam o Alaikum $name, aap ka SabziMate mein outstanding balance ${fmtPkr(context, balance)} hai. Meherbani karke payment karen. Shukriya!');
  final uri = Uri.parse('https://wa.me/$n?text=$text');
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: TrText('Could not open WhatsApp. Check phone number.')));
  }
}

Future<void> showEditEntryDialog(BuildContext context, KhataStore store, KhataEntry entry) async {
  if (entry.isPayment) {
    final amount = TextEditingController(text: entry.paidAmount.toStringAsFixed(0));
    final note = TextEditingController(text: entry.note);
    DateTime date = entry.date;
    final ok = await showDialog<bool>(context: context, builder: (context) => StatefulBuilder(builder: (context, setD) => AlertDialog(
      title: const TrText('Edit Payment'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: amount, decoration: const InputDecoration(label: TrLabel('Amount ({cur}) *')), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
        const SizedBox(height: 10),
        TextField(controller: note, decoration: const InputDecoration(label: TrLabel('Note (optional)'))),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: () async { final p = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2100)); if (p == null || !context.mounted) return; final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(date)); setD(() => date = DateTime(p.year, p.month, p.day, t?.hour ?? date.hour, t?.minute ?? date.minute)); }, icon: const Icon(Icons.calendar_today_outlined), label: Text(fmtDateTime(context, date))),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const TrText('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const TrText('Save'))],
    )));
    if (ok != true) return;
    final a = double.tryParse(amount.text.trim()) ?? 0;
    if (a <= 0) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: TrText('Enter a valid amount.'))); return; }
    await store.updateEntry(entry.copyWith(rate: a, totalAmount: a, paidAmount: a, note: note.text.trim(), date: date));
    return;
  }

  if (entry.isWaste) {
    final item = TextEditingController(text: entry.itemName);
    final qty = TextEditingController(text: entry.quantity.toStringAsFixed(entry.quantity % 1 == 0 ? 0 : 1));
    final amount = TextEditingController(text: entry.totalAmount.toStringAsFixed(0));
    final note = TextEditingController(text: entry.note);
    String unit = entry.unit;
    DateTime date = entry.date;
    final ok = await showDialog<bool>(context: context, builder: (context) => StatefulBuilder(builder: (context, setD) => AlertDialog(
      title: const TrText('Edit Waste Record'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: item, decoration: const InputDecoration(label: TrLabel('Item name *'))),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TextField(controller: qty, decoration: const InputDecoration(label: TrLabel('Quantity')), keyboardType: const TextInputType.numberWithOptions(decimal: true))),
          const SizedBox(width: 10),
          Expanded(child: DropdownButtonFormField<String>(isExpanded: true, initialValue: unit, decoration: const InputDecoration(label: TrLabel('Unit')), items: const ['kg','g','man','dozen','piece','bundle'].map((u) => DropdownMenuItem(value: u, child: TrText(u))).toList(), onChanged: (v) => setD(() => unit = v ?? unit))),
        ]),
        const SizedBox(height: 10),
        TextField(controller: amount, decoration: const InputDecoration(label: TrLabel('Waste cost ({cur}) *')), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
        const SizedBox(height: 10),
        TextField(controller: note, decoration: const InputDecoration(label: TrLabel('Note (optional)'))),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: () async { final p = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2100)); if (p == null || !context.mounted) return; final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(date)); setD(() => date = DateTime(p.year, p.month, p.day, t?.hour ?? date.hour, t?.minute ?? date.minute)); }, icon: const Icon(Icons.calendar_today_outlined), label: Text(fmtDateTime(context, date))),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const TrText('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const TrText('Save'))],
    )));
    if (ok != true) return;
    final q = double.tryParse(qty.text.trim()) ?? 0;
    final a = double.tryParse(amount.text.trim()) ?? 0;
    if (item.text.trim().isEmpty || a <= 0) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: TrText('Enter valid item and waste cost.'))); return; }
    await store.updateEntry(entry.copyWith(itemName: item.text.trim(), quantity: q > 0 ? q : 1, unit: unit, totalAmount: a, rate: q > 0 ? a / q : a, note: note.text.trim(), date: date));
    return;
  }

  // Sale / udhar edit
  final item = TextEditingController(text: entry.itemName);
  final qty = TextEditingController(text: entry.quantity.toStringAsFixed(entry.quantity % 1 == 0 ? 0 : 1));
  final rateCtrl = TextEditingController(text: entry.rate.toStringAsFixed(0));
  final paidCtrl = TextEditingController(text: entry.paidAmount.toStringAsFixed(0));
  final note = TextEditingController(text: entry.note);
  String unit = entry.unit == '-' ? 'kg' : entry.unit;
  PaymentStatus status = entry.status;
  DateTime date = entry.date;
  final ok = await showDialog<bool>(context: context, builder: (context) => StatefulBuilder(builder: (context, setD) {
    double total() { final q = double.tryParse(qty.text.trim()) ?? 0; final r = double.tryParse(rateCtrl.text.trim()) ?? 0; return q * r; }
    return AlertDialog(
      title: const TrText('Edit Entry'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: item, decoration: const InputDecoration(label: TrLabel('Item name *'))),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TextField(controller: qty, decoration: const InputDecoration(label: TrLabel('Quantity')), keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (_) => setD(() {}))),
          const SizedBox(width: 10),
          Expanded(child: DropdownButtonFormField<String>(isExpanded: true, initialValue: unit, decoration: const InputDecoration(label: TrLabel('Unit')), items: const ['kg','g','man','dozen','piece','bundle'].map((u) => DropdownMenuItem(value: u, child: TrText(u))).toList(), onChanged: (v) => setD(() => unit = v ?? unit))),
        ]),
        const SizedBox(height: 10),
        TextField(controller: rateCtrl, decoration: const InputDecoration(label: TrLabel('Rate ({cur})')), keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (_) => setD(() {})),
        const SizedBox(height: 8),
        Align(alignment: AlignmentDirectional.centerStart, child: Text('${tr(context, 'Total')}: ${fmtPkr(context, total())}', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary))),
        const SizedBox(height: 10),
        DropdownButtonFormField<PaymentStatus>(isExpanded: true, initialValue: status, decoration: const InputDecoration(label: TrLabel('Payment status')), items: PaymentStatus.values.map((s) => DropdownMenuItem(value: s, child: TrText(s.label))).toList(), onChanged: (v) => setD(() => status = v ?? status)),
        if (status == PaymentStatus.partial) ...[
          const SizedBox(height: 10),
          TextField(controller: paidCtrl, decoration: const InputDecoration(label: TrLabel('Amount received ({cur})')), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
        ],
        const SizedBox(height: 10),
        TextField(controller: note, decoration: const InputDecoration(label: TrLabel('Note (optional)'))),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: () async { final p = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2100)); if (p == null || !context.mounted) return; final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(date)); setD(() => date = DateTime(p.year, p.month, p.day, t?.hour ?? date.hour, t?.minute ?? date.minute)); }, icon: const Icon(Icons.calendar_today_outlined), label: Text(fmtDateTime(context, date))),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const TrText('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const TrText('Save'))],
    );
  }));
  if (ok != true) return;
  final q = double.tryParse(qty.text.trim()) ?? 0;
  final r = double.tryParse(rateCtrl.text.trim()) ?? 0;
  final p = double.tryParse(paidCtrl.text.trim()) ?? 0;
  if (item.text.trim().isEmpty) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: TrText('Enter a valid item name.'))); return; }
  final t = q * r;
  final paid = status == PaymentStatus.paid ? t : (status == PaymentStatus.udhar ? 0.0 : p.clamp(0.0, t));
  final actualStatus = paid >= t ? PaymentStatus.paid : (paid <= 0 ? PaymentStatus.udhar : PaymentStatus.partial);
  await store.updateEntry(entry.copyWith(itemName: item.text.trim(), quantity: q, unit: unit, rate: r, totalAmount: t, paidAmount: paid, status: actualStatus, note: note.text.trim(), date: date));
}

class _SalesChart extends StatelessWidget {
  const _SalesChart({required this.data});
  final List<(String, double)> data;

  @override
  Widget build(BuildContext context) {
    final maxVal = data.fold(0.0, (m, d) => d.$2 > m ? d.$2 : m);
    const barMaxH = 72.0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(data.length, (i) {
        final d = data[i];
        final isToday = i == data.length - 1;
        final barH = maxVal > 0 ? (d.$2 / maxVal * barMaxH) : 0.0;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              if (d.$2 > 0) Text(
                d.$2 >= 1000 ? '${(d.$2 / 1000).toStringAsFixed(1)}k' : '${d.$2.round()}',
                style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700, color: isToday ? AppColors.primary : const Color(0xFF7A8780)),
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Container(
                height: barH > 0 ? barH : 4,
                decoration: BoxDecoration(
                  color: isToday ? AppColors.primary : AppColors.primary.withValues(alpha: 0.3),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ),
              const SizedBox(height: 4),
              Text(d.$1, style: TextStyle(fontSize: 9, color: isToday ? AppColors.primary : const Color(0xFF7A8780), fontWeight: isToday ? FontWeight.w700 : FontWeight.w400)),
            ]),
          ),
        );
      }),
    );
  }
}






