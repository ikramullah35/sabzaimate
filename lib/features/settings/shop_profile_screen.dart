import 'package:material_ui/material_ui.dart';

import '../../core/services/app_scope.dart';
import '../../core/services/lang_controller.dart';
import '../../core/services/profile_store.dart';
import 'settings_widgets.dart';

class ShopProfileScreen extends StatefulWidget {
  const ShopProfileScreen({super.key});
  @override
  State<ShopProfileScreen> createState() => _ShopProfileScreenState();
}

class _ShopProfileScreenState extends State<ShopProfileScreen> {
  final _form = GlobalKey<FormState>();
  final _shop = TextEditingController();
  final _owner = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController();
  String? _logo;
  late String _type;
  late String _currency;
  bool _loaded = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final p = ProfileScope.of(context).profile;
    _shop.text = p.shopName;
    _owner.text = p.ownerName;
    _phone.text = p.shopPhone;
    _address.text = p.shopAddress;
    _city.text = p.shopCity;
    _logo = p.shopLogo;
    _type = p.businessType;
    _currency = p.currency;
  }

  @override
  void dispose() {
    for (final c in [_shop, _owner, _phone, _address, _city]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final controller = ProfileScope.of(context);
    setState(() => _saving = true);
    try {
      await controller.save(controller.profile.copyWith(
        shopName: _shop.text.trim(),
        ownerName: _owner.text.trim(),
        shopPhone: _phone.text.trim(),
        shopAddress: _address.text.trim(),
        shopCity: _city.text.trim(),
        shopLogo: _logo,
        businessType: _type,
        currency: _currency,
      ));
      if (!mounted) return;
      showNote(context, 'Shop profile saved');
      Navigator.of(context).pop();
    } catch (_) {
      if (mounted) showNote(context, 'Could not save. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    return SettingsPage(title: 'Shop profile', children: [
      Form(
        key: _form,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          PhotoEditor(data: _logo, icon: Icons.storefront_rounded, onChanged: (v) => setState(() => _logo = v)),
          gap,
          TextFormField(
            key: const Key('shopNameField'),
            controller: _shop,
            decoration: const InputDecoration(label: TrLabel('Shop Name'), prefixIcon: Icon(Icons.storefront_outlined)),
            validator: (v) => (v ?? '').trim().isEmpty ? tr(context, 'Shop name is required.') : null,
          ),
          gap,
          TextFormField(
            controller: _owner,
            decoration: const InputDecoration(label: TrLabel('Owner Name'), prefixIcon: Icon(Icons.person_outline_rounded)),
          ),
          gap,
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone, textDirection: TextDirection.ltr,
            decoration: const InputDecoration(label: TrLabel('Shop Phone'), prefixIcon: Icon(Icons.phone_outlined)),
          ),
          gap,
          TextFormField(
            controller: _address,
            decoration: const InputDecoration(label: TrLabel('Address'), prefixIcon: Icon(Icons.location_on_outlined)),
          ),
          gap,
          TextFormField(
            controller: _city,
            decoration: const InputDecoration(label: TrLabel('City'), prefixIcon: Icon(Icons.location_city_outlined)),
          ),
          gap,
          DropdownButtonFormField<String>(
            initialValue: _type,
            isExpanded: true,
            decoration: const InputDecoration(label: TrLabel('Business type'), prefixIcon: Icon(Icons.category_outlined)),
            items: [for (final v in UserProfile.businessTypes) DropdownMenuItem(value: v, child: TrText(v, overflow: TextOverflow.ellipsis))],
            onChanged: (v) => setState(() => _type = v ?? _type),
          ),
          gap,
          DropdownButtonFormField<String>(
            key: const Key('currencyField'),
            initialValue: _currency,
            isExpanded: true,
            decoration: const InputDecoration(label: TrLabel('Currency'), prefixIcon: Icon(Icons.payments_outlined)),
            items: [for (final v in UserProfile.currencies) DropdownMenuItem(value: v, child: Text(v))],
            onChanged: (v) => setState(() => _currency = v ?? _currency),
          ),
          const SizedBox(height: 6),
          const TrText('Changing the currency only changes the label. Saved amounts are not converted.', style: TextStyle(fontSize: 12, color: Color(0xFF7A8780))),
          const SizedBox(height: 22),
          FilledButton(key: const Key('saveShop'), onPressed: _saving ? null : _save, child: const TrText('Save')),
        ]),
      ),
    ]);
  }
}
