import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/app_scope.dart';
import '../../core/services/lang_controller.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/numbers.dart';
import '../../shared/widgets/form_dialog.dart';
import '../../shared/widgets/records_ui.dart';
import '../khata/entry_dialogs.dart';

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
          child: SwipeToDelete(id: e.id, title: 'Delete entry?', body: 'This will permanently remove this record.', onDelete: () => store.deleteEntry(e.id),
            child: SurfaceCard(child: ActivityTile(entry: e, customerName: c.name, onTap: () => showEditEntryDialog(context, store, e))),
          ),
        )),
      ]),
    );
  }
}

/// Dialling codes for shops that save local numbers such as 0300 1234567.
const _dialCodes = {'PKR': '92', 'INR': '91', 'BDT': '880', 'AFN': '93', 'AED': '971', 'SAR': '966', 'GBP': '44'};

/// The number in the international form WhatsApp needs.
String whatsAppNumber(String phone, String currency) {
  final n = asciiDigits(phone).replaceAll(RegExp('[^0-9+]'), '');
  if (n.startsWith('+')) return n.replaceAll('+', '');
  if (n.startsWith('00')) return n.substring(2);
  final code = _dialCodes[currency] ?? '92';
  if (n.startsWith('0')) return '$code${n.substring(1)}';
  return n.startsWith(code) && n.length > 10 ? n : '$code$n';
}

Future<void> _launchWhatsApp(BuildContext context, String name, String phone, double balance) async {
  // A payment request only makes sense when something is owed.
  final text = balance > 0
      ? 'Assalam o Alaikum $name, aap ka outstanding balance ${fmtPkr(context, balance)} hai. Meherbani karke payment karen. Shukriya!'
      : 'Assalam o Alaikum $name, ';
  final number = whatsAppNumber(phone, ProfileScope.currencyOf(context));
  bool opened = false;
  try {
    opened = await launchUrl(Uri.https('wa.me', '/$number', {'text': text}), mode: LaunchMode.externalApplication);
  } catch (e) {
    debugPrint('WhatsApp not opened: $e');
  }
  if (!opened && context.mounted) showNote(context, 'Could not open WhatsApp. Check phone number.');
}
