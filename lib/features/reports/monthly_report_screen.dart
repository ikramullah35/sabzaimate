import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/app_scope.dart';
import '../../core/services/business_report.dart';
import '../../core/services/lang_controller.dart';
import '../../core/utils/formatters.dart';
import '../settings/settings_widgets.dart';

const _orange = Color(0xFFE07A2F);

/// Sales, costs and profit for one calendar month, compared with the last.
class MonthlyReportScreen extends StatefulWidget {
  const MonthlyReportScreen({super.key});
  @override
  State<MonthlyReportScreen> createState() => _MonthlyReportScreenState();
}

class _MonthlyReportScreenState extends State<MonthlyReportScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _move(int by) => setState(() => _month = DateTime(_month.year, _month.month + by));

  List<(String, String, Color?)> _lines(BuildContext context, BusinessReport r) => [
        ('Total sales', fmtPkr(context, r.sales), null),
        ('Number of sales', '${r.saleCount}', null),
        ('Total received', fmtPkr(context, r.received), null),
        ('Udhar given', fmtPkr(context, r.udharGiven), _orange),
        ('Total purchases', fmtPkr(context, r.purchases), _orange),
        ('Total expenses', fmtPkr(context, r.expenses), _orange),
        ('Total waste cost', fmtPkr(context, r.waste), _orange),
      ];

  Future<void> _copy(BusinessReport r) async {
    final shop = ProfileScope.of(context).profile.shopName;
    final text = [
      if (shop.isNotEmpty) shop,
      '${tr(context, 'Monthly report')} — ${fmtMonth(context, r.from)}',
      for (final l in _lines(context, r)) '${tr(context, l.$1)}: ${l.$2}',
      '${tr(context, r.profit >= 0 ? 'Net profit' : 'Net loss')}: ${fmtPkr(context, r.profit.abs())}',
    ].join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) showNote(context, 'Report copied');
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final report = BusinessReport.month(store, _month);
    final before = BusinessReport.month(store, DateTime(_month.year, _month.month - 1));
    final now = DateTime.now();
    final isCurrent = _month.year == now.year && _month.month == now.month;
    // An unfinished month would always look worse than a full one.
    final change = isCurrent ? null : BusinessReport.change(report.sales, before.sales);
    final good = report.profit >= 0;

    return SettingsPage(title: 'Monthly report', children: [
      Row(children: [
        IconButton(key: const Key('previousMonth'), tooltip: tr(context, 'Previous month'), onPressed: () => _move(-1), icon: const Icon(Icons.chevron_left_rounded)),
        Expanded(child: Text(fmtMonth(context, _month), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
        IconButton(key: const Key('nextMonth'), tooltip: tr(context, 'Next month'), onPressed: isCurrent ? null : () => _move(1), icon: const Icon(Icons.chevron_right_rounded)),
      ]),
      const SizedBox(height: 12),
      if (report.isEmpty)
        const Padding(padding: EdgeInsets.symmetric(vertical: 48), child: TrText('Nothing recorded this month', textAlign: TextAlign.center))
      else ...[
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF16834A), Color(0xFF0D5C35)]), borderRadius: BorderRadius.circular(22)),
          child: Column(children: [
            TrText(good ? 'Net profit' : 'Net loss', style: const TextStyle(color: Colors.white)),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(fmtPkr(context, report.profit.abs()), style: TextStyle(color: good ? Colors.white : const Color(0xFFFCA5A5), fontSize: 30, fontWeight: FontWeight.w900)),
            ),
            const SizedBox(height: 6),
            const TrText('Profit = sales − purchases − expenses − waste', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 12)),
          ]),
        ),
        if (change != null) ...[
          const SizedBox(height: 16),
          SettingsCard(children: [
            ListTile(
              leading: Icon(change >= 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded, color: change >= 0 ? AppColors.primary : _orange),
              title: const TrText('Total sales'),
              subtitle: Text(change == 0 ? tr(context, 'Same as last month') : tr(context, change > 0 ? '{n}% more than last month' : '{n}% less than last month', args: {'n': change.abs()})),
            ),
          ]),
        ],
        const SizedBox(height: 16),
        SettingsCard(children: [for (final l in _lines(context, report)) _line(tr(context, l.$1), l.$2, l.$3)]),
        ..._section('Expenses by type', [for (final e in report.expensesByCategory) (tr(context, e.$1), e.$2)]),
        ..._section('Top items', report.topItems),
        ..._section('Top customers', report.topCustomers),
        const SizedBox(height: 24),
        FilledButton.icon(key: const Key('copyReport'), onPressed: () => _copy(report), icon: const Icon(Icons.copy_rounded), label: const TrText('Copy report')),
      ],
    ]);
  }

  List<Widget> _section(String title, List<(String, double)> rows) => [
        if (rows.isNotEmpty) ...[
          SettingsHeading(title),
          SettingsCard(children: [for (final r in rows) _line(r.$1, fmtPkr(context, r.$2), null)]),
        ],
      ];

  Widget _line(String label, String value, Color? color) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: TextStyle(fontWeight: FontWeight.w800, color: color)))),
        ]),
      );
}
