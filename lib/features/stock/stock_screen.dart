import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/models/stock_item.dart';
import '../../core/services/app_scope.dart';
import '../../core/services/lang_controller.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/numbers.dart';
import '../../shared/widgets/form_dialog.dart';
import '../../shared/widgets/records_ui.dart';

class StockScreen extends StatelessWidget {
  const StockScreen({super.key, this.embedded = false});
  final bool embedded;

  Future<void> _addOrEdit(BuildContext context, [StockItem? item]) async {
    final stock = StockScope.of(context);
    final name = TextEditingController(text: item?.name);
    final qty = TextEditingController(text: item == null ? '' : numberText(item.quantity));
    String unit = item?.unit ?? 'kg';
    await showRecordForm(
      context,
      title: item == null ? 'Add Inventory' : 'Edit Item',
      controllers: [name, qty],
      note: 'Stock saved',
      fields: (context, _) => [
        TextInput(controller: name, label: 'Item *', required: true),
        // Zero is allowed: it means sold out.
        QuantityRow(controller: qty, unit: unit, allowZero: true, onUnit: (v) => unit = v),
      ],
      onSave: () {
        final q = parseNumber(qty.text) ?? 0;
        return item == null ? stock.add(name: name.text, quantity: q, unit: unit) : stock.update(item.copyWith(name: name.text.trim(), quantity: q, unit: unit));
      },
    );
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
              // Opened on its own, the title bar already says this.
              if (embedded) ...[
                Text(t(context, 'سٹاک', 'Stock'), style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
                const SizedBox(height: 4),
              ],
              Text(t(context, 'سبزیوں کا ریکارڈ رکھیں', 'Track your vegetable inventory'), style: const TextStyle(color: Color(0xFF6B7A71))),
            ])),
            const SizedBox(width: 8),
            EndSlot(child: FilledButton.icon(onPressed: () => _addOrEdit(context), icon: const Icon(Icons.add_rounded), label: Text(t(context, 'شامل کریں', 'Add')))),
          ]),
          const SizedBox(height: 16),
          Expanded(
            child: items.isEmpty
                ? const SingleChildScrollView(child: SurfaceCard(child: Padding(padding: EdgeInsets.all(24), child: EmptyState(icon: Icons.inventory_2_outlined, title: 'No stock items', subtitle: 'Add inventory items to keep track of your stock.'))))
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 84),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final item = items[i];
                      return SwipeToDelete(id: item.id, title: 'Delete {name}?', body: 'This will remove the stock item permanently.', args: {'name': item.name}, onDelete: () => stock.delete(item.id),
                        child: SurfaceCard(
                          child: ListTile(
                            leading: Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFFEAF6EE), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.inventory_2_outlined, color: AppColors.primary)),
                            title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text('${fmtQty(item.quantity)} ${tr(context, item.unit)}'),
                            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                              IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _addOrEdit(context, item)),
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
    if (embedded) return body;
    return Scaffold(appBar: AppBar(title: const TrText('Stock')), body: SafeArea(child: body));
  }
}
