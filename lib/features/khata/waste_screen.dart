import 'package:material_ui/material_ui.dart';

import '../../core/models/khata_entry.dart';
import '../../core/services/app_scope.dart';
import '../../core/services/lang_controller.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/records_ui.dart';
import 'entry_dialogs.dart';

class WasteScreen extends StatelessWidget {
  const WasteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    const orange = Color(0xFFE07A2F);
    return RecordsPage(
      title: 'Waste',
      subtitle: 'Track spoiled and damaged produce.',
      action: FilledButton.icon(onPressed: () => showRecordWasteDialog(context, store), icon: const Icon(Icons.add), label: const TrText('Add')),
      child: RecordList<KhataEntry>(
        items: store.entries.where((e) => e.isWaste).toList(),
        idOf: (e) => e.id,
        deleteTitle: 'Delete waste record?',
        deleteBody: 'This will permanently remove this waste record.',
        onDelete: (e) => store.deleteEntry(e.id),
        empty: const CenteredEmpty(icon: Icons.delete_outline_rounded, title: 'No waste records', subtitle: 'Record spoiled produce to track waste cost.'),
        tile: (e) => ListTile(
          onTap: () => showEditEntryDialog(context, store, e),
          leading: const IconBox(icon: Icons.delete_outline_rounded, color: orange),
          title: Text(e.itemName, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('${fmtQty(e.quantity)} ${tr(context, e.unit)} • ${fmtDateTime(context, e.date)}${e.note.isNotEmpty ? '\n${e.note}' : ''}'),
          isThreeLine: e.note.isNotEmpty,
          trailing: Text(fmtPkr(context, e.totalAmount, sign: '-'), style: const TextStyle(fontWeight: FontWeight.w800, color: orange)),
        ),
      ),
    );
  }
}
