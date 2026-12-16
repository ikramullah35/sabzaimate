import 'package:material_ui/material_ui.dart';

import '../../core/models/khata_entry.dart';
import '../../core/services/app_scope.dart';
import '../../core/services/lang_controller.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/records_ui.dart';
import 'entry_dialogs.dart';

class SalesScreen extends StatelessWidget {
  const SalesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return RecordsPage(
      title: 'Sales',
      subtitle: 'Track your daily sales.',
      action: FilledButton.icon(onPressed: () => showAddSaleDialog(context, store), icon: const Icon(Icons.add), label: const TrText('Add Sale')),
      child: RecordList<KhataEntry>(
        items: store.entries.where((e) => e.isSale).toList(),
        idOf: (e) => e.id,
        deleteTitle: 'Delete sale?',
        deleteBody: 'This will permanently remove this sale record.',
        onDelete: (e) => store.deleteEntry(e.id),
        empty: const CenteredEmpty(icon: Icons.point_of_sale_rounded, title: 'No sales yet', subtitle: 'Record sales to see them here.'),
        tile: (e) => ListTile(
          onTap: () => showEditEntryDialog(context, store, e),
          leading: const IconBox(icon: Icons.receipt_long_rounded),
          title: Text('${e.itemName} • ${store.customerById(e.customerId)?.name ?? tr(context, 'Customer')}', style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('${fmtQty(e.quantity)} ${tr(context, e.unit)} × ${fmtPkr(context, e.rate)}\n${fmtDateTime(context, e.date)}'),
          isThreeLine: true,
          trailing: AmountColumn(amount: e.totalAmount, status: e.status.label, open: e.udharAmount > 0),
        ),
      ),
    );
  }
}
