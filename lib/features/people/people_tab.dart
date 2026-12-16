import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/app_scope.dart';
import '../../core/services/lang_controller.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/numbers.dart';
import '../../shared/widgets/records_ui.dart';
import '../khata/entry_dialogs.dart';
import 'customer_detail_screen.dart';

class PeopleTab extends StatefulWidget { const PeopleTab({super.key}); @override State<PeopleTab> createState() => _PeopleTabState(); }
class _PeopleTabState extends State<PeopleTab> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final wanted = asciiDigits(q).trim().toLowerCase();
    final list = store.customers.where((c) => '${c.name} ${c.phone}'.toLowerCase().contains(wanted)).toList();
    return Padding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t(context, 'لوگ', 'People'), style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
          const SizedBox(height: 4),
          Text(t(context, 'کسٹمر اور ان کا ادھار بیلنس', 'Customers & their khata balances'), style: const TextStyle(color: Color(0xFF6B7A71))),
        ])),
        const SizedBox(width: 8),
        EndSlot(child: FilledButton.icon(onPressed: () => showAddCustomerDialog(context, store), icon: const Icon(Icons.person_add_alt_1_rounded), label: Text(t(context, 'شامل کریں', 'Add')))),
      ]),
      const SizedBox(height: 16),
      TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hint: TrLabel('Search by name or phone')), onChanged: (v) => setState(() => q = v)),
      const SizedBox(height: 12),
      Expanded(child: list.isEmpty ? const SingleChildScrollView(child: SurfaceCard(child: Padding(padding: EdgeInsets.all(24), child: EmptyState(icon: Icons.people_outline_rounded, title: 'No customers found', subtitle: 'Add a customer to start tracking udhar and payments.')))) : ListView.separated(padding: const EdgeInsets.only(bottom: 84), itemCount: list.length, separatorBuilder: (context, index) => const SizedBox(height: 10), itemBuilder: (context, i) {
        final c = list[i]; final bal = store.balanceForCustomer(c.id);
        return SurfaceCard(child: ListTile(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CustomerDetailScreen(customerId: c.id))),
          leading: Avatar(name: c.name, photoData: c.photoData),
          title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(c.phone.isEmpty ? tr(context, 'No phone') : ltr(c.phone)),
          trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(fmtPkr(context, bal.abs()), style: TextStyle(fontWeight: FontWeight.w800, color: bal > 0 ? const Color(0xFFE07A2F) : bal < 0 ? const Color(0xFF7C3AED) : AppColors.primary)),
            TrText(bal > 0 ? 'Udhar' : bal < 0 ? 'Overpaid' : 'Clear', style: TextStyle(fontSize: 11, color: bal > 0 ? const Color(0xFFE07A2F) : bal < 0 ? const Color(0xFF7C3AED) : AppColors.primary)),
          ]),
        ));
      })),
    ]));
  }
}
