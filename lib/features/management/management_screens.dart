import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/models/khata_entry.dart';
import '../../core/models/supplier.dart';
import '../../core/services/app_scope.dart';
import '../../core/services/khata_store.dart';
import '../../core/services/lang_controller.dart';
import '../../core/utils/formatters.dart';
import '../home/home_screen.dart';

// ---------------------------------------------------------------------------
// Shared layout wrapper
// ---------------------------------------------------------------------------

class _Page extends StatelessWidget {
  const _Page({
    required this.title,
    required this.subtitle,
    required this.child,
    this.action,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TrText(
                      subtitle,
                      style: const TextStyle(color: Color(0xFF6B7A71)),
                    ),
                  ),
                  if (action != null) Flexible(child: action!),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Shared UI components
// ---------------------------------------------------------------------------

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: s.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: s.outlineVariant),
      ),
      child: child,
    );
  }
}

class _IconBox extends StatelessWidget {
  const _IconBox({required this.icon, this.color = AppColors.primary});
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 42, color: AppColors.primary),
            const SizedBox(height: 10),
            TrText(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            TrText(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

Widget _dismissBackground() => Builder(
      builder: (context) => Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: 20),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.red),
      ),
    );

// ---------------------------------------------------------------------------
// Purchases
// ---------------------------------------------------------------------------

class PurchasesScreen extends StatelessWidget {
  const PurchasesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final items = store.purchases;
    return _Page(
      title: 'Purchases',
      subtitle: 'Track vegetables purchased from suppliers.',
      action: Wrap(
        alignment: WrapAlignment.end,
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: () => _showAddSupplier(context, store),
            icon: const Icon(Icons.person_add_outlined, size: 18),
            label: const TrText('Supplier'),
          ),
          FilledButton.icon(
            onPressed: () => _showAddPurchase(context, store),
            icon: const Icon(Icons.add),
            label: const TrText('Add'),
          ),
        ],
      ),
      child: items.isEmpty
          ? const _Empty(
              icon: Icons.shopping_bag_outlined,
              title: 'No purchases yet',
              subtitle: 'Record supplier purchases to track stock and costs.',
            )
          : ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final p = items[i];
                final s = store.supplierById(p.supplierId);
                return Dismissible(
                  key: ValueKey(p.id),
                  direction: DismissDirection.endToStart,
                  background: _dismissBackground(),
                  confirmDismiss: (_) => confirmDialog(
                    context,
                    'Delete purchase?',
                    'This will remove the purchase record.',
                  ),
                  onDismissed: (_) => store.deletePurchase(p.id),
                  child: _Card(
                    child: ListTile(
                      leading: const _IconBox(icon: Icons.shopping_bag_outlined),
                      title: Text(
                        '${p.itemName} • ${s?.name ?? tr(context, 'Supplier')}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${fmtQty(p.quantity)} ${tr(context, p.unit)} × ${fmtPkr(context, p.unitPrice)}\n${fmtDateTime(context, p.date)}',
                      ),
                      isThreeLine: true,
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            fmtPkr(context, p.totalAmount),
                            style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
                          ),
                          TrText(p.paymentStatus,
                            style: TextStyle(
                              fontSize: 11,
                              color: p.remaining > 0 ? const Color(0xFFE07A2F) : AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

Future<void> _showAddPurchase(BuildContext context, KhataStore store) async {
  if (store.suppliers.isEmpty) {
    final go = await confirmDialog(context, 'No supplier yet', 'Add a supplier first. Add now?');
    if (go == true) {
      if (!context.mounted) return;
      await _showAddSupplier(context, store);
    }
    if (!context.mounted || store.suppliers.isEmpty) return;
  }

  String supplierId = store.suppliers.first.id;
  final item = TextEditingController();
  final qty = TextEditingController(text: '1');
  final price = TextEditingController();
  final paid = TextEditingController();
  final note = TextEditingController();
  String unit = 'kg';
  DateTime date = DateTime.now();

  if (!context.mounted) return;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setD) {
        double total() =>
            (double.tryParse(qty.text.trim()) ?? 0) * (double.tryParse(price.text.trim()) ?? 0);
        return AlertDialog(
          title: const TrText('Add Purchase'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: supplierId,
                  decoration: const InputDecoration(label: TrLabel('Supplier')),
                  items: store.suppliers
                      .map((s) => DropdownMenuItem<String>(value: s.id, child: Text(s.name)))
                      .toList(),
                  onChanged: (v) => setD(() => supplierId = v ?? supplierId),
                ),
                const SizedBox(height: 10),
                TextField(controller: item, decoration: const InputDecoration(label: TrLabel('Item name *'))),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: qty,
                        decoration: const InputDecoration(label: TrLabel('Quantity')),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (_) => setD(() {}),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: unit,
                        decoration: const InputDecoration(label: TrLabel('Unit')),
                        items: const ['kg', 'g', 'man', 'dozen', 'piece', 'bundle']
                            .map((u) => DropdownMenuItem<String>(value: u, child: TrText(u)))
                            .toList(),
                        onChanged: (v) => setD(() => unit = v ?? unit),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: price,
                  decoration: const InputDecoration(label: TrLabel('Purchase price per unit ({cur})')),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setD(() {}),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    'Total: ${fmtPkr(context, total())}',
                    style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: paid,
                  decoration: const InputDecoration(label: TrLabel('Amount paid now ({cur})')),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: 10),
                TextField(controller: note, decoration: const InputDecoration(label: TrLabel('Note (optional)'))),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (picked == null) return;
                    if (!context.mounted) return;
                    final t = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(date),
                    );
                    setD(() => date = DateTime(
                      picked.year, picked.month, picked.day,
                      t?.hour ?? date.hour, t?.minute ?? date.minute,
                    ));
                  },
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(fmtDateTime(context, date)),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const TrText('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const TrText('Save'),
            ),
          ],
        );
      },
    ),
  );

  if (ok != true) return;
  final q = double.tryParse(qty.text.trim()) ?? 0;
  final pr = double.tryParse(price.text.trim()) ?? 0;
  final ap = double.tryParse(paid.text.trim()) ?? 0;
  if (item.text.trim().isEmpty || q <= 0 || pr < 0) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: TrText('Enter valid item, quantity and price.')),
      );
    }
    return;
  }
  await store.addPurchase(
    supplierId: supplierId,
    itemName: item.text,
    quantity: q,
    unit: unit,
    unitPrice: pr,
    amountPaid: ap,
    note: note.text,
    date: date,
  );
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: TrText('Purchase saved')));
  }
}

Future<void> _showAddSupplier(BuildContext context, KhataStore store, {Supplier? existing}) async {
  final name = TextEditingController(text: existing?.name ?? '');
  final phone = TextEditingController(text: existing?.phone ?? '');
  final address = TextEditingController(text: existing?.address ?? '');

  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: TrText(existing == null ? 'Add Supplier' : 'Edit Supplier'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: name,
            decoration: const InputDecoration(label: TrLabel('Supplier name *')),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: phone,
            decoration: const InputDecoration(label: TrLabel('Phone')),
            keyboardType: TextInputType.phone, textDirection: TextDirection.ltr,
          ),
          const SizedBox(height: 10),
          TextField(controller: address, decoration: const InputDecoration(label: TrLabel('Address'))),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const TrText('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const TrText('Save'),
        ),
      ],
    ),
  );

  if (ok != true || name.text.trim().isEmpty) return;
  if (existing == null) {
    await store.addSupplier(name: name.text, phone: phone.text, address: address.text);
  } else {
    await store.updateSupplier(
      existing.copyWith(
        name: name.text.trim(),
        phone: phone.text.trim(),
        address: address.text.trim(),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sales
// ---------------------------------------------------------------------------

class SalesScreen extends StatelessWidget {
  const SalesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final items = store.entries.where((e) => e.isSale).toList();
    return _Page(
      title: 'Sales',
      subtitle: 'Track your daily sales.',
      action: FilledButton.icon(
        onPressed: () => showAddSaleDialog(context, store),
        icon: const Icon(Icons.add),
        label: const TrText('Add Sale'),
      ),
      child: items.isEmpty
          ? const _Empty(
              icon: Icons.point_of_sale_rounded,
              title: 'No sales yet',
              subtitle: 'Record sales to see them here.',
            )
          : ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final e = items[i];
                final customerName = store.customerById(e.customerId)?.name ?? tr(context, 'Customer');
                return Dismissible(
                  key: ValueKey(e.id),
                  direction: DismissDirection.endToStart,
                  background: _dismissBackground(),
                  confirmDismiss: (_) => confirmDialog(
                    context,
                    'Delete sale?',
                    'This will permanently remove this sale record.',
                  ),
                  onDismissed: (_) => store.deleteEntry(e.id),
                  child: _Card(
                    child: ListTile(
                      leading: const _IconBox(icon: Icons.receipt_long_rounded),
                      title: Text(
                        '${e.itemName} • $customerName',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${fmtQty(e.quantity)} ${tr(context, e.unit)} × ${fmtPkr(context, e.rate)}\n${fmtDateTime(context, e.date)}',
                      ),
                      isThreeLine: true,
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            fmtPkr(context, e.totalAmount),
                            style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
                          ),
                          TrText(e.status.label,
                            style: TextStyle(
                              fontSize: 11,
                              color: e.udharAmount > 0 ? const Color(0xFFE07A2F) : AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

// ---------------------------------------------------------------------------
// Waste
// ---------------------------------------------------------------------------

class WasteScreen extends StatelessWidget {
  const WasteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final items = store.entries.where((e) => e.isWaste).toList();
    return _Page(
      title: 'Waste',
      subtitle: 'Track spoiled and damaged produce.',
      action: FilledButton.icon(
        onPressed: () => showRecordWasteDialog(context, store),
        icon: const Icon(Icons.add),
        label: const TrText('Add'),
      ),
      child: items.isEmpty
          ? const _Empty(
              icon: Icons.delete_outline_rounded,
              title: 'No waste records',
              subtitle: 'Record spoiled produce to track waste cost.',
            )
          : ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final e = items[i];
                return Dismissible(
                  key: ValueKey(e.id),
                  direction: DismissDirection.endToStart,
                  background: _dismissBackground(),
                  confirmDismiss: (_) => confirmDialog(
                    context,
                    'Delete waste record?',
                    'This will permanently remove this waste record.',
                  ),
                  onDismissed: (_) => store.deleteEntry(e.id),
                  child: _Card(
                    child: ListTile(
                      leading: const _IconBox(
                        icon: Icons.delete_outline_rounded,
                        color: Color(0xFFE07A2F),
                      ),
                      title: Text(e.itemName, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(
                        '${fmtQty(e.quantity)} ${tr(context, e.unit)} • ${fmtDateTime(context, e.date)}'
                        '${e.note.isNotEmpty ? '\n${e.note}' : ''}',
                      ),
                      isThreeLine: e.note.isNotEmpty,
                      trailing: Text(
                        fmtPkr(context, e.totalAmount, sign: '-'),
                        style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFFE07A2F)),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

// ---------------------------------------------------------------------------
// Expenses
// ---------------------------------------------------------------------------

class ExpensesScreen extends StatelessWidget {
  const ExpensesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final items = store.expenses;
    return _Page(
      title: 'Expenses',
      subtitle: 'Track shop rent, transport, utilities and more.',
      action: FilledButton.icon(
        onPressed: () => _showAddExpense(context, store),
        icon: const Icon(Icons.add),
        label: const TrText('Add'),
      ),
      child: items.isEmpty
          ? const _Empty(
              icon: Icons.account_balance_wallet_outlined,
              title: 'No expenses yet',
              subtitle: 'Add business expenses to include in profit calculations.',
            )
          : ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final e = items[i];
                return Dismissible(
                  key: ValueKey(e.id),
                  direction: DismissDirection.endToStart,
                  background: _dismissBackground(),
                  confirmDismiss: (_) => confirmDialog(
                    context,
                    'Delete expense?',
                    'This will remove the expense record.',
                  ),
                  onDismissed: (_) => store.deleteExpense(e.id),
                  child: _Card(
                    child: ListTile(
                      leading: const _IconBox(icon: Icons.payments_outlined),
                      title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${tr(context, e.category)} • ${tr(context, e.paymentMethod)}\n${fmtDateTime(context, e.date)}'),
                      isThreeLine: true,
                      trailing: Text(
                        fmtPkr(context, e.amount),
                        style: TextStyle(fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

Future<void> _showAddExpense(BuildContext context, KhataStore store) async {
  final title = TextEditingController();
  final amount = TextEditingController();
  final note = TextEditingController();
  String category = 'Other';
  String method = 'Cash';
  DateTime date = DateTime.now();

  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setD) => AlertDialog(
        title: const TrText('Add Expense'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                decoration: const InputDecoration(label: TrLabel('Expense title *')),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: category,
                decoration: const InputDecoration(label: TrLabel('Category')),
                items: const ['Rent', 'Transport', 'Electricity', 'Labour', 'Packaging', 'Other']
                    .map((c) => DropdownMenuItem<String>(value: c, child: TrText(c)))
                    .toList(),
                onChanged: (v) => setD(() => category = v ?? category),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amount,
                decoration: const InputDecoration(label: TrLabel('Amount ({cur}) *')),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: method,
                decoration: const InputDecoration(label: TrLabel('Payment method')),
                items: const ['Cash', 'Bank', 'Other']
                    .map((m) => DropdownMenuItem<String>(value: m, child: TrText(m)))
                    .toList(),
                onChanged: (v) => setD(() => method = v ?? method),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: note,
                decoration: const InputDecoration(label: TrLabel('Note (optional)')),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (picked == null) return;
                  if (!context.mounted) return;
                  final t = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.fromDateTime(date),
                  );
                  setD(() => date = DateTime(
                    picked.year, picked.month, picked.day,
                    t?.hour ?? date.hour, t?.minute ?? date.minute,
                  ));
                },
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(fmtDateTime(context, date)),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const TrText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const TrText('Save'),
          ),
        ],
      ),
    ),
  );

  if (ok != true) return;
  final a = double.tryParse(amount.text.trim()) ?? 0;
  if (title.text.trim().isEmpty || a <= 0) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: TrText('Enter valid title and amount.')),
      );
    }
    return;
  }
  await store.addExpense(
    title: title.text,
    category: category,
    amount: a,
    paymentMethod: method,
    note: note.text,
    date: date,
  );
}

// ---------------------------------------------------------------------------
// Daily Prices
// ---------------------------------------------------------------------------

class DailyPricesScreen extends StatelessWidget {
  const DailyPricesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final items = store.prices;
    return _Page(
      title: 'Daily Prices',
      subtitle: "Update today's vegetable and fruit prices.",
      action: FilledButton.icon(
        onPressed: () => _showAddPrice(context, store),
        icon: const Icon(Icons.add),
        label: const TrText('Add'),
      ),
      child: items.isEmpty
          ? const _Empty(
              icon: Icons.price_change_outlined,
              title: 'No prices set',
              subtitle:
                  'Add items to track daily buying and selling prices. Historical transactions keep their own prices.',
            )
          : ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final p = items[i];
                final prev = (p['previousSellingPrice'] as num?)?.toDouble();
                final sell = (p['sellingPrice'] as num?)?.toDouble() ?? 0;
                final buy = (p['purchasePrice'] as num?)?.toDouble() ?? 0;
                final name = p['itemName'] as String? ?? '';
                final unit = p['unit'] as String? ?? 'kg';
                final diff = prev == null ? null : sell - prev;
                return Dismissible(
                  key: ValueKey(name),
                  direction: DismissDirection.endToStart,
                  background: _dismissBackground(),
                  confirmDismiss: (_) => confirmDialog(context, 'Delete price?', 'Remove this price item.'),
                  onDismissed: (_) => store.deletePrice(name),
                  child: _Card(
                    child: ListTile(
                      leading: const _IconBox(icon: Icons.price_change_outlined),
                      title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(
                        '${tr(context, 'Buy')} ${fmtPkr(context, buy)} / ${tr(context, unit)}  •  ${tr(context, 'Sell')} ${fmtPkr(context, sell)} / ${tr(context, unit)}'
                        '${diff == null ? '' : (diff == 0 ? '\n${tr(context, 'No change')}' : '\n${diff > 0 ? '▲' : '▼'} ${fmtPkr(context, diff.abs())} ${tr(context, 'vs previous')}')}',
                      ),
                      isThreeLine: true,
                      trailing: IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _showAddPrice(context, store, existing: p),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

Future<void> _showAddPrice(BuildContext context, KhataStore store, {Map<String, dynamic>? existing}) async {
  final name = TextEditingController(text: existing?['itemName'] as String? ?? '');
  final buy = TextEditingController(text: (existing?['purchasePrice'] as num?)?.toString() ?? '');
  final sell = TextEditingController(text: (existing?['sellingPrice'] as num?)?.toString() ?? '');
  String unit = existing?['unit'] as String? ?? 'kg';

  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setD) => AlertDialog(
        title: TrText(existing == null ? 'Add Price' : 'Update Price'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                enabled: existing == null,
                decoration: const InputDecoration(label: TrLabel('Item name *')),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: unit,
                decoration: const InputDecoration(label: TrLabel('Unit')),
                items: const ['kg', 'g', 'man', 'dozen', 'piece', 'bundle']
                    .map((u) => DropdownMenuItem<String>(value: u, child: TrText(u)))
                    .toList(),
                onChanged: (v) => setD(() => unit = v ?? unit),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: buy,
                decoration: const InputDecoration(label: TrLabel('Purchase price ({cur})')),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: sell,
                decoration: const InputDecoration(label: TrLabel('Selling price ({cur})')),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 8),
              const TrText(
                'Updating prices will not change past transactions.',
                style: TextStyle(fontSize: 12, color: Color(0xFF7A8580)),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const TrText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const TrText('Save'),
          ),
        ],
      ),
    ),
  );

  if (ok != true) return;
  if (name.text.trim().isEmpty) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: TrText('Item name is required.')));
    }
    return;
  }
  final b = double.tryParse(buy.text.trim()) ?? 0;
  final s = double.tryParse(sell.text.trim()) ?? 0;
  await store.upsertPrice(itemName: name.text, unit: unit, purchasePrice: b, sellingPrice: s);
}

// ---------------------------------------------------------------------------
// Search
// ---------------------------------------------------------------------------

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final query = q.toLowerCase().trim();
    final customers =
        store.customers.where((c) => '${c.name} ${c.phone}'.toLowerCase().contains(query)).toList();
    final suppliers =
        store.suppliers.where((s) => '${s.name} ${s.phone}'.toLowerCase().contains(query)).toList();
    final entries =
        store.entries.where((e) => '${e.itemName} ${e.note}'.toLowerCase().contains(query)).toList();
    final purchases =
        store.purchases.where((p) => p.itemName.toLowerCase().contains(query)).toList();

    Widget section(String title, List<Widget> children) {
      if (children.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: TrText(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFF5E6E66),
                fontSize: 13,
              ),
            ),
          ),
          ...children,
          const SizedBox(height: 6),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: const TrText('Search')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hint: TrLabel('Search customers, suppliers, items, transactions...'),
              ),
              onChanged: (v) => setState(() => q = v),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: query.isEmpty
                  ? const _Empty(
                      icon: Icons.search_rounded,
                      title: 'Search your business',
                      subtitle:
                          'Find customers, suppliers, sales, purchases and items.',
                    )
                  : ListView(
                      children: [
                        section(
                          'Customers',
                          customers
                              .map((c) => Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: _Card(
                                      child: ListTile(
                                        leading: const _IconBox(icon: Icons.person_outline_rounded),
                                        title: Text(c.name),
                                        subtitle: Text(c.phone.isEmpty ? tr(context, 'No phone') : ltr(c.phone)),
                                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                                          builder: (_) => CustomerDetailScreen(customerId: c.id),
                                        )),
                                      ),
                                    ),
                                  ))
                              .toList(),
                        ),
                        section(
                          'Suppliers',
                          suppliers
                              .map((s) => Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: _Card(
                                      child: ListTile(
                                        leading: const _IconBox(icon: Icons.local_shipping_outlined),
                                        title: Text(s.name),
                                        subtitle: Text(s.phone.isEmpty ? tr(context, 'No phone') : ltr(s.phone)),
                                      ),
                                    ),
                                  ))
                              .toList(),
                        ),
                        section(
                          'Transactions',
                          entries
                              .take(20)
                              .map((e) => Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: _Card(
                                      child: ListTile(
                                        leading: _IconBox(
                                          icon: e.isWaste
                                              ? Icons.delete_outline_rounded
                                              : Icons.receipt_long_rounded,
                                          color: e.isWaste || e.udharAmount > 0
                                              ? const Color(0xFFE07A2F)
                                              : AppColors.primary,
                                        ),
                                        title: Text(e.itemName),
                                        subtitle: Text(fmtDateTime(context, e.date)),
                                        trailing: Text(fmtPkr(context, e.totalAmount)),
                                      ),
                                    ),
                                  ))
                              .toList(),
                        ),
                        section(
                          'Purchases',
                          purchases
                              .map((p) => Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: _Card(
                                      child: ListTile(
                                        leading: const _IconBox(icon: Icons.shopping_bag_outlined),
                                        title: Text(p.itemName),
                                        subtitle: Text(fmtDateTime(context, p.date)),
                                        trailing: Text(fmtPkr(context, p.totalAmount)),
                                      ),
                                    ),
                                  ))
                              .toList(),
                        ),
                        if (customers.isEmpty &&
                            suppliers.isEmpty &&
                            entries.isEmpty &&
                            purchases.isEmpty)
                          const _Empty(
                            icon: Icons.search_off_rounded,
                            title: 'No results',
                            subtitle: 'Try a different name or item.',
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
