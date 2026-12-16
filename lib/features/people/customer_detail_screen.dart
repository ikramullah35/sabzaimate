import 'package:material_ui/material_ui.dart';

class CustomerDetailScreen extends StatelessWidget {
  const CustomerDetailScreen({super.key, required this.customerId});
  final String customerId;
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final c = store.customerById(customerId);
    if (c == null) return const Scaffold(body: Center(child: TrText('Customer not found')));
    final entries = store.entriesForCustomer(customerId);
    final bal = store.balanceForCustomer(customerId);
    return Scaffold(
      appBar: AppBar(title: Text(c.name), actions: [
        IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => showAddCustomerDialog(context, store, existing: c)),
        IconButton(icon: const Icon(Icons.delete_outline_rounded), onPressed: () async {
          final ok = await confirmDialog(context, 'Delete customer?', 'This will remove the customer and all khata records.');
          if (ok == true) { await store.deleteCustomer(c.id); if (context.mounted) Navigator.pop(context); }
        }),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        SurfaceCard(child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
          Avatar(name: c.name, photoData: c.photoData, radius: 28),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(c.name, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            if (c.phone.isNotEmpty) Text(ltr(c.phone)),
            if (c.address.isNotEmpty) Text(c.address),
          ])),
          Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            TrText(bal > 0 ? 'Owes you' : bal < 0 ? 'Overpaid' : 'Settled', style: const TextStyle(fontSize: 12, color: Color(0xFF6B7A71))),
            Text(fmtPkr(context, bal.abs()), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: bal > 0 ? const Color(0xFFE07A2F) : bal < 0 ? const Color(0xFF7C3AED) : AppColors.primary)),
          ]))),
        ]))),
        const SizedBox(height: 14),
        Wrap(spacing: 10, runSpacing: 10, children: [
          FilledButton.icon(onPressed: () => showAddSaleDialog(context, store, presetCustomerId: c.id), icon: const Icon(Icons.add), label: const TrText('Add Sale')),
          OutlinedButton.icon(onPressed: () => showReceivePaymentDialog(context, store, presetCustomerId: c.id), icon: const Icon(Icons.payments_outlined), label: const TrText('Receive Payment')),
          if (c.phone.isNotEmpty) OutlinedButton.icon(onPressed: () => _launchWhatsApp(context, c.name, c.phone, bal), icon: const Icon(Icons.message_outlined), label: const TrText('Send on WhatsApp')),
        ]),
        const SizedBox(height: 18),
        TrText('Khata History', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        if (entries.isEmpty) const SurfaceCard(child: Padding(padding: EdgeInsets.all(24), child: EmptyState(icon: Icons.menu_book_outlined, title: 'No records yet', subtitle: 'Add a sale or payment for this customer.')))
        else ...entries.map((e) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Dismissible(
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
            child: SurfaceCard(child: ActivityTile(entry: e, customerName: c.name, onTap: () => showEditEntryDialog(context, store, e))),
          ),
        )),
      ]),
    );
  }
}

Future<void> _launchWhatsApp(BuildContext context, String name, String phone, double balance) async {
  String n = phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');
  if (n.startsWith('0')) n = '92${n.substring(1)}';
  if (!n.startsWith('+') && !n.startsWith('92')) n = '92$n';
  n = n.replaceAll('+', '');
  final text = Uri.encodeComponent('Assalam o Alaikum $name, aap ka SabziMate mein outstanding balance ${fmtPkr(context, balance)} hai. Meherbani karke payment karen. Shukriya!');
  final uri = Uri.parse('https://wa.me/$n?text=$text');
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: TrText('Could not open WhatsApp. Check phone number.')));
  }
}
