import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/app_scope.dart';
import '../../core/services/khata_store.dart';
import '../../core/services/lang_controller.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/photo_box.dart';
import '../../shared/widgets/records_ui.dart';
import '../expenses/expenses_screen.dart';
import '../khata/entry_dialogs.dart';
import '../prices/daily_prices_screen.dart';
import '../purchases/purchases_screen.dart';
import '../search/search_screen.dart';
import '../settings/settings_screen.dart';
import '../stock/stock_screen.dart';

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
    // The same formula as the reports.
    final todayProfit = todaySales - store.todayPurchaseTotal - todayExpenses - store.todayWaste;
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
              SurfaceCard(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                TrText('Last 7 Days — Sales', style: title.copyWith(fontSize: 15)),
                const TrText('Daily sales chart', style: subtitle),
                const SizedBox(height: 14),
                SizedBox(height: 120, child: SalesChart(data: store.last7DaysSales)),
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
                  return const SurfaceCard(child: Padding(padding: EdgeInsets.all(24), child: Center(child: EmptyState(icon: Icons.history_rounded, title: 'Nothing here yet', subtitle: "Today's sales, udhar and waste will appear here."))));
                }
                return SurfaceCard(child: Column(children: [
                  for (int i = 0; i < recent.length; i++) ...[
                    ActivityTile(entry: recent[i], customerName: store.customerById(recent[i].customerId)?.name ?? tr(context, 'Unknown'), onTap: () => showEditEntryDialog(context, store, recent[i])),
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
