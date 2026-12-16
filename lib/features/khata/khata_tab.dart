import 'package:material_ui/material_ui.dart';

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
                ? const SingleChildScrollView(child: SurfaceCard(child: Padding(padding: EdgeInsets.all(24), child: EmptyState(icon: Icons.receipt_long_outlined, title: 'No khata entries', subtitle: 'Add a sale, udhar or payment to start your records.'))))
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
                        child: SurfaceCard(child: ActivityTile(entry: e, customerName: customerName, onTap: () => showEditEntryDialog(context, store, e))),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
