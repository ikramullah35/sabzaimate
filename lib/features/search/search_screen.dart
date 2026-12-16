import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/app_scope.dart';
import '../../core/services/lang_controller.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/records_ui.dart';
import '../khata/entry_dialogs.dart';
import '../people/customer_detail_screen.dart';
import '../purchases/purchases_screen.dart';
import '../purchases/suppliers_screen.dart';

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
        store.entries.where((e) => '${e.itemName} ${e.note} ${store.customerById(e.customerId)?.name ?? ''}'.toLowerCase().contains(query)).toList();
    final purchases =
        store.purchases.where((p) => '${p.itemName} ${store.supplierById(p.supplierId)?.name ?? ''}'.toLowerCase().contains(query)).toList();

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
                  ? const CenteredEmpty(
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
                                    child: SurfaceCard(
                                      child: ListTile(
                                        leading: const IconBox(icon: Icons.person_outline_rounded),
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
                                    child: SurfaceCard(
                                      child: ListTile(
                                        leading: const IconBox(icon: Icons.local_shipping_outlined),
                                        title: Text(s.name),
                                        subtitle: Text(s.phone.isEmpty ? tr(context, 'No phone') : ltr(s.phone)),
                                        onTap: () => showSupplierDialog(context, store, existing: s),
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
                                    child: SurfaceCard(
                                      child: ListTile(
                                        leading: IconBox(
                                          icon: e.isWaste
                                              ? Icons.delete_outline_rounded
                                              : Icons.receipt_long_rounded,
                                          color: e.isWaste || e.udharAmount > 0
                                              ? const Color(0xFFE07A2F)
                                              : AppColors.primary,
                                        ),
                                        title: Text([e.itemName, ?store.customerById(e.customerId)?.name].join(' • ')),
                                        subtitle: Text(fmtDateTime(context, e.date)),
                                        trailing: Text(fmtPkr(context, e.totalAmount)),
                                        onTap: () => showEditEntryDialog(context, store, e),
                                      ),
                                    ),
                                  ))
                              .toList(),
                        ),
                        section(
                          'Purchases',
                          purchases
                              .take(20)
                              .map((p) => Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: SurfaceCard(
                                      child: ListTile(
                                        leading: const IconBox(icon: Icons.shopping_bag_outlined),
                                        title: Text(p.itemName),
                                        subtitle: Text(fmtDateTime(context, p.date)),
                                        trailing: Text(fmtPkr(context, p.totalAmount)),
                                        onTap: () => showPurchaseDialog(context, store, existing: p),
                                      ),
                                    ),
                                  ))
                              .toList(),
                        ),
                        if (customers.isEmpty &&
                            suppliers.isEmpty &&
                            entries.isEmpty &&
                            purchases.isEmpty)
                          const CenteredEmpty(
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
