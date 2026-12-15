import 'dart:async';

import 'package:flutter/widgets.dart';

import '../services/alert_settings.dart';
import '../services/khata_store.dart';
import '../services/lang_controller.dart';
import '../services/profile_store.dart';
import '../services/stock_store.dart';
import 'notice_planner.dart';
import 'phone_notifier.dart';

/// Keeps the waiting phone notifications in step with the records.
class ReminderScheduler {
  ReminderScheduler({required this.notifier, required this.khata, required this.stock, required this.settings, required this.lang, required this.profile}) {
    if (!notifier.supported) return;
    _changes.addListener(_changed);
    // A new day needs a new plan even when no record changed.
    _lifecycle = AppLifecycleListener(onResume: _changed);
    _changed();
  }

  final PhoneNotifier notifier;
  final KhataStore khata;
  final StockStore stock;
  final AlertSettings settings;
  final LangController lang;
  final ProfileController profile;

  late final Listenable _changes = Listenable.merge([khata, stock, settings, lang, profile]);
  AppLifecycleListener? _lifecycle;
  Timer? _timer;
  bool _everPlanned = false;
  Future<void> _work = Future.value();

  void _changed() {
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 2), () => _work = _work.then((_) => _apply()).then((_) {}, onError: (Object e) => debugPrint('Reminders not scheduled: $e')));
  }

  Future<void> _apply() async {
    // Nothing about the business should appear after logout.
    final notices = profile.isSignedIn
        ? planNotices(now: DateTime.now(), khata: khata, stock: stock, settings: settings, lang: lang.lang, currency: profile.profile.currency)
        : const <PlannedNotice>[];
    if (notices.isEmpty && !_everPlanned && !settings.phoneEnabled) return;
    _everPlanned = true;
    await notifier.replaceAll(notices);
  }

  void dispose() {
    _timer?.cancel();
    _lifecycle?.dispose();
    _changes.removeListener(_changed);
  }
}
