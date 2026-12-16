import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/models/customer.dart';
import '../../core/models/khata_entry.dart';
import '../../core/services/khata_store.dart';
import '../../core/services/lang_controller.dart';
import '../../core/services/voice_command_parser.dart';
import '../../core/utils/numbers.dart';
import '../../shared/widgets/form_dialog.dart';
import '../../shared/widgets/photo_box.dart';

TextEditingController _number(double? v, [String fallback = '']) => TextEditingController(text: v == null ? fallback : numberText(v));

double _read(TextEditingController c) => parseNumber(c.text) ?? 0;

/// Offers to add the first customer. Returns whether there is one now.
Future<bool> _needCustomer(BuildContext context, KhataStore store) async {
  if (store.customers.isNotEmpty) return true;
  final go = await confirmDialog(context, 'No customer yet', 'Add a customer first. Add now?');
  if (go == true && context.mounted) await showAddCustomerDialog(context, store);
  return context.mounted && store.customers.isNotEmpty;
}

/// The customer to start with: the given one, or one named in the command.
String? _customerFor(KhataStore store, String? preset, VoiceIntent? voice) {
  final said = voice?.rawText?.toLowerCase() ?? '';
  final named = store.customers.where((c) => c.name.trim().length > 2 && said.contains(c.name.trim().toLowerCase())).firstOrNull;
  return CustomerInput.initial(store, preset ?? named?.id);
}

Future<void> showAddCustomerDialog(BuildContext context, KhataStore store, {Customer? existing}) async {
  final name = TextEditingController(text: existing?.name);
  final phone = TextEditingController(text: existing?.phone);
  final address = TextEditingController(text: existing?.address);
  String? photo = existing?.photoData;
  await showRecordForm(
    context,
    title: existing == null ? 'Add Customer' : 'Edit Customer',
    controllers: [name, phone, address],
    note: 'Customer saved',
    fields: (context, refresh) => [
      PhotoEditor(
        data: photo,
        icon: Icons.person_outline_rounded,
        circle: true,
        onChanged: (v) {
          photo = v;
          refresh();
        },
      ),
      TextInput(controller: name, label: 'Customer name *', required: true),
      TextInput(controller: phone, label: 'Phone', phone: true),
      TextInput(controller: address, label: 'Address'),
    ],
    onSave: () => existing == null
        ? store.addCustomer(name: name.text, phone: phone.text, address: address.text, photoData: photo)
        : store.updateCustomer(existing.copyWith(name: name.text.trim(), phone: phone.text.trim(), address: address.text.trim(), photoData: photo)),
  );
}

/// Adds a sale, or edits [existing].
Future<void> showAddSaleDialog(BuildContext context, KhataStore store, {String? presetCustomerId, VoiceIntent? voiceIntent, KhataEntry? existing}) async {
  if (!await _needCustomer(context, store) || !context.mounted) return;
  String? customerId = _customerFor(store, existing?.customerId ?? presetCustomerId, voiceIntent);
  final item = TextEditingController(text: existing?.itemName ?? voiceIntent?.text('item'));
  final qty = _number(existing?.quantity ?? voiceIntent?.number('qty'), '1');
  final rate = _number(existing?.rate ?? voiceIntent?.number('rate'));
  final paid = TextEditingController(text: existing?.status == PaymentStatus.partial ? numberText(existing!.paidAmount) : '');
  final note = TextEditingController(text: existing?.note);
  String unit = existing?.unit ?? voiceIntent?.unit ?? 'kg';
  PaymentStatus status = existing?.status ?? PaymentStatus.values.asNameMap()[voiceIntent?.text('payStatus')] ?? PaymentStatus.paid;
  DateTime date = existing?.date ?? DateTime.now();
  double total() => _read(qty) * _read(rate);

  await showRecordForm(
    context,
    title: existing == null ? 'Add Sale' : 'Edit Entry',
    controllers: [item, qty, rate, paid, note],
    note: 'Sale saved',
    fields: (context, refresh) => [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: CustomerInput(
            store: store,
            value: customerId,
            onChanged: (v) {
              customerId = v;
              refresh();
            },
          ),
        ),
        IconButton(
          tooltip: tr(context, 'Add Customer'),
          icon: const Icon(Icons.person_add_alt_1_rounded, color: AppColors.primary),
          onPressed: () async {
            final before = {for (final c in store.customers) c.id};
            await showAddCustomerDialog(context, store);
            final added = store.customers.where((c) => !before.contains(c.id)).firstOrNull;
            if (added != null) customerId = added.id;
            refresh();
          },
        ),
      ]),
      TextInput(controller: item, label: 'Item *', required: true),
      if (store.prices.isNotEmpty)
        SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: store.prices.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, i) {
              final p = store.prices[i];
              final name = p['itemName'] as String? ?? '';
              return ActionChip(
                label: Text(name, style: const TextStyle(fontSize: 12.5)),
                onPressed: () {
                  item.text = name;
                  final price = (p['sellingPrice'] as num?)?.toDouble() ?? 0;
                  if (price > 0) rate.text = numberText(price);
                  if (itemUnits.contains(p['unit'])) unit = p['unit'] as String;
                  refresh();
                },
              );
            },
          ),
        ),
      QuantityRow(
        controller: qty,
        unit: unit,
        onChanged: refresh,
        onUnit: (v) {
          unit = v;
          refresh();
        },
      ),
      NumberInput(controller: rate, label: 'Rate ({cur})', allowZero: true, onChanged: refresh),
      TotalLine(total()),
      ChoiceInput(
        value: status.label,
        label: 'Payment status',
        options: [for (final s in PaymentStatus.values) s.label],
        onChanged: (v) {
          status = PaymentStatus.values.firstWhere((s) => s.label == v);
          refresh();
        },
      ),
      if (status == PaymentStatus.partial) NumberInput(key: const Key('paidNow'), controller: paid, label: 'Paid now ({cur})', max: total),
      TextInput(controller: note, label: 'Note (optional)', maxLength: 1000),
      DateInput(
        value: date,
        onChanged: (v) {
          date = v;
          refresh();
        },
      ),
    ],
    onSave: () {
      if (existing == null) {
        return store.addSale(customerId: customerId!, itemName: item.text, quantity: _read(qty), unit: unit, rate: _read(rate), paidAmount: _read(paid), status: status, note: note.text, date: date);
      }
      final (amount, settled) = KhataStore.settle(total(), _read(paid), status);
      return store.updateEntry(existing.copyWith(
        customerId: customerId,
        itemName: item.text.trim(),
        quantity: _read(qty),
        unit: unit,
        rate: _read(rate),
        totalAmount: total(),
        paidAmount: amount,
        status: settled,
        note: note.text.trim(),
        date: date,
      ));
    },
  );
}

Future<void> showAddUdharDialog(BuildContext context, KhataStore store, {String? presetCustomerId, VoiceIntent? voiceIntent}) async {
  if (!await _needCustomer(context, store) || !context.mounted) return;
  String? customerId = _customerFor(store, presetCustomerId, voiceIntent);
  final item = TextEditingController(text: voiceIntent?.text('item'));
  final amount = _number(voiceIntent?.number('amount') ?? voiceIntent?.number('total'));
  final note = TextEditingController();
  DateTime date = DateTime.now();
  await showRecordForm(
    context,
    title: 'Add Udhar',
    controllers: [item, amount, note],
    note: 'Udhar saved',
    fields: (context, refresh) => [
      CustomerInput(store: store, value: customerId, onChanged: (v) => customerId = v),
      TextInput(controller: item, label: 'Item/reason'),
      NumberInput(controller: amount, label: 'Amount ({cur}) *'),
      TextInput(controller: note, label: 'Note (optional)', maxLength: 1000),
      DateInput(
        value: date,
        onChanged: (v) {
          date = v;
          refresh();
        },
      ),
    ],
    onSave: () => store.addUdhar(customerId: customerId!, itemName: item.text, amount: _read(amount), note: note.text, date: date),
  );
}

/// Records money from a customer, or edits [existing].
Future<void> showReceivePaymentDialog(BuildContext context, KhataStore store, {String? presetCustomerId, VoiceIntent? voiceIntent, KhataEntry? existing}) async {
  if (!await _needCustomer(context, store) || !context.mounted) return;
  String? customerId = _customerFor(store, existing?.customerId ?? presetCustomerId, voiceIntent);
  final amount = _number(existing?.paidAmount ?? voiceIntent?.number('amount') ?? voiceIntent?.number('total'));
  final note = TextEditingController(text: existing?.note);
  DateTime date = existing?.date ?? DateTime.now();
  await showRecordForm(
    context,
    title: existing == null ? 'Receive Payment' : 'Edit Payment',
    controllers: [amount, note],
    note: 'Payment saved',
    fields: (context, refresh) => [
      CustomerInput(store: store, value: customerId, showBalance: true, onChanged: (v) => customerId = v),
      NumberInput(controller: amount, label: 'Amount ({cur}) *'),
      TextInput(controller: note, label: 'Note (optional)', maxLength: 1000),
      DateInput(
        value: date,
        onChanged: (v) {
          date = v;
          refresh();
        },
      ),
    ],
    onSave: () {
      final a = _read(amount);
      return existing == null
          ? store.addPayment(customerId: customerId!, amount: a, note: note.text, date: date)
          : store.updateEntry(existing.copyWith(customerId: customerId, rate: a, totalAmount: a, paidAmount: a, note: note.text.trim(), date: date));
    },
  );
}

/// Records spoiled goods, or edits [existing].
Future<void> showRecordWasteDialog(BuildContext context, KhataStore store, {VoiceIntent? voiceIntent, KhataEntry? existing}) async {
  final item = TextEditingController(text: existing?.itemName ?? voiceIntent?.text('item'));
  final qty = _number(existing?.quantity ?? voiceIntent?.number('qty'), '1');
  final amount = _number(existing?.totalAmount ?? voiceIntent?.number('amount'));
  final note = TextEditingController(text: existing?.note);
  String unit = existing?.unit ?? voiceIntent?.unit ?? 'kg';
  DateTime date = existing?.date ?? DateTime.now();
  await showRecordForm(
    context,
    title: existing == null ? 'Record Waste' : 'Edit Waste Record',
    controllers: [item, qty, amount, note],
    note: 'Waste saved',
    fields: (context, refresh) => [
      TextInput(controller: item, label: 'Item *', required: true),
      QuantityRow(controller: qty, unit: unit, onUnit: (v) => unit = v),
      NumberInput(controller: amount, label: 'Waste cost ({cur}) *'),
      TextInput(controller: note, label: 'Note (optional)', maxLength: 1000),
      DateInput(
        value: date,
        onChanged: (v) {
          date = v;
          refresh();
        },
      ),
    ],
    onSave: () {
      final q = _read(qty);
      final a = _read(amount);
      return existing == null
          ? store.addWaste(itemName: item.text, quantity: q, unit: unit, amount: a, note: note.text, date: date)
          : store.updateEntry(existing.copyWith(itemName: item.text.trim(), quantity: q, unit: unit, totalAmount: a, rate: a / q, note: note.text.trim(), date: date));
    },
  );
}

Future<void> showEditEntryDialog(BuildContext context, KhataStore store, KhataEntry entry) {
  if (entry.isPayment) return showReceivePaymentDialog(context, store, existing: entry);
  if (entry.isWaste) return showRecordWasteDialog(context, store, existing: entry);
  return showAddSaleDialog(context, store, existing: entry);
}
