import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/services/alert_settings.dart';
import '../../core/services/app_scope.dart';
import '../../core/services/app_settings.dart';
import '../../core/services/firebase_email_auth_service.dart';
import '../../core/services/lang_controller.dart';
import '../../core/services/profile_store.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/language_button.dart';
import 'data_screen.dart';
import 'legal_screen.dart';
import 'personal_profile_screen.dart';
import 'settings_widgets.dart';
import 'shop_profile_screen.dart';

/// Hub for language, profiles, app preferences and data.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.authService});
  final FirebaseEmailAuthService? authService;

  Future<void> _logout(BuildContext context) async {
    final ok = await confirmDialog(context, 'Logout?', 'You will need to login again.');
    if (ok != true) return;
    try {
      await (authService ?? FirebaseEmailAuthService()).signOut();
    } catch (_) {
      if (context.mounted) showNote(context, 'Something went wrong. Please try again.');
      return;
    }
    if (context.mounted) Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.welcome, (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ProfileScope.of(context).profile;
    final theme = AppScope.themeOf(context);
    final lang = LangScope.of(context);
    void open(Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

    return SettingsPage(title: 'Settings', children: [
      _ShopBanner(profile: profile, onTap: () => open(const ShopProfileScreen())),
      const SettingsHeading('Profile'),
      SettingsCard(children: [
        ListTile(
          leading: const Icon(Icons.storefront_outlined),
          title: const TrText('Shop profile'),
          subtitle: const TrText('Name, logo, address, currency'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => open(const ShopProfileScreen()),
        ),
        ListTile(
          leading: PhotoBox(data: profile.photoData, size: 36, icon: Icons.person_outline_rounded, circle: true),
          title: const TrText('Personal profile'),
          subtitle: Text(profile.email.isEmpty ? profile.name : ltr(profile.email), maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => open(PersonalProfileScreen(authService: authService)),
        ),
      ]),
      const SettingsHeading('Language'),
      SettingsCard(children: [
        for (final e in languageNames.entries)
          ListTile(
            key: Key('lang_${e.key}'),
            leading: const Icon(Icons.language_rounded),
            title: Text(e.value),
            subtitle: e.key == 'both' ? const TrText('Show both languages together') : null,
            selected: lang.lang == e.key,
            trailing: lang.lang == e.key ? const Icon(Icons.check_circle_rounded, color: AppColors.primary) : null,
            onTap: () => lang.setLang(e.key),
          ),
      ]),
      const SettingsHeading('Appearance'),
      SettingsCard(children: [
        SwitchListTile(
          key: const Key('darkModeSwitch'),
          value: theme.isDark,
          onChanged: (_) => theme.toggle(),
          secondary: const Icon(Icons.dark_mode_outlined),
          title: const TrText('Dark Mode'),
          subtitle: const TrText('Switch between light and dark theme'),
        ),
      ]),
      const SettingsHeading('Notifications'),
      _AlertsCard(settings: AlertScope.of(context)),
      if (AlertScope.of(context).phoneSupported) ...[
        const SettingsHeading('Phone notifications'),
        _PhoneCard(settings: AlertScope.of(context)),
      ],
      const SettingsHeading('Data'),
      SettingsCard(children: [
        ListTile(
          leading: const Icon(Icons.backup_outlined),
          title: const TrText('Cloud, backup & data'),
          subtitle: const TrText('Sync, back up, restore or delete records'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => open(const DataScreen()),
        ),
        const _GeminiKeyTile(),
      ]),
      const SettingsHeading('About'),
      SettingsCard(children: [
        ListTile(
          leading: const Icon(Icons.description_outlined),
          title: const TrText('Terms of Service'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => LegalScreen.open(context, privacy: false),
        ),
        ListTile(
          leading: const Icon(Icons.privacy_tip_outlined),
          title: const TrText('Privacy Policy'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => LegalScreen.open(context, privacy: true),
        ),
      ]),
      const SizedBox(height: 24),
      FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: AppColors.error),
        onPressed: () => _logout(context),
        icon: const Icon(Icons.logout_rounded),
        label: const TrText('Logout'),
      ),
    ]);
  }
}

class _ShopBanner extends StatelessWidget {
  const _ShopBanner({required this.profile, required this.onTap});
  final UserProfile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final address = [profile.shopAddress, profile.shopCity].where((s) => s.isNotEmpty).join(', ');
    final faint = TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Ink(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF16834A), Color(0xFF0D5C35)]),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(children: [
          PhotoBox(data: profile.shopLogo, size: 66, icon: Icons.storefront_rounded),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(profile.shopName.isNotEmpty ? profile.shopName : tr(context, 'Add your shop name'), style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
              if (profile.ownerName.isNotEmpty) Text(profile.ownerName, style: faint),
              if (address.isNotEmpty) Text(address, style: faint),
              if (profile.shopPhone.isNotEmpty) Text(ltr(profile.shopPhone), style: faint),
            ]),
          ),
          const Icon(Icons.edit_outlined, color: Colors.white, size: 20),
        ]),
      ),
    );
  }
}

class _AlertsCard extends StatelessWidget {
  const _AlertsCard({required this.settings});
  final AlertSettings settings;

  @override
  Widget build(BuildContext context) {
    return SettingsCard(children: [
      SwitchListTile(
        key: const Key('alertsSwitch'),
        value: settings.enabled,
        onChanged: settings.setEnabled,
        secondary: const Icon(Icons.notifications_none_rounded),
        title: const TrText('In-app alerts'),
        subtitle: const TrText('Shown on the dashboard bell'),
      ),
      if (settings.enabled) ...[
        SwitchListTile(value: settings.udhar, onChanged: settings.setUdhar, title: const TrText('Outstanding udhar')),
        SwitchListTile(value: settings.noSales, onChanged: settings.setNoSales, title: const TrText('No sales today')),
        SwitchListTile(value: settings.lowStock, onChanged: settings.setLowStock, title: const TrText('Low stock')),
      ],
      ListTile(
        title: const TrText('Low stock limit'),
        subtitle: const TrText('Items at or below this quantity count as low'),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
            tooltip: tr(context, 'Decrease'),
            onPressed: settings.lowStockLimit <= 1 ? null : () => settings.setLowStockLimit(settings.lowStockLimit - 1),
            icon: const Icon(Icons.remove_circle_outline_rounded),
          ),
          Text(fmtQty(settings.lowStockLimit), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          IconButton(
            tooltip: tr(context, 'Increase'),
            onPressed: () => settings.setLowStockLimit(settings.lowStockLimit + 1),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ]),
      ),
    ]);
  }
}

class _PhoneCard extends StatelessWidget {
  const _PhoneCard({required this.settings});
  final AlertSettings settings;

  Future<void> _toggle(BuildContext context, bool on) async {
    bool ok = false;
    try {
      ok = await settings.setPhoneEnabled(on);
    } catch (_) {
      // Reported below, the same as a refusal.
    }
    if (!ok && context.mounted) showNote(context, 'Allow notifications for this app in your phone settings first.');
  }

  @override
  Widget build(BuildContext context) => SettingsCard(children: [
        SwitchListTile(
          key: const Key('phoneSwitch'),
          value: settings.phoneEnabled,
          onChanged: (v) => _toggle(context, v),
          secondary: const Icon(Icons.phonelink_ring_outlined),
          title: const TrText('Phone notifications'),
          subtitle: const TrText('Shown even when the app is closed'),
        ),
        if (settings.phoneEnabled) ...[
          SwitchListTile(value: settings.phoneDaily, onChanged: settings.setPhoneDaily, title: const TrText('Daily summary'), subtitle: const TrText('Every evening at 9')),
          SwitchListTile(value: settings.phonePayments, onChanged: settings.setPhonePayments, title: const TrText('Payment reminder'), subtitle: const TrText('Mornings at 10, when udhar is overdue')),
          if (settings.phonePayments)
            ListTile(
              title: const TrText('Remind after'),
              subtitle: Text(tr(context, '{n} days unpaid', args: {'n': settings.reminderDays})),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(tooltip: tr(context, 'Decrease'), onPressed: settings.reminderDays <= 1 ? null : () => settings.setReminderDays(settings.reminderDays - 1), icon: const Icon(Icons.remove_circle_outline_rounded)),
                IconButton(tooltip: tr(context, 'Increase'), onPressed: settings.reminderDays >= 90 ? null : () => settings.setReminderDays(settings.reminderDays + 1), icon: const Icon(Icons.add_circle_outline_rounded)),
              ]),
            ),
          SwitchListTile(value: settings.phoneLowStock, onChanged: settings.setPhoneLowStock, title: const TrText('Low stock'), subtitle: const TrText('The next morning at 9')),
          SwitchListTile(value: settings.phoneMonthly, onChanged: settings.setPhoneMonthly, title: const TrText('Monthly report'), subtitle: const TrText('On the 1st of every month')),
        ],
      ]);
}

class _GeminiKeyTile extends StatefulWidget {
  const _GeminiKeyTile();
  @override
  State<_GeminiKeyTile> createState() => _GeminiKeyTileState();
}

class _GeminiKeyTileState extends State<_GeminiKeyTile> {
  String _key = '';

  @override
  void initState() {
    super.initState();
    AppSettings.getGeminiKey().then((key) {
      if (mounted) setState(() => _key = key);
    });
  }

  Future<void> _save(String key) async {
    await AppSettings.setGeminiKey(key);
    if (mounted) setState(() => _key = key.trim());
  }

  Future<void> _edit() async {
    final ctrl = TextEditingController(text: _key);
    bool visible = false;
    // null = cancelled, '' = remove
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const TrText('Gemini AI Key'),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            const TrText('Get a free API key from Google AI Studio:'),
            Text(ltr('aistudio.google.com')),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              obscureText: !visible,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(
                labelText: 'API Key',
                hintText: 'AIza...',
                suffixIcon: IconButton(
                  icon: Icon(visible ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                  onPressed: () => setD(() => visible = !visible),
                ),
              ),
            ),
            const SizedBox(height: 10),
            const TrText('The key is stored only on this phone. What you say is then sent to Google Gemini.', style: TextStyle(fontSize: 12, color: Color(0xFF7A8780))),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const TrText('Cancel')),
            if (_key.isNotEmpty)
              TextButton(
                onPressed: () => Navigator.pop(ctx, ''),
                child: const TrText('Remove', style: TextStyle(color: AppColors.error)),
              ),
            FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const TrText('Save')),
          ],
        ),
      ),
    );
    if (result != null) await _save(result);
  }

  @override
  Widget build(BuildContext context) {
    final tail = _key.length > 4 ? _key.substring(_key.length - 4) : '';
    return ListTile(
      leading: const Icon(Icons.smart_toy_outlined),
      title: const TrText('Gemini AI Key'),
      subtitle: Text(_key.isEmpty ? tr(context, 'Not set — tap to add') : ltr('••••••••$tail')),
      trailing: const Icon(Icons.edit_outlined, size: 18),
      onTap: _edit,
    );
  }
}
