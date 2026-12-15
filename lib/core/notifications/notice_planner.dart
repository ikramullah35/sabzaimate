import '../services/alert_settings.dart';
import '../services/business_report.dart';
import '../services/khata_store.dart';
import '../services/lang_controller.dart';
import '../services/stock_store.dart';
import '../utils/formatters.dart';

class PlannedNotice {
  const PlannedNotice({required this.id, required this.when, required this.title, required this.body});
  final int id;
  final DateTime when;
  final String title;
  final String body;
}

/// Decides which phone notifications should be waiting.
///
/// A scheduled notification cannot read new data when it appears, so this runs
/// again after every change and the waiting ones are replaced.
List<PlannedNotice> planNotices({
  required DateTime now,
  required KhataStore khata,
  required StockStore stock,
  required AlertSettings settings,
  required String lang,
  required String currency,
}) {
  if (!settings.phoneEnabled) return const [];
  final out = <PlannedNotice>[];
  String text(String en, [Map<String, Object> args = const {}]) => trFor(lang, en, args: args);
  String money(double v) => amountText(lang, currency, v);
  void add(int id, DateTime when, String title, String body) {
    if (when.isAfter(now)) out.add(PlannedNotice(id: id, when: when, title: title, body: body));
  }

  DateTime at(int days, int hour) => DateTime(now.year, now.month, now.day + days, hour);

  if (settings.phoneDaily) {
    for (int i = 0; i < 7; i++) {
      final day = BusinessReport.between(khata, at(i, 0), at(i + 1, 0));
      add(
        100 + i,
        at(i, 21),
        text('Daily summary'),
        day.isEmpty
            ? text("Nothing recorded today. Add today's sales and expenses.")
            : text('Sales {sales}, received {received}, expenses {expenses}', {'sales': money(day.sales), 'received': money(day.received), 'expenses': money(day.expenses)}),
      );
    }
  }

  if (settings.phonePayments) {
    final owing = [
      for (final c in khata.customers)
        if (khata.balanceForCustomer(c.id) > 0) (khata.balanceForCustomer(c.id), oldestUnpaid(khata, c.id)),
    ];
    for (int i = 0; i < 7; i++) {
      final when = at(i, 10);
      final due = owing.where((e) => e.$2 != null && when.difference(e.$2!).inDays >= settings.reminderDays).toList();
      if (due.isEmpty) continue;
      // No names: notifications can be read on a locked phone.
      add(200 + i, when, text('Payment reminder'), text('{n} customers have owed {amount} for over {days} days', {'n': due.length, 'amount': money(due.fold(0.0, (s, e) => s + e.$1)), 'days': settings.reminderDays}));
    }
  }

  if (settings.phoneLowStock) {
    final low = stock.items.where((i) => i.quantity <= settings.lowStockLimit).toList();
    if (low.isNotEmpty) {
      add(300, now.hour < 9 ? at(0, 9) : at(1, 9), text('Low stock'), low.map((i) => '${i.name} (${fmtQty(i.quantity)} ${text(i.unit)})').join(', '));
    }
  }

  if (settings.phoneMonthly) {
    // On the 1st before 9:00, last month's report is still to come.
    final thisFirst = DateTime(now.year, now.month, 1, 9);
    final month = now.isBefore(thisFirst) ? DateTime(now.year, now.month - 1) : DateTime(now.year, now.month);
    final report = BusinessReport.month(khata, month);
    add(
      400,
      DateTime(month.year, month.month + 1, 1, 9),
      text('Monthly report'),
      report.isEmpty
          ? text('Your monthly report is ready in Reports.')
          : text(report.profit >= 0 ? '{month}: sales {sales}, profit {profit}' : '{month}: sales {sales}, loss {profit}', {'month': monthText(lang, month), 'sales': money(report.sales), 'profit': money(report.profit.abs())}),
    );
  }
  return out;
}
