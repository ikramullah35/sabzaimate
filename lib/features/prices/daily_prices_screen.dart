import 'package:material_ui/material_ui.dart';

import '../../core/services/app_scope.dart';
import '../../core/services/khata_store.dart';
import '../../core/services/lang_controller.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/numbers.dart';
import '../../shared/widgets/form_dialog.dart';
import '../../shared/widgets/records_ui.dart';

class DailyPricesScreen extends StatelessWidget {
  const DailyPricesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return RecordsPage(
      title: 'Daily Prices',
      subtitle: "Update today's vegetable and fruit prices.",
      action: FilledButton.icon(onPressed: () => _showPriceDialog(context, store), icon: const Icon(Icons.add), label: const TrText('Add')),
      child: RecordList<Map<String, dynamic>>(
        items: store.prices,
        idOf: (p) => p['itemName'] as String? ?? '',
        deleteTitle: 'Delete price?',
        deleteBody: 'Remove this price item.',
        onDelete: (p) => store.deletePrice(p['itemName'] as String? ?? ''),
        empty: const CenteredEmpty(
          icon: Icons.price_change_outlined,
          title: 'No prices set',
          subtitle: 'Add items to track daily buying and selling prices. Historical transactions keep their own prices.',
        ),
        tile: (p) => _tile(context, store, p),
      ),
    );
  }

  Widget _tile(BuildContext context, KhataStore store, Map<String, dynamic> p) {
    double? read(String key) => (p[key] as num?)?.toDouble();
    final sell = read('sellingPrice') ?? 0;
    final before = read('previousSellingPrice');
    final diff = before == null ? null : sell - before;
    final unit = tr(context, p['unit'] as String? ?? 'kg');
    final change = diff == null
        ? ''
        : diff == 0
            ? '\n${tr(context, 'No change')}'
            : '\n${diff > 0 ? '▲' : '▼'} ${fmtPkr(context, diff.abs())} ${tr(context, 'vs previous')}';
    return ListTile(
      onTap: () => _showPriceDialog(context, store, existing: p),
      leading: const IconBox(icon: Icons.price_change_outlined),
      title: Text(p['itemName'] as String? ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text('${tr(context, 'Buy')} ${fmtPkr(context, read('purchasePrice') ?? 0)} / $unit  •  ${tr(context, 'Sell')} ${fmtPkr(context, sell)} / $unit$change'),
      isThreeLine: true,
      trailing: const Icon(Icons.edit_outlined, size: 18),
    );
  }
}

Future<void> _showPriceDialog(BuildContext context, KhataStore store, {Map<String, dynamic>? existing}) async {
  TextEditingController saved(String key) {
    final v = existing?[key] as num?;
    return TextEditingController(text: v == null ? '' : numberText(v.toDouble()));
  }

  final name = TextEditingController(text: existing?['itemName'] as String?);
  final buy = saved('purchasePrice');
  final sell = saved('sellingPrice');
  String unit = existing?['unit'] as String? ?? 'kg';
  await showRecordForm(
    context,
    title: existing == null ? 'Add Price' : 'Update Price',
    controllers: [name, buy, sell],
    note: 'Price saved',
    fields: (context, _) => [
      TextInput(controller: name, label: 'Item *', required: true, enabled: existing == null),
      ChoiceInput(value: unit, label: 'Unit', options: itemUnits, onChanged: (v) => unit = v),
      NumberInput(controller: buy, label: 'Purchase price ({cur})', optional: true, allowZero: true),
      NumberInput(controller: sell, label: 'Selling price ({cur})', allowZero: true),
      const TrText('Updating prices will not change past transactions.', style: TextStyle(fontSize: 12, color: Color(0xFF7A8780))),
    ],
    onSave: () => store.upsertPrice(itemName: name.text, unit: unit, purchasePrice: parseNumber(buy.text) ?? 0, sellingPrice: parseNumber(sell.text) ?? 0),
  );
}
