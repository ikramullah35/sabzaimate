import 'package:material_ui/material_ui.dart';

import '../../core/models/supplier.dart';
import '../../core/services/app_scope.dart';
import '../../core/services/khata_store.dart';
import '../../core/services/lang_controller.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/numbers.dart';
import '../../shared/widgets/form_dialog.dart';
import '../../shared/widgets/records_ui.dart';

/// Suppliers and what the shop owes each of them.
class SuppliersScreen extends StatelessWidget {
  const SuppliersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final payable = store.totalSupplierPayable;
    return RecordsPage(
      title: 'Suppliers',
      subtitle: 'What you still have to pay your suppliers.',
      action: FilledButton.icon(onPressed: () => showSupplierDialog(context, store), icon: const Icon(Icons.add), label: const TrText('Add')),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (payable > 0) ...[
          Text('${tr(context, 'You owe')}: ${fmtPkr(context, payable)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFFE07A2F))),
          const SizedBox(height: 12),
        ],
        Expanded(
          child: RecordList<Supplier>(
            items: store.suppliers,
            idOf: (s) => s.id,
            deleteTitle: 'Delete supplier?',
            deleteBody: 'This also removes all purchases from this supplier, so your profit figures will change.',
            onDelete: (s) => store.deleteSupplier(s.id),
            empty: const CenteredEmpty(icon: Icons.local_shipping_outlined, title: 'No suppliers yet', subtitle: 'Add the people you buy vegetables from.'),
            tile: (s) {
              final owed = store.payableForSupplier(s.id);
              return Column(children: [
                ListTile(
                  onTap: () => showSupplierDialog(context, store, existing: s),
                  leading: const IconBox(icon: Icons.local_shipping_outlined),
                  title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text([s.phone.isEmpty ? tr(context, 'No phone') : ltr(s.phone), if (s.address.isNotEmpty) s.address].join('\n')),
                  trailing: AmountColumn(amount: owed, status: owed > 0 ? 'Unpaid' : 'Clear', open: owed > 0),
                ),
                if (owed > 0)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8, bottom: 4),
                      child: TextButton.icon(onPressed: () => _pay(context, store, s, owed), icon: const Icon(Icons.payments_outlined, size: 18), label: const TrText('Record payment')),
                    ),
                  ),
              ]);
            },
          ),
        ),
      ]),
    );
  }
}

Future<void> _pay(BuildContext context, KhataStore store, Supplier supplier, double owed) async {
  final amount = TextEditingController(text: numberText(owed));
  await showRecordForm(
    context,
    title: 'Record payment',
    controllers: [amount],
    note: 'Payment saved',
    fields: (context, _) => [
      Text('${supplier.name} — ${fmtPkr(context, owed)}', style: const TextStyle(fontWeight: FontWeight.w700)),
      NumberInput(controller: amount, label: 'Amount ({cur}) *', max: () => owed),
      const TrText('The oldest unpaid purchases are settled first.', style: TextStyle(fontSize: 12, color: Color(0xFF7A8780))),
    ],
    onSave: () => store.paySupplier(supplier.id, parseNumber(amount.text) ?? 0),
  );
}

/// Adds a supplier, or edits [existing].
Future<void> showSupplierDialog(BuildContext context, KhataStore store, {Supplier? existing}) async {
  final name = TextEditingController(text: existing?.name);
  final phone = TextEditingController(text: existing?.phone);
  final address = TextEditingController(text: existing?.address);
  await showRecordForm(
    context,
    title: existing == null ? 'Add Supplier' : 'Edit Supplier',
    controllers: [name, phone, address],
    note: 'Supplier saved',
    fields: (context, _) => [
      TextInput(controller: name, label: 'Supplier name *', required: true),
      TextInput(controller: phone, label: 'Phone', phone: true),
      TextInput(controller: address, label: 'Address'),
    ],
    onSave: () => existing == null
        ? store.addSupplier(name: name.text, phone: phone.text, address: address.text)
        : store.updateSupplier(existing.copyWith(name: name.text.trim(), phone: phone.text.trim(), address: address.text.trim())),
  );
}
