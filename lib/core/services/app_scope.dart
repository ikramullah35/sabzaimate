import 'package:material_ui/material_ui.dart';
import '../services/theme_service.dart';
import '../services/khata_store.dart';
import '../services/stock_store.dart';
import '../services/alert_settings.dart';
import '../services/profile_store.dart';
import '../sync/sync_controller.dart';

class AppScope extends InheritedNotifier<ThemeController> {
  const AppScope({super.key, required ThemeController theme, required this.store, required this.stockStore, required super.child}) : super(notifier: theme);

  final KhataStore store;
  final StockStore stockStore;

  static ThemeController themeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  static KhataStore storeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.store;
  static StockStore stockOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.stockStore;

  @override
  bool updateShouldNotify(covariant AppScope oldWidget) => oldWidget.store != store || oldWidget.stockStore != stockStore || oldWidget.notifier != notifier;
}

class StoreScope extends InheritedNotifier<KhataStore> {
  const StoreScope({super.key, required KhataStore store, required super.child}) : super(notifier: store);
  static KhataStore of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

class StockScope extends InheritedNotifier<StockStore> {
  const StockScope({super.key, required StockStore store, required super.child}) : super(notifier: store);
  static StockStore of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<StockScope>()!.notifier!;
}
class ProfileScope extends InheritedNotifier<ProfileController> {
  const ProfileScope({super.key, required ProfileController controller, required super.child}) : super(notifier: controller);
  static ProfileController of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<ProfileScope>()!.notifier!;
  static String currencyOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<ProfileScope>()?.notifier?.profile.currency ?? 'PKR';
}

class AlertScope extends InheritedNotifier<AlertSettings> {
  const AlertScope({super.key, required AlertSettings settings, required super.child}) : super(notifier: settings);
  static AlertSettings of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AlertScope>()!.notifier!;
}

/// Cloud sync status. Absent when the app runs without Firebase, as in tests.
class SyncScope extends InheritedNotifier<SyncController> {
  const SyncScope({super.key, required SyncController? controller, required super.child}) : super(notifier: controller);
  static SyncController? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<SyncScope>()?.notifier;
}
