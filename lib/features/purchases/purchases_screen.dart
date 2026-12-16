import 'package:material_ui/material_ui.dart';

import '../../core/models/purchase_record.dart';
import '../../core/services/app_scope.dart';
import '../../core/services/khata_store.dart';
import '../../core/services/lang_controller.dart';
import '../../core/services/voice_command_parser.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/numbers.dart';
import '../../shared/widgets/form_dialog.dart';
import '../../shared/widgets/records_ui.dart';
import 'suppliers_screen.dart';

class PurchasesScreen extends StatelessWidget {
  const PurchasesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return RecordsPage(
      title: 'Purchases',
      subtitle: 'Track vegetables purchased from suppliers.',
      action: Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 8, children: [
        OutlinedButton.icon(
          key: const Key('openSuppliers'),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SuppliersScreen())),
          icon: const Icon(Icons.local_shipping_outlined, size: 18),
          label: const TrText('Suppliers'),
        ),
        FilledButton.icon(onPressed: () => showPurchaseDialog(context, store), icon: const Icon(Icons.add), label: const TrText('Add')),
      ]),
      child: RecordList<PurchaseRecord>(
        items: store.purchases,
        idOf: (p) => p.id,
        deleteTitle: 'Delete purchase?',
        deleteBody: 'This will remove the purchase record.',
        onDelete: (p) => store.deletePurchase(p.id),
        empty: const CenteredEmpty(icon: Icons.shopping_bag_outlined, title: 'No purchases yet', subtitle: 'Record supplier purchases to track your costs and what you owe.'),
        tile: (p) => ListTile(
          onTap: () => showPurchaseDialog(context, store, existing: p),
          leading: const IconBox(icon: Icons.shopping_bag_outlined),
          title: Text('${p.itemName} • ${store.supplierById(p.supplierId)?.name ?? tr(context, 'Supplier')}', style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('${fmtQty(p.quantity)} ${tr(context, p.unit)} × ${fmtPkr(context, p.unitPrice)}\n${fmtDateTime(context, p.date)}'),
          isThreeLine: true,
          trailing: AmountColumn(amount: p.totalAmount, status: p.paymentStatus, open: p.remaining > 0),
        ),
      ),
    );
  }
}

/// Adds a purchase, or edits [existing].
Future<void> showPurchaseDialog(BuildContext context, KhataStore store, {PurchaseRecord? existing, VoiceIntent? voiceIntent}) async {
  if (store.suppliers.isEmpty) {
    final go = await confirmDialog(context, 'No supplier yet', 'Add a supplier first. Add now?');
    if (go == true && context.mounted) await showSupplierDialog(context, store);
    if (!context.mounted || store.suppliers.isEmpty) return;
  }
  String? supplierId = store.supplierById(existing?.supplierId ?? '')?.id ?? (store.suppliers.length == 1 ? store.suppliers.single.id : null);
  TextEditingController number(double? v, [String fallback = '']) => TextEditingController(text: v == null ? fallback : numberText(v));
  final item = TextEditingController(text: existing?.itemName ?? voiceIntent?.text('item'));
  final qty = number(existing?.quantity ?? voiceIntent?.number('qty'), '1');
  final price = number(existing?.unitPrice ?? voiceIntent?.number('rate'));
  final paid = number(existing?.amountPaid);
  final note = TextEditingController(text: existing?.note);
  String unit = existing?.unit ?? voiceIntent?.unit ?? 'kg';
  DateTime date = existing?.date ?? DateTime.now();
  double read(TextEditingController c) => parseNumber(c.text) ?? 0;
  double total() => read(qty) * read(price);

  await showRecordForm(
    context,
    title: existing == null ? 'Add Purchase' : 'Edit Purchase',
    controllers: [item, qty, price, paid, note],
    note: 'Purchase saved',
    fields: (context, refresh) => [
      DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: supplierId,
        decoration: const InputDecoration(label: TrLabel('Supplier')),
        items: [for (final s in store.suppliers) DropdownMenuItem(value: s.id, child: Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis))],
        onChanged: (v) => supplierId = v,
        validator: (v) => v == null ? tr(context, 'Choose a supplier.') : null,
      ),
      TextInput(controller: item, label: 'Item *', required: true),
      QuantityRow(
        controller: qty,
        unit: unit,
        onChanged: refresh,
        onUnit: (v) {
          unit = v;
          refresh();
        },
      ),
      NumberInput(controller: price, label: 'Purchase price per unit ({cur})', allowZero: true, onChanged: refresh),
      TotalLine(total()),
      NumberInput(controller: paid, label: 'Amount paid now ({cur})', optional: true, allowZero: true, max: total),
      TextInput(controller: note, label: 'Note (optional)', maxLength: 1000),
      DateInput(
        value: date,
        onChanged: (v) {
          date = v;
          refresh();
        },
      ),
    ],
    onSave: () => existing == null
        ? store.addPurchase(supplierId: supplierId!, itemName: item.text, quantity: read(qty), unit: unit, unitPrice: read(price), amountPaid: read(paid), note: note.text, date: date)
        : store.updatePurchase(existing.copyWith(
            supplierId: supplierId,
            itemName: item.text.trim(),
            quantity: read(qty),
            unit: unit,
            unitPrice: read(price),
            totalAmount: total(),
            amountPaid: read(paid).clamp(0.0, total()).toDouble(),
            note: note.text.trim(),
            date: date,
          )),
  );
}
