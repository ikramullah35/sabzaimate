import 'package:material_ui/material_ui.dart';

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
                ? const SingleChildScrollView(child: SurfaceCard(child: Padding(padding: EdgeInsets.all(24), child: EmptyState(icon: Icons.inventory_2_outlined, title: 'No stock items', subtitle: 'Add inventory items to keep track of your stock.'))))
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
                        child: SurfaceCard(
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
