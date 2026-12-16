import 'package:material_ui/material_ui.dart';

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
      SurfaceCard(child: ListTile(key: const Key('monthlyReport'), leading: const Icon(Icons.assessment_outlined, color: AppColors.primary), title: const TrText('Monthly report', style: TextStyle(fontWeight: FontWeight.w700)), subtitle: const TrText('Sales, expenses, and profit or loss'), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MonthlyReportScreen())))),
      const SizedBox(height: 12),
      SurfaceCard(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TrText('Last 7 Days — Sales', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
        const SizedBox(height: 2),
        const TrText('Daily sales chart', style: TextStyle(fontSize: 12.5, color: Color(0xFF7A8780))),
        const SizedBox(height: 16),
        SizedBox(height: 120, child: SalesChart(data: _last7DaysSales(store))),
      ]))),
      const SizedBox(height: 16),
      SurfaceCard(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
      SurfaceCard(child: ListTile(leading: const Icon(Icons.settings_outlined, color: AppColors.primary), title: const TrText('Profile & settings', style: TextStyle(fontWeight: FontWeight.w700)), subtitle: const TrText('Language, shop, profile, backup'), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())))),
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
    return SurfaceCard(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
