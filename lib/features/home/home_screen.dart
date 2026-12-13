import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/services/voice_command_parser.dart';
import '../../shared/widgets/voice_sheet.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_colors.dart';
import '../../core/models/customer.dart';
import '../../core/models/khata_entry.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/services/app_scope.dart';
import '../../core/services/app_settings.dart';
import '../../core/services/firebase_email_auth_service.dart';
import '../../core/services/lang_controller.dart';
import '../../core/services/khata_store.dart';
import '../../core/services/profile_store.dart';
import '../../core/models/stock_item.dart';
import '../management/management_screens.dart';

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
    return Scaffold(
      body: SafeArea(child: body),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _handleVoice(context),
        backgroundColor: AppColors.primary,
        tooltip: 'آواز سے کمانڈ',
        child: const Icon(Icons.mic_rounded, color: Colors.white, size: 26),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _go,
        destinations: <NavigationDestination>[
          NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home_rounded), label: t(context, 'ہوم', 'Home')),
          NavigationDestination(icon: const Icon(Icons.receipt_long_outlined), selectedIcon: const Icon(Icons.receipt_long_rounded), label: t(context, 'کھاتہ', 'Khata')),
          NavigationDestination(icon: const Icon(Icons.people_outline_rounded), selectedIcon: const Icon(Icons.people_rounded), label: t(context, 'لوگ', 'People')),
          NavigationDestination(icon: const Icon(Icons.inventory_2_outlined), selectedIcon: const Icon(Icons.inventory_2_rounded), label: t(context, 'سٹاک', 'Stock')),
          NavigationDestination(icon: const Icon(Icons.bar_chart_outlined), selectedIcon: const Icon(Icons.bar_chart_rounded), label: t(context, 'رپورٹ', 'Reports')),
        ],
      ),
    );
  }
}

String fmtDateShort(DateTime d) {
  const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
  const days = ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'];
  return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]} ${d.year}';
}
String fmtDateTime(DateTime d) {
  const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  final ampm = d.hour >= 12 ? 'PM' : 'AM';
  final now = DateTime.now();
  final sameDay = d.year == now.year && d.month == now.month && d.day == now.day;
  final day = sameDay ? 'Today' : '${d.day} ${months[d.month - 1]}';
  return '$day, $h:$m $ampm';
}
String fmtPkr(double v) {
  final int n = v.round();
  final String s = n.abs().toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    final int pos = s.length - i;
    buf.write(s[i]);
    if (pos > 1 && pos % 3 == 1 && i != s.length - 1) buf.write(',');
  }
  return 'PKR ${v < 0 ? '-' : ''}$buf';
}

class DashboardTab extends StatelessWidget {
  const DashboardTab({super.key, required this.onGo});
  final ValueChanged<int> onGo;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final stock = StockScope.of(context);
    final user = FirebaseAuth.instance.currentUser;
    final String name = (user?.displayName?.trim().isNotEmpty ?? false) ? user!.displayName!.trim() : 'تاجر';
    final now = DateTime.now();
    final todaySales = store.todaySales;
    final todayReceived = store.todayReceived;
    final todayUdhar = store.todayUdhar;
    final todayExpenses = store.todayExpenses;
    final todayWaste = store.todayWaste;
    final todayProfit = todaySales - todayExpenses - todayWaste;
    final lowStock = stock.items.where((i) => i.quantity > 0 && i.quantity <= 5).length;

    return LayoutBuilder(builder: (ctx, constraints) {
      final maxW = constraints.maxWidth > 980 ? 920.0 : constraints.maxWidth;
      final cols = constraints.maxWidth > 700 ? 4 : 2;
      return Align(
        alignment: Alignment.topCenter,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxW),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

              // ── Header ───────────────────────────────────────────────────────
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(fmtDateShort(now).toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8, color: Color(0xFF7A8780))),
                  const SizedBox(height: 4),
                  Text('السلام و علیکم، $name', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF202B25), height: 1.2)),
                  const SizedBox(height: 2),
                  const Text('آج کے کاروبار کا خلاصہ', style: TextStyle(fontSize: 13, color: Color(0xFF6B7A71))),
                ])),
                _NotifBell(store: store),
              ]),
              const SizedBox(height: 16),

              // ── Hero sales card ───────────────────────────────────────────────
              _HeroCard(sales: todaySales, profit: todayProfit, saleCount: store.todaySaleCount, onTap: () => onGo(1)),
              const SizedBox(height: 12),

              // ── 3 financial metrics ───────────────────────────────────────────
              Row(children: [
                Expanded(child: _MetricCard(icon: Icons.payments_rounded, bg: const Color(0xFFE8F5E9), iconColor: const Color(0xFF2E7D32), label: 'نقد وصول', value: fmtPkr(todayReceived))),
                const SizedBox(width: 10),
                Expanded(child: _MetricCard(icon: Icons.receipt_long_rounded, bg: const Color(0xFFFFF1E8), iconColor: const Color(0xFFE07A2F), label: 'ادھار دیا', value: fmtPkr(todayUdhar))),
                const SizedBox(width: 10),
                Expanded(child: _MetricCard(icon: Icons.account_balance_wallet_rounded, bg: const Color(0xFFF3F0FF), iconColor: const Color(0xFF7C3AED), label: 'آج خرچہ', value: fmtPkr(todayExpenses))),
              ]),
              const SizedBox(height: 10),

              // ── Status chips ──────────────────────────────────────────────────
              Row(children: [
                Expanded(child: _StatusChip(icon: Icons.people_rounded, label: '${store.totalCustomers} کسٹمر', color: AppColors.primary, onTap: () => onGo(2))),
                const SizedBox(width: 8),
                Expanded(child: _StatusChip(icon: Icons.warning_amber_rounded, label: lowStock > 0 ? '$lowStock کم سٹاک' : 'سٹاک ٹھیک', color: lowStock > 0 ? const Color(0xFFE07A2F) : AppColors.primary, onTap: () => onGo(3))),
                const SizedBox(width: 8),
                Expanded(child: _StatusChip(icon: Icons.pending_actions_rounded, label: '${store.customersWithUdhar} باقی', color: store.customersWithUdhar > 0 ? const Color(0xFFE07A2F) : AppColors.primary, onTap: () => onGo(1))),
              ]),
              const SizedBox(height: 16),

              // ── Outstanding udhar banner ──────────────────────────────────────
              if (store.totalUdhar > 0) ...[
                _UdharBanner(amount: store.totalUdhar, count: store.customersWithUdhar, onTap: () => onGo(1)),
                const SizedBox(height: 16),
              ],

              // ── Quick actions grid ────────────────────────────────────────────
              const Text('فوری اعمال', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF202B25))),
              const SizedBox(height: 2),
              const Text('ایک ٹچ میں کام کریں', style: TextStyle(fontSize: 13, color: Color(0xFF6B7A71))),
              const SizedBox(height: 10),
              _QuickActionsGrid(cols: cols, store: store, onGo: onGo),
              const SizedBox(height: 20),

              // ── 7-day chart ───────────────────────────────────────────────────
              _SurfaceCard(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('7 دن کی فروخت', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF202B25))),
                const SizedBox(height: 2),
                const Text('روزانہ فروخت کا چارٹ', style: TextStyle(fontSize: 12, color: Color(0xFF6B7A71))),
                const SizedBox(height: 14),
                SizedBox(height: 110, child: _SalesChart(data: ReportsTab._last7DaysSales(store))),
              ]))),
              const SizedBox(height: 16),

              // ── Recent activity ───────────────────────────────────────────────
              Row(children: [
                const Expanded(child: Text('حالیہ لین دین', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF202B25)))),
                TextButton(onPressed: () => onGo(1), child: const Text('سب دیکھیں', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700))),
              ]),
              const SizedBox(height: 8),
              Builder(builder: (ctx) {
                final recent = store.entries.take(5).toList();
                if (recent.isEmpty) {
                  return _SurfaceCard(child: const Padding(padding: EdgeInsets.all(24), child: _EmptyState(icon: Icons.history_rounded, title: 'ابھی تک کچھ نہیں', subtitle: 'آج کی فروخت، ادھار اور ویسٹ یہاں نظر آئیں گے۔')));
                }
                return _SurfaceCard(child: Column(children: [
                  for (int i = 0; i < recent.length; i++) ...[
                    _ActivityTile(entry: recent[i], customerName: store.customerById(recent[i].customerId)?.name ?? (recent[i].isWaste ? 'ویسٹ' : 'نامعلوم')),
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

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: scheme.outlineVariant), boxShadow: [BoxShadow(color: Color(isDark ? 0x00000000 : 0x06000000), blurRadius: 10, offset: const Offset(0, 3))]),
      child: child,
    );
  }
}

// ── New dashboard helper widgets ──────────────────────────────────────────────

class _NotifBell extends StatelessWidget {
  const _NotifBell({required this.store});
  final KhataStore store;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasAlerts = store.customersWithUdhar > 0;
    return Stack(clipBehavior: Clip.none, children: [
      Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: scheme.outlineVariant)),
        child: InkWell(onTap: () => _show(context), borderRadius: BorderRadius.circular(14), child: SizedBox(width: 46, height: 46, child: Icon(Icons.notifications_none_rounded, color: scheme.onSurface.withValues(alpha: 0.7)))),
      ),
      if (hasAlerts) Positioned(right: 8, top: 8, child: Container(width: 10, height: 10, decoration: const BoxDecoration(color: Color(0xFFE07A2F), shape: BoxShape.circle))),
    ]);
  }
  void _show(BuildContext context) {
    showModalBottomSheet<void>(context: context, builder: (ctx) => SafeArea(child: Padding(padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('اطلاعات', style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 12),
      if (store.customersWithUdhar == 0 && store.todaySales > 0) const ListTile(leading: Icon(Icons.check_circle_outline_rounded, color: AppColors.primary), title: Text('سب ٹھیک ہے'), subtitle: Text('کوئی اہم اطلاع نہیں')),
      if (store.customersWithUdhar > 0) ListTile(leading: const Icon(Icons.pending_actions_rounded, color: Color(0xFFE07A2F)), title: const Text('بقایا ادھار', style: TextStyle(fontWeight: FontWeight.w700)), subtitle: Text('${store.customersWithUdhar} کسٹمر نے ${fmtPkr(store.totalUdhar)} ادا نہیں کیا')),
      if (store.todaySales == 0) const ListTile(leading: Icon(Icons.info_outline_rounded, color: AppColors.primary), title: Text('آج کوئی فروخت نہیں', style: TextStyle(fontWeight: FontWeight.w700)), subtitle: Text('آج کی فروخت درج کریں')),
    ]))));
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.sales, required this.profit, required this.saleCount, required this.onTap});
  final double sales; final double profit; final int saleCount; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final profitPos = profit >= 0;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF16834A), Color(0xFF0D5C35)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8))],
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Icon(Icons.store_rounded, color: Colors.white.withValues(alpha: 0.8), size: 14), const SizedBox(width: 6), Text('آج کی فروخت', style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13, fontWeight: FontWeight.w600))]),
            const SizedBox(height: 8),
            Text(fmtPkr(sales), style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: -0.5, height: 1.0)),
            const SizedBox(height: 10),
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)), child: Text('$saleCount اندراج  •  کھاتہ دیکھیں ›', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600))),
          ])),
          const SizedBox(width: 16),
          Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
            Text('آج کا منافع', style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11)),
            const SizedBox(height: 4),
            Text(fmtPkr(profit.abs()), style: TextStyle(color: profitPos ? const Color(0xFF86EFAC) : const Color(0xFFFCA5A5), fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(profitPos ? Icons.trending_up_rounded : Icons.trending_down_rounded, color: profitPos ? const Color(0xFF86EFAC) : const Color(0xFFFCA5A5), size: 14),
              const SizedBox(width: 3),
              Text(profitPos ? 'فائدہ' : 'نقصان', style: TextStyle(color: profitPos ? const Color(0xFF86EFAC) : const Color(0xFFFCA5A5), fontSize: 11, fontWeight: FontWeight.w600)),
            ]),
          ]),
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
        Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: scheme.onSurface, letterSpacing: -0.3), maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 10.5, color: Color(0xFF7A8780))),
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
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10), border: Border.all(color: color.withValues(alpha: 0.2))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Flexible(child: Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color), overflow: TextOverflow.ellipsis)),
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
            const Text('کل بقایا ادھار', style: TextStyle(fontSize: 11, color: Color(0xFF7A6A5A), fontWeight: FontWeight.w600)),
            Text(fmtPkr(amount), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFFE07A2F), letterSpacing: -0.3)),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('$count کسٹمر', style: const TextStyle(fontSize: 11, color: Color(0xFF7A6A5A))),
            const Row(mainAxisSize: MainAxisSize.min, children: [Text('کھاتہ دیکھیں', style: TextStyle(fontSize: 11, color: Color(0xFFE07A2F), fontWeight: FontWeight.w700)), SizedBox(width: 3), Icon(Icons.arrow_forward_rounded, color: Color(0xFFE07A2F), size: 13)]),
          ]),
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
    final actions = [
      _QA(icon: Icons.point_of_sale_rounded, bg: const Color(0xFFEAF6EE), iconColor: AppColors.primary, titleUr: 'فروخت', titleEn: 'Add Sale', onTap: () => showAddSaleDialog(context, store)),
      _QA(icon: Icons.request_quote_outlined, bg: const Color(0xFFFFF1E8), iconColor: const Color(0xFFE07A2F), titleUr: 'ادھار', titleEn: 'Add Khata', onTap: () => showAddUdharDialog(context, store)),
      _QA(icon: Icons.person_add_alt_1_rounded, bg: const Color(0xFFE3F2FD), iconColor: const Color(0xFF1565C0), titleUr: 'کسٹمر', titleEn: 'New Customer', onTap: () => showAddCustomerDialog(context, store)),
      _QA(icon: Icons.inventory_2_rounded, bg: const Color(0xFFEAF6EE), iconColor: AppColors.primary, titleUr: 'سٹاک', titleEn: 'Add Inventory', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const StockScreen()))),
      _QA(icon: Icons.shopping_bag_rounded, bg: const Color(0xFFF3F0FF), iconColor: const Color(0xFF7C3AED), titleUr: 'خریداری', titleEn: 'Purchases', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PurchasesScreen()))),
      _QA(icon: Icons.delete_outline_rounded, bg: const Color(0xFFFFF1E8), iconColor: const Color(0xFFB85C2C), titleUr: 'ویسٹ', titleEn: 'Record Waste', onTap: () => showRecordWasteDialog(context, store)),
      _QA(icon: Icons.account_balance_wallet_outlined, bg: const Color(0xFFF3F0FF), iconColor: const Color(0xFF7C3AED), titleUr: 'خرچہ', titleEn: 'Add Expense', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ExpensesScreen()))),
      _QA(icon: Icons.bar_chart_rounded, bg: const Color(0xFFEAF6EE), iconColor: AppColors.primary, titleUr: 'رپورٹ', titleEn: 'View Reports', onTap: () => onGo(4)),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: cols == 4 ? 1.3 : 1.05),
      itemCount: actions.length,
      itemBuilder: (_, i) => _QACard(qa: actions[i]),
    );
  }
}

class _QA { const _QA({required this.icon, required this.bg, required this.iconColor, required this.titleUr, required this.titleEn, required this.onTap}); final IconData icon; final Color bg; final Color iconColor; final String titleUr; final String titleEn; final VoidCallback onTap; }

class _QACard extends StatelessWidget {
  const _QACard({required this.qa});
  final _QA qa;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: qa.onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: scheme.outlineVariant)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Container(width: 40, height: 40, decoration: BoxDecoration(color: qa.bg, borderRadius: BorderRadius.circular(12)), child: Icon(qa.icon, color: qa.iconColor, size: 20)),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(qa.titleUr, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF202B25))),
              Text(qa.titleEn, style: const TextStyle(fontSize: 10.5, color: Color(0xFF7A8780))),
            ]),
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
    final String title = isWaste ? '${entry.itemName} · Waste' : isPayment ? '$customerName · Payment' : '$customerName · ${isUdhar ? 'Udhar' : 'Sale'}';
    final String amount = isWaste ? '- ${fmtPkr(entry.totalAmount)}' : isPayment ? '+ ${fmtPkr(entry.paidAmount)}' : isUdhar ? fmtPkr(entry.udharAmount) : '+ ${fmtPkr(entry.totalAmount)}';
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
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Color(0xFF202B25))),
            const SizedBox(height: 3),
            Text(fmtDateTime(entry.date), style: const TextStyle(fontSize: 12, color: Color(0xFF7A8780))),
          ])),
          const SizedBox(width: 10),
          Text(amount, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: amountColor)),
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
      Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      Text(subtitle, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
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
          Text(t(context, 'لوگ', 'People'), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Color(0xFF202B25))),
          const SizedBox(height: 4),
          Text(t(context, 'کسٹمر اور ان کا ادھار بیلنس', 'Customers & their khata balances'), style: const TextStyle(color: Color(0xFF6B7A71))),
        ])),
        FilledButton.icon(onPressed: () => showAddCustomerDialog(context, store), icon: const Icon(Icons.person_add_alt_1_rounded), label: Text(t(context, 'شامل کریں', 'Add'))),
      ]),
      const SizedBox(height: 16),
      TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'Search by name or phone'), onChanged: (v) => setState(() => q = v)),
      const SizedBox(height: 12),
      Expanded(child: list.isEmpty ? const _SurfaceCard(child: Padding(padding: EdgeInsets.all(24), child: _EmptyState(icon: Icons.people_outline_rounded, title: 'No customers found', subtitle: 'Add a customer to start tracking udhar and payments.'))) : ListView.separated(itemCount: list.length, separatorBuilder: (context, index) => const SizedBox(height: 10), itemBuilder: (context, i) {
        final c = list[i]; final bal = store.balanceForCustomer(c.id);
        return _SurfaceCard(child: ListTile(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CustomerDetailScreen(customerId: c.id))),
          leading: _Avatar(name: c.name, photoData: c.photoData),
          title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(c.phone.isEmpty ? 'No phone' : c.phone),
          trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(fmtPkr(bal.abs()), style: TextStyle(fontWeight: FontWeight.w800, color: bal > 0 ? const Color(0xFFE07A2F) : bal < 0 ? const Color(0xFF7C3AED) : AppColors.primary)),
            Text(bal > 0 ? 'Udhar' : bal < 0 ? 'Overpaid' : 'Clear', style: TextStyle(fontSize: 11, color: bal > 0 ? const Color(0xFFE07A2F) : bal < 0 ? const Color(0xFF7C3AED) : AppColors.primary)),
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
              Text(t(context, 'کھاتہ', 'Khata'), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Color(0xFF202B25))),
              const SizedBox(height: 4),
              Text(t(context, 'فروخت، ادھار اور ادائیگی کی تاریخ', 'Sales, udhar and payments history'), style: const TextStyle(color: Color(0xFF6B7A71))),
            ])),
            FilledButton.icon(onPressed: () => showAddSaleDialog(context, store), icon: const Icon(Icons.add_rounded), label: Text(t(context, 'فروخت شامل کریں', 'Add Sale'))),
          ]),
          const SizedBox(height: 16),
          TextField(
            decoration: InputDecoration(prefixIcon: const Icon(Icons.search_rounded), hintText: t(context, 'تلاش کریں...', 'Search entries...')),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: entries.isEmpty
                ? const _SurfaceCard(child: Padding(padding: EdgeInsets.all(24), child: _EmptyState(icon: Icons.receipt_long_outlined, title: 'No khata entries', subtitle: 'Add a sale, udhar or payment to start your records.')))
                : ListView.separated(
                    itemCount: entries.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final e = entries[i];
                      final customerName = store.customerById(e.customerId)?.name ?? (e.isWaste ? 'Waste record' : 'Unknown');
                      return Dismissible(
                        key: ValueKey(e.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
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
          title: Text(item == null ? 'Add Inventory' : 'Edit Item'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Item name *')),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: qty,
                    decoration: const InputDecoration(labelText: 'Quantity'),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: unit,
                    decoration: const InputDecoration(labelText: 'Unit'),
                    items: const ['kg', 'g', 'man', 'dozen', 'piece', 'bundle']
                        .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                        .toList(),
                    onChanged: (v) => setD(() => unit = v ?? unit),
                  ),
                ),
              ]),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(item == null ? 'Add' : 'Save')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final q = double.tryParse(qty.text.trim()) ?? 0;
    if (name.text.trim().isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Item name is required.')));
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
              Text(t(context, 'سٹاک', 'Stock'), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Color(0xFF202B25))),
              const SizedBox(height: 4),
              Text(t(context, 'سبزیوں کا ریکارڈ رکھیں', 'Track your vegetable inventory'), style: const TextStyle(color: Color(0xFF6B7A71))),
            ])),
            FilledButton.icon(onPressed: _addOrEdit, icon: const Icon(Icons.add_rounded), label: Text(t(context, 'شامل کریں', 'Add'))),
          ]),
          const SizedBox(height: 16),
          Expanded(
            child: items.isEmpty
                ? const _SurfaceCard(child: Padding(padding: EdgeInsets.all(24), child: _EmptyState(icon: Icons.inventory_2_outlined, title: 'No stock items', subtitle: 'Add inventory items to keep track of your stock.')))
                : ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final item = items[i];
                      return Dismissible(
                        key: ValueKey(item.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(20)),
                          child: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                        ),
                        confirmDismiss: (_) => confirmDialog(context, 'Delete ${item.name}?', 'This will remove the stock item permanently.'),
                        onDismissed: (_) => stock.delete(item.id),
                        child: _SurfaceCard(
                          child: ListTile(
                            leading: Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFFEAF6EE), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.inventory_2_outlined, color: AppColors.primary)),
                            title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text('${item.quantity.toStringAsFixed(item.quantity % 1 == 0 ? 0 : 1)} ${item.unit}'),
                            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                              IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _addOrEdit(item)),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                                onPressed: () async {
                                  final ok = await confirmDialog(context, 'Delete ${item.name}?', 'This will remove the stock item permanently.');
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
    return Scaffold(appBar: AppBar(title: const Text('Add Inventory')), body: SafeArea(child: body));
  }
}

class CustomerDetailScreen extends StatelessWidget {
  const CustomerDetailScreen({super.key, required this.customerId});
  final String customerId;
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final c = store.customerById(customerId);
    if (c == null) return const Scaffold(body: Center(child: Text('Customer not found')));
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
            if (c.phone.isNotEmpty) Text(c.phone),
            if (c.address.isNotEmpty) Text(c.address),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(bal > 0 ? 'Owes you' : bal < 0 ? 'Overpaid' : 'Settled', style: const TextStyle(fontSize: 12, color: Color(0xFF6B7A71))),
            Text(fmtPkr(bal.abs()), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: bal > 0 ? const Color(0xFFE07A2F) : bal < 0 ? const Color(0xFF7C3AED) : AppColors.primary)),
          ]),
        ]))),
        const SizedBox(height: 14),
        Wrap(spacing: 10, runSpacing: 10, children: [
          FilledButton.icon(onPressed: () => showAddSaleDialog(context, store, presetCustomerId: c.id), icon: const Icon(Icons.add), label: const Text('فروخت شامل کریں')),
          OutlinedButton.icon(onPressed: () => showReceivePaymentDialog(context, store, presetCustomerId: c.id), icon: const Icon(Icons.payments_outlined), label: const Text('ادائیگی وصول کریں')),
          if (c.phone.isNotEmpty) OutlinedButton.icon(onPressed: () => _launchWhatsApp(context, c.name, c.phone, bal), icon: const Icon(Icons.message_outlined), label: const Text('WhatsApp بھیجیں')),
        ]),
        const SizedBox(height: 18),
        Text('Khata History', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        if (entries.isEmpty) const _SurfaceCard(child: Padding(padding: EdgeInsets.all(24), child: _EmptyState(icon: Icons.menu_book_outlined, title: 'No records yet', subtitle: 'Add a sale or payment for this customer.')))
        else ...entries.map((e) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Dismissible(
            key: ValueKey(e.id),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 20),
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
    return ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 20), children: [
      Text(t(context, 'رپورٹ', 'Reports'), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Color(0xFF202B25))),
      const SizedBox(height: 4),
      Text(t(context, 'کاروبار کا مکمل جائزہ', 'Quick summary of your business'), style: const TextStyle(color: Color(0xFF6B7A71))),
      const SizedBox(height: 16),
      _ReportCard(title: 'Today', subtitle: fmtDateShort(now), sales: today.$1, received: today.$2, udhar: today.$3, waste: today.$4),
      const SizedBox(height: 12),
      _ReportCard(title: 'This Week', subtitle: '${fmtDateShort(weekStart)} - ${fmtDateShort(now)}', sales: week.$1, received: week.$2, udhar: week.$3, waste: week.$4),
      const SizedBox(height: 12),
      _ReportCard(title: 'This Month', subtitle: '${_monthName(now.month)} ${now.year}', sales: month.$1, received: month.$2, udhar: month.$3, waste: month.$4),
      const SizedBox(height: 12),
      _SurfaceCard(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Last 7 Days — Sales', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF202B25))),
        const SizedBox(height: 2),
        const Text('Daily sales chart', style: TextStyle(fontSize: 12.5, color: Color(0xFF7A8780))),
        const SizedBox(height: 16),
        SizedBox(height: 120, child: _SalesChart(data: _last7DaysSales(store))),
      ]))),
      const SizedBox(height: 16),
      _SurfaceCard(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Overall', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF202B25))),
        const SizedBox(height: 12),
        _row('Total sales', fmtPkr(store.totalSales)),
        _row('Total received', fmtPkr(store.totalReceived)),
        _row('Outstanding udhar', fmtPkr(store.totalUdhar), valueColor: const Color(0xFFE07A2F)),
        _row('Total purchases', fmtPkr(totalPurchases), valueColor: const Color(0xFFE07A2F)),
        _row('Total expenses', fmtPkr(store.totalExpenses), valueColor: const Color(0xFFE07A2F)),
        _row('Total waste cost', fmtPkr(totalWaste), valueColor: const Color(0xFFE07A2F)),
        _row('Total customers', '${store.totalCustomers}'),
        const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider()),
        _row('Est. Net Profit', fmtPkr(netProfit), valueColor: netProfit >= 0 ? AppColors.primary : const Color(0xFFD32F2F)),
      ]))),
      const SizedBox(height: 16),
      _SurfaceCard(child: ListTile(leading: const Icon(Icons.settings_outlined, color: AppColors.primary), title: const Text('Profile & settings', style: TextStyle(fontWeight: FontWeight.w700)), subtitle: const Text('Name, shop, theme, logout'), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileScreen())))),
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

  static Widget _row(String k, String v, {Color? valueColor}) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [Expanded(child: Text(k, style: const TextStyle(color: Color(0xFF5E6E66)))), Text(v, style: TextStyle(fontWeight: FontWeight.w800, color: valueColor ?? const Color(0xFF202B25)))]));
  static String _monthName(int m) => const ['January','February','March','April','May','June','July','August','September','October','November','December'][m-1];
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.title, required this.subtitle, required this.sales, required this.received, required this.udhar, required this.waste});
  final String title; final String subtitle; final double sales; final double received; final double udhar; final double waste;
  @override
  Widget build(BuildContext context) {
    Widget metric(String label, String value, Color color) => Expanded(child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF6B7A71))), const SizedBox(height: 6), Text(value, style: TextStyle(fontWeight: FontWeight.w800, color: color, fontSize: 13))])));
    return _SurfaceCard(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
      const SizedBox(height: 2),
      Text(subtitle, style: const TextStyle(fontSize: 12.5, color: Color(0xFF7A8780))),
      const SizedBox(height: 14),
      Row(children: [metric('Sales', fmtPkr(sales), AppColors.primary), const SizedBox(width: 10), metric('Received', fmtPkr(received), const Color(0xFF1E88A8))]),
      const SizedBox(height: 10),
      Row(children: [metric('Udhar', fmtPkr(udhar), const Color(0xFFE07A2F)), const SizedBox(width: 10), metric('Waste', fmtPkr(waste), const Color(0xFFB85C2C))]),
    ])));
  }
}

class ProfileScreen extends StatefulWidget { const ProfileScreen({super.key}); @override State<ProfileScreen> createState() => _ProfileScreenState(); }
class _ProfileScreenState extends State<ProfileScreen> {
  final _auth = FirebaseEmailAuthService();
  UserProfile? _profile;
  bool _loading = true;
  String _geminiKey = '';

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final prefs = await SharedPreferences.getInstance();
    final store = ProfileStore(prefs);
    final p = store.load(user.uid) ?? UserProfile(name: user.displayName ?? '', phone: '', email: user.email ?? '', shopName: '', shopAddress: '');
    if (mounted) setState(() { _profile = p; _loading = false; });
    final key = await AppSettings.getGeminiKey();
    if (mounted) setState(() => _geminiKey = key);
  }

  Future<void> _edit() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _profile == null) return;
    final nameCtrl = TextEditingController(text: _profile!.name);
    final phoneCtrl = TextEditingController(text: _profile!.phone);
    final shopCtrl = TextEditingController(text: _profile!.shopName);
    final addrCtrl = TextEditingController(text: _profile!.shopAddress);
    final cityCtrl = TextEditingController(text: _profile!.shopCity);
    final shopPhoneCtrl = TextEditingController(text: _profile!.shopPhone);
    String? ownerPhoto = _profile!.photoData;
    String? shopLogo = _profile!.shopLogo;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
        Future<void> pickOwner() async {
          final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 60, maxWidth: 512);
          if (x == null) return;
          final b = await x.readAsBytes();
          setD(() => ownerPhoto = base64Encode(b));
        }
        Future<void> pickShopLogo() async {
          final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 60, maxWidth: 512);
          if (x == null) return;
          final b = await x.readAsBytes();
          setD(() => shopLogo = base64Encode(b));
        }
        return AlertDialog(
          title: const Text('پروفائل ترمیم | Edit Profile'),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('دکان کا لوگو | Shop Logo', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF7A8780))),
            const SizedBox(height: 8),
            Center(child: GestureDetector(onTap: pickShopLogo, child: Container(
              width: 80, height: 80,
              decoration: BoxDecoration(color: const Color(0xFFEAF6EE), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFB8E0C6))),
              child: (shopLogo != null && shopLogo!.isNotEmpty)
                  ? ClipRRect(borderRadius: BorderRadius.circular(15), child: Image.memory(base64Decode(shopLogo!), fit: BoxFit.cover))
                  : const Icon(Icons.store_mall_directory_outlined, size: 36, color: AppColors.primary),
            ))),
            const SizedBox(height: 16),
            const Text('دکان کی معلومات | Shop Info', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF7A8780))),
            const SizedBox(height: 8),
            TextField(controller: shopCtrl, decoration: const InputDecoration(labelText: 'دکان کا نام | Shop Name', prefixIcon: Icon(Icons.storefront_outlined))),
            const SizedBox(height: 10),
            TextField(controller: shopPhoneCtrl, decoration: const InputDecoration(labelText: 'دکان فون | Shop Phone', prefixIcon: Icon(Icons.phone_outlined)), keyboardType: TextInputType.phone),
            const SizedBox(height: 10),
            TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: 'پتہ | Address', prefixIcon: Icon(Icons.location_on_outlined))),
            const SizedBox(height: 10),
            TextField(controller: cityCtrl, decoration: const InputDecoration(labelText: 'شہر | City', prefixIcon: Icon(Icons.location_city_outlined))),
            const SizedBox(height: 16),
            const Text('مالک کی معلومات | Owner Info', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF7A8780))),
            const SizedBox(height: 8),
            Center(child: GestureDetector(onTap: pickOwner, child: CircleAvatar(radius: 32, backgroundColor: AppColors.lightGreen, backgroundImage: (ownerPhoto != null && ownerPhoto!.isNotEmpty) ? MemoryImage(base64Decode(ownerPhoto!)) : null, child: (ownerPhoto == null || ownerPhoto!.isEmpty) ? const Icon(Icons.camera_alt_outlined, color: AppColors.primary) : null))),
            const SizedBox(height: 10),
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'مالک کا نام | Owner Name', prefixIcon: Icon(Icons.person_outline_rounded))),
            const SizedBox(height: 10),
            TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'فون | Phone', prefixIcon: Icon(Icons.phone_android_outlined)), keyboardType: TextInputType.phone),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('منسوخ | Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('محفوظ کریں | Save')),
          ],
        );
      }),
    );
    if (saved != true) return;
    final updated = _profile!.copyWith(
      name: nameCtrl.text.trim(), phone: phoneCtrl.text.trim(),
      shopName: shopCtrl.text.trim(), shopAddress: addrCtrl.text.trim(),
      shopCity: cityCtrl.text.trim(), shopPhone: shopPhoneCtrl.text.trim(),
      photoData: ownerPhoto, shopLogo: shopLogo,
    );
    final prefs = await SharedPreferences.getInstance();
    await ProfileStore(prefs).save(user.uid, updated);
    if (nameCtrl.text.trim().isNotEmpty) { await user.updateDisplayName(nameCtrl.text.trim()); await user.reload(); }
    if (mounted) setState(() => _profile = updated);
  }

  Future<void> _editGeminiKey(BuildContext context) async {
    final ctrl = TextEditingController(text: _geminiKey);
    bool visible = false;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
        title: Text(t(context, 'Gemini AI کی', 'Gemini API Key')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(t(context,
            'Google AI Studio سے مفت API key بنائیں:\naistudio.google.com',
            'Get a free API key from Google AI Studio:\naistudio.google.com'
          ), style: const TextStyle(fontSize: 13, color: Color(0xFF7A8780))),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            obscureText: !visible,
            decoration: InputDecoration(
              labelText: 'API Key',
              hintText: 'AIza...',
              suffixIcon: IconButton(
                icon: Icon(visible ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                onPressed: () => setD(() => visible = !visible),
              ),
            ),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t(context, 'منسوخ', 'Cancel'))),
          if (_geminiKey.isNotEmpty)
            TextButton(
              onPressed: () async { await AppSettings.setGeminiKey(''); if (mounted) setState(() => _geminiKey = ''); if (ctx.mounted) Navigator.pop(ctx, false); },
              child: Text(t(context, 'ہٹائیں', 'Remove'), style: const TextStyle(color: Colors.red)),
            ),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t(context, 'محفوظ', 'Save'))),
        ],
      )),
    );
    if (saved != true) return;
    await AppSettings.setGeminiKey(ctrl.text);
    if (mounted) setState(() => _geminiKey = ctrl.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final theme = AppScope.themeOf(context);
    final lang = LangScope.of(context);
    if (_loading || _profile == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final p = _profile!;
    final hasShopLogo = p.shopLogo != null && p.shopLogo!.isNotEmpty;
    final hasOwnerPhoto = p.photoData != null && p.photoData!.isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('پروفائل | Profile'), actions: [IconButton(icon: const Icon(Icons.edit_outlined), onPressed: _edit, tooltip: 'ترمیم | Edit')]),
      body: ListView(padding: const EdgeInsets.all(16), children: [

        // ── Shop Banner ────────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF16834A), Color(0xFF0D5C35)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8))],
          ),
          child: Row(children: [
            Container(
              width: 70, height: 70,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(16)),
              child: hasShopLogo
                  ? ClipRRect(borderRadius: BorderRadius.circular(15), child: Image.memory(base64Decode(p.shopLogo!), fit: BoxFit.cover))
                  : const Icon(Icons.store_mall_directory_outlined, size: 36, color: Colors.white),
            ),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.shopName.isNotEmpty ? p.shopName : 'دکان کا نام درج کریں', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900, height: 1.2)),
              if (p.shopAddress.isNotEmpty || p.shopCity.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text('${p.shopAddress.isNotEmpty ? p.shopAddress : ''}${p.shopCity.isNotEmpty ? (p.shopAddress.isNotEmpty ? ', ' : '') + p.shopCity : ''}',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13)),
              ],
              if (p.shopPhone.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(p.shopPhone, style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12)),
              ],
            ])),
            GestureDetector(
              onTap: _edit,
              child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.edit_outlined, color: Colors.white, size: 18)),
            ),
          ]),
        ),
        const SizedBox(height: 16),

        // ── Owner Card ─────────────────────────────────────────────────────
        _SurfaceCard(child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
          hasOwnerPhoto
              ? CircleAvatar(radius: 28, backgroundImage: MemoryImage(base64Decode(p.photoData!)))
              : CircleAvatar(radius: 28, backgroundColor: AppColors.lightGreen, child: Text(
                  p.name.trim().isNotEmpty ? p.name.trim()[0].toUpperCase() : 'S',
                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 22))),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.name.isNotEmpty ? p.name : 'مالک', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(p.email.isNotEmpty ? p.email : (FirebaseAuth.instance.currentUser?.email ?? ''), style: const TextStyle(fontSize: 13, color: Color(0xFF7A8780))),
            if (p.phone.isNotEmpty) Text(p.phone, style: const TextStyle(fontSize: 13, color: Color(0xFF7A8780))),
          ])),
          OutlinedButton.icon(onPressed: _edit, icon: const Icon(Icons.edit_outlined, size: 16), label: const Text('ترمیم')),
        ]))),
        const SizedBox(height: 12),

        // ── Shop Details Card ──────────────────────────────────────────────
        _SurfaceCard(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('دکان کی تفصیل | Shop Details', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF7A8780))),
          const SizedBox(height: 12),
          _ProfileRow(icon: Icons.storefront_outlined, label: 'دکان کا نام | Shop Name', value: p.shopName.isNotEmpty ? p.shopName : '—'),
          const Divider(height: 20),
          _ProfileRow(icon: Icons.location_on_outlined, label: 'پتہ | Address', value: p.shopAddress.isNotEmpty ? p.shopAddress : '—'),
          const Divider(height: 20),
          _ProfileRow(icon: Icons.location_city_outlined, label: 'شہر | City', value: p.shopCity.isNotEmpty ? p.shopCity : '—'),
          const Divider(height: 20),
          _ProfileRow(icon: Icons.phone_outlined, label: 'دکان فون | Shop Phone', value: p.shopPhone.isNotEmpty ? p.shopPhone : '—'),
        ]))),
        const SizedBox(height: 12),

        // ── App Settings Card ──────────────────────────────────────────────
        _SurfaceCard(child: Column(children: [
          SwitchListTile(
            value: theme.isDark,
            onChanged: (_) => theme.toggle(),
            secondary: const Icon(Icons.dark_mode_outlined),
            title: Text(t(context, 'ڈارک موڈ', 'Dark Mode')),
            subtitle: Text(t(context, 'لائٹ اور ڈارک تھیم بدلیں', 'Switch between light and dark theme')),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(children: [
              const Icon(Icons.language_rounded, color: AppColors.primary),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t(context, 'زبان', 'Language'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                Text(t(context, 'ایپ کی زبان منتخب کریں', 'Choose app language'), style: const TextStyle(fontSize: 12, color: Color(0xFF7A8780))),
              ])),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment<String>(value: 'ur', label: Text('اردو')),
                  ButtonSegment<String>(value: 'en', label: Text('English')),
                ],
                selected: {lang.lang},
                onSelectionChanged: (v) => lang.setLang(v.first),
                style: ButtonStyle(visualDensity: VisualDensity.compact),
              ),
            ]),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.smart_toy_outlined, color: AppColors.primary),
            title: Text(t(context, 'Gemini AI کی', 'Gemini AI Key')),
            subtitle: Text(_geminiKey.isNotEmpty
                ? '••••••••${_geminiKey.length > 4 ? _geminiKey.substring(_geminiKey.length - 4) : '****'}'
                : t(context, 'سیٹ نہیں — ٹچ کریں', 'Not set — tap to add')),
            trailing: const Icon(Icons.edit_outlined, size: 18),
            onTap: () => _editGeminiKey(context),
          ),
        ])),
        const SizedBox(height: 20),

        // ── Logout ─────────────────────────────────────────────────────────
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: AppColors.error, minimumSize: const Size(double.infinity, 52)),
          onPressed: () async {
            final ok = await confirmDialog(context, 'لاگ آوٹ؟ | Logout?', 'آپ کو دوبارہ لاگ ان کرنا ہوگا۔\nYou will need to login again.');
            if (ok == true) {
              await _auth.signOut();
              if (context.mounted) Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.welcome, (r) => false);
            }
          },
          icon: const Icon(Icons.logout_rounded),
          label: const Text('لاگ آوٹ | Logout', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 20),
      ]),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.icon, required this.label, required this.value});
  final IconData icon; final String label; final String value;
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Icon(icon, size: 18, color: AppColors.primary),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF7A8780))),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF202B25))),
      ])),
    ]);
  }
}

Future<bool?> confirmDialog(BuildContext context, String title, String message) {
  return showDialog<bool>(context: context, builder: (context) => AlertDialog(title: Text(title), content: Text(message), actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('منسوخ | Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('ہاں | Yes'))]));
}

Future<void> showAddCustomerDialog(BuildContext context, KhataStore store, {Customer? existing}) async {
  final name = TextEditingController(text: existing?.name ?? '');
  final phone = TextEditingController(text: existing?.phone ?? '');
  final address = TextEditingController(text: existing?.address ?? '');
  String? photo = existing?.photoData;
  final ok = await showDialog<bool>(context: context, builder: (context) => StatefulBuilder(builder: (context, setD) {
    Future<void> pick() async { final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 60, maxWidth: 512); if (x==null) return; final b = await x.readAsBytes(); setD(()=> photo = base64Encode(b)); }
    return AlertDialog(title: Text(existing == null ? 'کسٹمر شامل کریں | Add Customer' : 'کسٹمر ترمیم | Edit Customer'), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      GestureDetector(onTap: pick, child: CircleAvatar(radius: 32, backgroundColor: AppColors.lightGreen, backgroundImage: (photo!=null && photo!.isNotEmpty)?MemoryImage(base64Decode(photo!)):null, child: (photo==null||photo!.isEmpty)? const Icon(Icons.camera_alt_outlined, color: AppColors.primary):null)),
      const SizedBox(height: 12),
      TextField(controller: name, decoration: const InputDecoration(labelText: 'نام | Customer name *')),
      const SizedBox(height: 10),
      TextField(controller: phone, decoration: const InputDecoration(labelText: 'فون | Phone'), keyboardType: TextInputType.phone),
      const SizedBox(height: 10),
      TextField(controller: address, decoration: const InputDecoration(labelText: 'پتہ | Address')),
    ])), actions: [TextButton(onPressed: ()=>Navigator.pop(context,false), child: const Text('منسوخ | Cancel')), FilledButton(onPressed: ()=>Navigator.pop(context,true), child: Text(existing==null?'شامل کریں':'Save'))]);
  }));
  if (ok != true) return;
  if (name.text.trim().isEmpty) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Customer name is required'))); return; }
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
      title: const Text('فروخت | Add Sale'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: DropdownButtonFormField<String>(initialValue: customerId, decoration: const InputDecoration(labelText: 'کسٹمر | Customer'), items: store.customers.map((c) => DropdownMenuItem<String>(value: c.id, child: Text(c.name))).toList(), onChanged: (v) => setD(() => customerId = v ?? customerId))),
          IconButton(tooltip: 'Add customer', icon: const Icon(Icons.person_add_alt_1_rounded, color: AppColors.primary), onPressed: () async { final prev = store.customers.map((c) => c.id).toSet(); await showAddCustomerDialog(context, store); final added = store.customers.where((c) => !prev.contains(c.id)).toList(); if (added.isNotEmpty) setD(() => customerId = added.first.id); }),
        ]),
        const SizedBox(height: 10),
        TextField(controller: item, decoration: const InputDecoration(labelText: 'سبزی کا نام | Item *'), onChanged: (_) => setD(() {})),
        if (store.prices.isNotEmpty) ...[
          const SizedBox(height: 6),
          SizedBox(height: 34, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: store.prices.length, separatorBuilder: (_, _) => const SizedBox(width: 6), itemBuilder: (_, i) { final p = store.prices[i]; final pName = p['itemName'] as String? ?? ''; return ActionChip(label: Text(pName, style: const TextStyle(fontSize: 12)), visualDensity: VisualDensity.compact, onPressed: () { item.text = pName; final r = (p['sellingPrice'] as num?)?.toDouble() ?? 0; if (r > 0) rate.text = r.toStringAsFixed(0); final u = p['unit'] as String?; if (u != null && u.isNotEmpty) unit = u; setD(() {}); }); })),
        ],
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TextField(controller: qty, decoration: const InputDecoration(labelText: 'مقدار | Qty'), keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (_) => setD(() {}))),
          const SizedBox(width: 10),
          Expanded(child: DropdownButtonFormField<String>(initialValue: unit, decoration: const InputDecoration(labelText: 'یونٹ | Unit'), items: const ['kg','g','man','dozen','piece','bundle'].map((u) => DropdownMenuItem<String>(value: u, child: Text(u))).toList(), onChanged: (v) => setD(() => unit = v ?? unit))),
        ]),
        const SizedBox(height: 10),
        TextField(controller: rate, decoration: const InputDecoration(labelText: 'قیمت | Rate (PKR)'), keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (_) => setD(() {})),
        const SizedBox(height: 10),
        Align(alignment: Alignment.centerLeft, child: Text('Total: ${fmtPkr(total())}', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary))),
        const SizedBox(height: 10),
        DropdownButtonFormField<PaymentStatus>(initialValue: status, decoration: const InputDecoration(labelText: 'ادائیگی | Payment'), items: PaymentStatus.values.map((s) => DropdownMenuItem<PaymentStatus>(value: s, child: Text(s.label))).toList(), onChanged: (v) => setD(() => status = v ?? status)),
        if (status == PaymentStatus.partial) ...[
          const SizedBox(height: 10),
          TextField(controller: paid, decoration: const InputDecoration(labelText: 'ابھی وصول | Paid now (PKR)'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
        ],
        const SizedBox(height: 10),
        TextField(controller: note, decoration: const InputDecoration(labelText: 'نوٹ | Note')),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: () async { final picked = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2100)); if (picked == null) return; if (!context.mounted) return; final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(date)); setD(() => date = DateTime(picked.year, picked.month, picked.day, time?.hour ?? date.hour, time?.minute ?? date.minute)); }, icon: const Icon(Icons.calendar_today_outlined), label: Text(fmtDateTime(date))),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save'))],
    );
  }));
  if (ok != true) return;
  final q = double.tryParse(qty.text.trim()) ?? 0;
  final r = double.tryParse(rate.text.trim()) ?? 0;
  final p = double.tryParse(paid.text.trim()) ?? 0;
  if (item.text.trim().isEmpty || q <= 0 || r < 0) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter valid item, quantity and rate.'))); return; }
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
    title: const Text('ادھار | Add Udhar'),
    content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      DropdownButtonFormField<String>(initialValue: customerId, decoration: const InputDecoration(labelText: 'کسٹمر | Customer'), items: store.customers.map((c) => DropdownMenuItem<String>(value: c.id, child: Text(c.name))).toList(), onChanged: (v) => setD(() => customerId = v ?? customerId)),
      const SizedBox(height: 10),
      TextField(controller: item, decoration: const InputDecoration(labelText: 'سبزی یا وجہ | Item/reason')),
      const SizedBox(height: 10),
      TextField(controller: amount, decoration: const InputDecoration(labelText: 'ادھار رقم | Amount (PKR) *'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
      const SizedBox(height: 10),
      TextField(controller: note, decoration: const InputDecoration(labelText: 'نوٹ | Note')),
      const SizedBox(height: 10),
      OutlinedButton.icon(onPressed: () async { final picked = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2100)); if (picked == null) return; if (!context.mounted) return; final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(date)); setD(() => date = DateTime(picked.year, picked.month, picked.day, time?.hour ?? date.hour, time?.minute ?? date.minute)); }, icon: const Icon(Icons.calendar_today_outlined), label: Text(fmtDateTime(date))),
    ])),
    actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save'))],
  )));
  if (ok != true) return;
  final a = double.tryParse(amount.text.trim()) ?? 0;
  if (a <= 0) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid amount.'))); return; }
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
    title: const Text('ویسٹ | Record Waste'),
    content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: item, decoration: const InputDecoration(labelText: 'سبزی کا نام | Item *')),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: TextField(controller: qty, decoration: const InputDecoration(labelText: 'مقدار | Qty'), keyboardType: const TextInputType.numberWithOptions(decimal: true))),
        const SizedBox(width: 10),
        Expanded(child: DropdownButtonFormField<String>(initialValue: unit, decoration: const InputDecoration(labelText: 'یونٹ | Unit'), items: const ['kg','g','man','dozen','piece','bundle'].map((u) => DropdownMenuItem<String>(value: u, child: Text(u))).toList(), onChanged: (v) => setD(() => unit = v ?? unit))),
      ]),
      const SizedBox(height: 10),
      TextField(controller: amount, decoration: const InputDecoration(labelText: 'ویسٹ خرچہ | Cost (PKR) *'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
      const SizedBox(height: 10),
      TextField(controller: note, decoration: const InputDecoration(labelText: 'نوٹ | Note')),
      const SizedBox(height: 10),
      OutlinedButton.icon(onPressed: () async { final picked = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2100)); if (picked == null) return; if (!context.mounted) return; final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(date)); setD(() => date = DateTime(picked.year, picked.month, picked.day, time?.hour ?? date.hour, time?.minute ?? date.minute)); }, icon: const Icon(Icons.calendar_today_outlined), label: Text(fmtDateTime(date))),
    ])),
    actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save'))],
  )));
  if (ok != true) return;
  final q = double.tryParse(qty.text.trim()) ?? 0;
  final a = double.tryParse(amount.text.trim()) ?? 0;
  if (item.text.trim().isEmpty || a <= 0) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter valid item and waste cost.'))); return; }
  await store.addWaste(itemName: item.text, quantity: q <= 0 ? 1 : q, unit: unit, amount: a, note: note.text, date: date);
}

Future<void> showReceivePaymentDialog(BuildContext context, KhataStore store, {String? presetCustomerId, VoiceIntent? voiceIntent}) async {
  if (store.customers.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add a customer first.'))); return; }
  final vAmount = (voiceIntent?.fields['amount'] as double?) ?? 0.0;
  String customerId = presetCustomerId ?? store.customers.first.id;
  final amount = TextEditingController(text: vAmount > 0 ? vAmount.toStringAsFixed(0) : '');
  final note = TextEditingController();
  DateTime date = DateTime.now();
  final ok = await showDialog<bool>(context: context, builder: (context) => StatefulBuilder(builder: (context, setD) => AlertDialog(
    title: const Text('ادائیگی وصول | Receive Payment'),
    content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      DropdownButtonFormField<String>(initialValue: customerId, decoration: const InputDecoration(labelText: 'کسٹمر | Customer'), items: store.customers.map((c) => DropdownMenuItem<String>(value: c.id, child: Text('${c.name} (${fmtPkr(store.balanceForCustomer(c.id))})'))).toList(), onChanged: (v) => setD(() => customerId = v ?? customerId)),
      const SizedBox(height: 10),
      TextField(controller: amount, decoration: const InputDecoration(labelText: 'وصول رقم | Amount (PKR) *'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
      const SizedBox(height: 10),
      TextField(controller: note, decoration: const InputDecoration(labelText: 'نوٹ | Note')),
      const SizedBox(height: 10),
      OutlinedButton.icon(onPressed: () async { final picked = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2100)); if (picked == null) return; if (!context.mounted) return; final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(date)); setD(() => date = DateTime(picked.year, picked.month, picked.day, time?.hour ?? date.hour, time?.minute ?? date.minute)); }, icon: const Icon(Icons.calendar_today_outlined), label: Text(fmtDateTime(date))),
    ])),
    actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save'))],
  )));
  if (ok != true) return;
  final a = double.tryParse(amount.text.trim()) ?? 0;
  if (a <= 0) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid amount.'))); return; }
  await store.addPayment(customerId: customerId, amount: a, note: note.text, date: date);
}

Future<void> _launchWhatsApp(BuildContext context, String name, String phone, double balance) async {
  String n = phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');
  if (n.startsWith('0')) n = '92${n.substring(1)}';
  if (!n.startsWith('+') && !n.startsWith('92')) n = '92$n';
  n = n.replaceAll('+', '');
  final text = Uri.encodeComponent('Assalam o Alaikum $name, aap ka SabziMate mein outstanding balance ${fmtPkr(balance)} hai. Meherbani karke payment karen. Shukriya!');
  final uri = Uri.parse('https://wa.me/$n?text=$text');
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open WhatsApp. Check phone number.')));
  }
}

Future<void> showEditEntryDialog(BuildContext context, KhataStore store, KhataEntry entry) async {
  if (entry.isPayment) {
    final amount = TextEditingController(text: entry.paidAmount.toStringAsFixed(0));
    final note = TextEditingController(text: entry.note);
    DateTime date = entry.date;
    final ok = await showDialog<bool>(context: context, builder: (context) => StatefulBuilder(builder: (context, setD) => AlertDialog(
      title: const Text('Edit Payment'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: amount, decoration: const InputDecoration(labelText: 'Amount (PKR) *'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
        const SizedBox(height: 10),
        TextField(controller: note, decoration: const InputDecoration(labelText: 'Note (optional)')),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: () async { final p = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2100)); if (p == null || !context.mounted) return; final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(date)); setD(() => date = DateTime(p.year, p.month, p.day, t?.hour ?? date.hour, t?.minute ?? date.minute)); }, icon: const Icon(Icons.calendar_today_outlined), label: Text(fmtDateTime(date))),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save'))],
    )));
    if (ok != true) return;
    final a = double.tryParse(amount.text.trim()) ?? 0;
    if (a <= 0) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid amount.'))); return; }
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
      title: const Text('Edit Waste Record'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: item, decoration: const InputDecoration(labelText: 'Item name *')),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TextField(controller: qty, decoration: const InputDecoration(labelText: 'Quantity'), keyboardType: const TextInputType.numberWithOptions(decimal: true))),
          const SizedBox(width: 10),
          Expanded(child: DropdownButtonFormField<String>(initialValue: unit, decoration: const InputDecoration(labelText: 'Unit'), items: const ['kg','g','man','dozen','piece','bundle'].map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(), onChanged: (v) => setD(() => unit = v ?? unit))),
        ]),
        const SizedBox(height: 10),
        TextField(controller: amount, decoration: const InputDecoration(labelText: 'Waste cost (PKR) *'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
        const SizedBox(height: 10),
        TextField(controller: note, decoration: const InputDecoration(labelText: 'Note (optional)')),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: () async { final p = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2100)); if (p == null || !context.mounted) return; final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(date)); setD(() => date = DateTime(p.year, p.month, p.day, t?.hour ?? date.hour, t?.minute ?? date.minute)); }, icon: const Icon(Icons.calendar_today_outlined), label: Text(fmtDateTime(date))),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save'))],
    )));
    if (ok != true) return;
    final q = double.tryParse(qty.text.trim()) ?? 0;
    final a = double.tryParse(amount.text.trim()) ?? 0;
    if (item.text.trim().isEmpty || a <= 0) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter valid item and waste cost.'))); return; }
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
      title: const Text('Edit Entry'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: item, decoration: const InputDecoration(labelText: 'Item name *')),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TextField(controller: qty, decoration: const InputDecoration(labelText: 'Quantity'), keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (_) => setD(() {}))),
          const SizedBox(width: 10),
          Expanded(child: DropdownButtonFormField<String>(initialValue: unit, decoration: const InputDecoration(labelText: 'Unit'), items: const ['kg','g','man','dozen','piece','bundle'].map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(), onChanged: (v) => setD(() => unit = v ?? unit))),
        ]),
        const SizedBox(height: 10),
        TextField(controller: rateCtrl, decoration: const InputDecoration(labelText: 'Rate (PKR)'), keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (_) => setD(() {})),
        const SizedBox(height: 8),
        Align(alignment: Alignment.centerLeft, child: Text('Total: ${fmtPkr(total())}', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary))),
        const SizedBox(height: 10),
        DropdownButtonFormField<PaymentStatus>(initialValue: status, decoration: const InputDecoration(labelText: 'Payment status'), items: PaymentStatus.values.map((s) => DropdownMenuItem(value: s, child: Text(s.label))).toList(), onChanged: (v) => setD(() => status = v ?? status)),
        if (status == PaymentStatus.partial) ...[
          const SizedBox(height: 10),
          TextField(controller: paidCtrl, decoration: const InputDecoration(labelText: 'Amount received (PKR)'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
        ],
        const SizedBox(height: 10),
        TextField(controller: note, decoration: const InputDecoration(labelText: 'Note (optional)')),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: () async { final p = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2100)); if (p == null || !context.mounted) return; final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(date)); setD(() => date = DateTime(p.year, p.month, p.day, t?.hour ?? date.hour, t?.minute ?? date.minute)); }, icon: const Icon(Icons.calendar_today_outlined), label: Text(fmtDateTime(date))),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save'))],
    );
  }));
  if (ok != true) return;
  final q = double.tryParse(qty.text.trim()) ?? 0;
  final r = double.tryParse(rateCtrl.text.trim()) ?? 0;
  final p = double.tryParse(paidCtrl.text.trim()) ?? 0;
  if (item.text.trim().isEmpty) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid item name.'))); return; }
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






