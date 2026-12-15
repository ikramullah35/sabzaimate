import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/app_scope.dart';
import '../../core/services/backup_service.dart';
import '../../core/services/lang_controller.dart';
import '../../core/utils/formatters.dart';
import '../home/home_screen.dart';
import 'settings_widgets.dart';

class DataScreen extends StatefulWidget {
  const DataScreen({super.key});
  @override
  State<DataScreen> createState() => _DataScreenState();
}

class _DataScreenState extends State<DataScreen> {
  BackupService? _backup;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (!mounted) return;
      setState(() => _backup = BackupService(prefs, AppScope.storeOf(context), AppScope.stockOf(context), ProfileScope.of(context)));
    });
  }

  Future<void> _run(Future<void> Function(BackupService) action, String done) async {
    if (_busy) return;
    setState(() => _busy = true);
    String message = done;
    try {
      await action(_backup!);
    } on FormatException {
      message = 'This is not a valid SabziMate backup. Nothing was changed.';
    } catch (_) {
      message = 'That did not work. Your records were not changed.';
    }
    if (!mounted) return;
    setState(() => _busy = false);
    showNote(context, message);
  }

  Future<void> _confirmRun(String title, String body, Future<void> Function(BackupService) action, String done) async {
    if (await confirmDialog(context, title, body) == true) await _run(action, done);
  }

  Future<void> _paste() async {
    final ctrl = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const TrText('Restore from text'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const TrText('Paste your backup text here. It replaces all current records.'),
          const SizedBox(height: 12),
          TextField(key: const Key('backupText'), controller: ctrl, maxLines: 5, textDirection: TextDirection.ltr),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const TrText('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const TrText('Restore')),
        ],
      ),
    );
    if (raw != null && mounted) await _run((b) => b.restore(raw), 'Backup restored');
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final stock = StockScope.of(context);
    final backup = _backup;
    if (backup == null) return const SettingsPage(title: 'Backup & data', children: [Center(child: CircularProgressIndicator())]);
    final saved = backup.savedAt;
    final undo = backup.undoAt;

    Widget count(IconData icon, String label, int n) => ListTile(dense: true, leading: Icon(icon), title: TrText(label), trailing: Text('$n', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)));

    return SettingsPage(title: 'Backup & data', children: [
      if (_busy) const LinearProgressIndicator(),
      const SettingsHeading('Backup on this device'),
      SettingsCard(children: [
        ListTile(
          key: const Key('backupNow'),
          leading: const Icon(Icons.save_outlined),
          title: const TrText('Back up now'),
          subtitle: Text(saved == null ? tr(context, 'No backup yet') : '${tr(context, 'Last backup')}: ${fmtDateTime(context, saved)}'),
          onTap: () => _run((b) => b.saveOnDevice(), 'Backup saved on this device'),
        ),
        ListTile(
          enabled: saved != null,
          leading: const Icon(Icons.restore_rounded),
          title: const TrText('Restore last backup'),
          onTap: () => _confirmRun('Restore backup?', 'This replaces all current records with the backup.', (b) => b.restoreSaved(), 'Backup restored'),
        ),
      ]),
      const Padding(
        padding: EdgeInsets.fromLTRB(4, 8, 4, 0),
        child: TrText('This backup is lost if the app is uninstalled or the phone is lost. Copy the backup text below and keep it somewhere safe, such as your email.', style: TextStyle(fontSize: 12, color: Color(0xFF7A8780))),
      ),
      const SettingsHeading('Move or keep a copy'),
      SettingsCard(children: [
        ListTile(
          leading: const Icon(Icons.copy_rounded),
          title: const TrText('Copy backup text'),
          subtitle: const TrText('All records and shop details, without photos'),
          onTap: () => _run((b) => Clipboard.setData(ClipboardData(text: b.export(includePhotos: false))), 'Backup copied. Paste it somewhere safe.'),
        ),
        ListTile(
          key: const Key('restoreText'),
          leading: const Icon(Icons.content_paste_rounded),
          title: const TrText('Restore from text'),
          onTap: _paste,
        ),
      ]),
      const SettingsHeading('Saved records'),
      SettingsCard(children: [
        count(Icons.people_outline_rounded, 'Customers', store.customers.length),
        count(Icons.receipt_long_outlined, 'Khata entries', store.entries.length),
        count(Icons.local_shipping_outlined, 'Suppliers', store.suppliers.length),
        count(Icons.shopping_bag_outlined, 'Purchases', store.purchases.length),
        count(Icons.payments_outlined, 'Expenses', store.expenses.length),
        count(Icons.inventory_2_outlined, 'Stock', stock.items.length),
      ]),
      const SettingsHeading('Manage'),
      SettingsCard(children: [
        if (undo != null)
          ListTile(
            leading: const Icon(Icons.undo_rounded),
            title: const TrText('Undo last restore or delete'),
            subtitle: Text(fmtDateTime(context, undo)),
            onTap: () => _confirmRun('Undo?', 'Records go back to how they were before the last restore or delete.', (b) => b.undo(), 'Records brought back'),
          ),
        ListTile(
          key: const Key('deleteAll'),
          leading: const Icon(Icons.delete_forever_outlined, color: AppColors.error),
          title: const TrText('Delete all records', style: TextStyle(color: AppColors.error)),
          subtitle: const TrText('Your profile and settings are kept'),
          onTap: () => _confirmRun('Delete all records?', 'Customers, khata, stock, purchases, expenses and prices will be deleted.', (b) => b.clearRecords(), 'All records deleted. You can still undo this.'),
        ),
      ]),
    ]);
  }
}
