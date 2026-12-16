import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/models/khata_entry.dart';
import '../../core/services/lang_controller.dart';
import '../../core/utils/formatters.dart';
import 'form_dialog.dart';
import 'photo_box.dart';

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: scheme.outlineVariant)),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.subtitle});
  final IconData icon; final String title; final String subtitle;
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Icon(icon, size: 42, color: AppColors.primary),
      const SizedBox(height: 10),
      TrText(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      TrText(subtitle, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
    ]);
  }
}

class ActivityTile extends StatelessWidget {
  const ActivityTile({super.key, required this.entry, required this.customerName, this.onTap});
  final KhataEntry entry; final String customerName; final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final bool isWaste = entry.isWaste;
    final bool isPayment = entry.isPayment;
    final bool isUdhar = entry.isSale && entry.udharAmount > 0;
    final Color amountColor = isWaste ? const Color(0xFFE07A2F) : (isUdhar ? const Color(0xFFE07A2F) : AppColors.primary);
    final String title = isWaste ? '${entry.itemName} · ${tr(context, 'Waste')}' : isPayment ? '$customerName · ${tr(context, 'Payment')}' : '$customerName · ${tr(context, isUdhar ? 'Udhar' : 'Sale')}';
    final String amount = isWaste ? fmtPkr(context, entry.totalAmount, sign: '-') : isPayment ? fmtPkr(context, entry.paidAmount, sign: '+') : isUdhar ? fmtPkr(context, entry.udharAmount) : fmtPkr(context, entry.totalAmount, sign: '+');
    final IconData icon = isWaste ? Icons.delete_outline_rounded : isPayment ? Icons.south_west_rounded : Icons.receipt_long_rounded;
    final Color iconBg = isWaste || isUdhar ? const Color(0xFFFFF1E8) : const Color(0xFFEAF6EE);
    final Color iconColor = isWaste || isUdhar ? const Color(0xFFE07A2F) : AppColors.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Container(width: 42, height: 42, decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: iconColor, size: 20)),
          const SizedBox(width: 12),
          Expanded(flex: 3, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            TrText(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Theme.of(context).colorScheme.onSurface)),
            const SizedBox(height: 3),
            Text(fmtDateTime(context, entry.date), style: const TextStyle(fontSize: 12, color: Color(0xFF7A8780))),
          ])),
          const SizedBox(width: 10),
          Expanded(flex: 2, child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerEnd, child: Text(amount, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: amountColor)))),
          if (onTap != null) ...[const SizedBox(width: 6), const Icon(Icons.edit_outlined, size: 15, color: Color(0xFFB0BDB8))],
        ]),
      ),
    );
  }
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.name, this.radius = 20, this.photoData});
  final String name;
  final double radius;
  final String? photoData;

  @override
  Widget build(BuildContext context) {
    final bytes = photoBytes(photoData);
    // Characters, not code units: an emoji must stay whole.
    final initial = name.trim().isEmpty ? 'S' : name.trim().characters.first.toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.lightGreen,
      backgroundImage: bytes == null ? null : MemoryImage(bytes),
      onBackgroundImageError: bytes == null ? null : (_, _) {},
      child: bytes == null ? Text(initial, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)) : null,
    );
  }
}

class SalesChart extends StatelessWidget {
  const SalesChart({super.key, required this.data});
  final List<(String, double)> data;

  @override
  Widget build(BuildContext context) {
    final maxVal = data.fold(0.0, (m, d) => d.$2 > m ? d.$2 : m);
    const barMaxH = 72.0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(data.length, (i) {
        final d = data[i];
        final isToday = i == data.length - 1;
        final barH = maxVal > 0 ? (d.$2 / maxVal * barMaxH) : 0.0;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              if (d.$2 > 0) Text(
                d.$2 >= 1000 ? '${(d.$2 / 1000).toStringAsFixed(1)}k' : '${d.$2.round()}',
                style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700, color: isToday ? AppColors.primary : const Color(0xFF7A8780)),
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Container(
                height: barH > 0 ? barH : 4,
                decoration: BoxDecoration(
                  color: isToday ? AppColors.primary : AppColors.primary.withValues(alpha: 0.3),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ),
              const SizedBox(height: 4),
              Text(d.$1, style: TextStyle(fontSize: 9, color: isToday ? AppColors.primary : const Color(0xFF7A8780), fontWeight: isToday ? FontWeight.w700 : FontWeight.w400)),
            ]),
          ),
        );
      }),
    );
  }
}

/// Keeps the action of a heading row at its end, and lets it shrink when the
/// text is large.
class EndSlot extends StatelessWidget {
  const EndSlot({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Flexible(child: Align(alignment: AlignmentDirectional.centerEnd, heightFactor: 1, child: child));
}

/// Page with a title, a short explanation and one main action.
class RecordsPage extends StatelessWidget {
  const RecordsPage({super.key, required this.title, required this.subtitle, required this.child, this.action, this.links});
  final String title;
  final String subtitle;
  final Widget child;
  final Widget? action;

  /// Related screens, shown in the title bar.
  final List<Widget>? links;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: TrText(title), actions: links),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: TrText(subtitle, style: const TextStyle(color: Color(0xFF7A8780)))),
                    if (action != null) ...[const SizedBox(width: 12), EndSlot(child: action!)],
                  ]),
                  const SizedBox(height: 14),
                  Expanded(child: child),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// List whose rows are deleted by swiping, after a confirmation.
class RecordList<T> extends StatelessWidget {
  const RecordList({super.key, required this.items, required this.idOf, required this.tile, required this.deleteTitle, required this.deleteBody, required this.onDelete, required this.empty});
  final List<T> items;
  final String Function(T) idOf;
  final Widget Function(T) tile;
  final String deleteTitle;
  final String deleteBody;
  final void Function(T) onDelete;
  final Widget empty;

  @override
  Widget build(BuildContext context) => items.isEmpty
      ? empty
      : ListView.separated(
          padding: const EdgeInsets.only(bottom: 24),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) => SwipeToDelete(
            id: idOf(items[i]),
            title: deleteTitle,
            body: deleteBody,
            onDelete: () => onDelete(items[i]),
            child: SurfaceCard(child: tile(items[i])),
          ),
        );
}

class SwipeToDelete extends StatelessWidget {
  SwipeToDelete({required this.id, required this.title, required this.body, required this.onDelete, required this.child, this.args = const {}}) : super(key: ValueKey(id));
  final String id;
  final String title;
  final String body;
  final Map<String, Object> args;
  final VoidCallback onDelete;
  final Widget child;

  @override
  Widget build(BuildContext context) => Dismissible(
        key: ValueKey(id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: AlignmentDirectional.centerEnd,
          padding: const EdgeInsetsDirectional.only(end: 20),
          decoration: BoxDecoration(color: AppColors.error.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
          child: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
        ),
        confirmDismiss: (_) => confirmDialog(context, title, body, args: args),
        onDismissed: (_) => onDelete(),
        child: child,
      );
}

/// Amount with a small status underneath, for the end of a row.
class AmountColumn extends StatelessWidget {
  const AmountColumn({super.key, required this.amount, required this.status, required this.open});
  final double amount;
  final String status;

  /// Whether money is still owed.
  final bool open;

  @override
  Widget build(BuildContext context) => Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(fmtPkr(context, amount), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
        TrText(status, style: TextStyle(fontSize: 11, color: open ? const Color(0xFFE07A2F) : AppColors.primary)),
      ]);
}

class IconBox extends StatelessWidget {
  const IconBox({super.key, required this.icon, this.color = AppColors.primary});
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: color),
      );
}

class CenteredEmpty extends StatelessWidget {
  const CenteredEmpty({super.key, required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: EmptyState(icon: icon, title: title, subtitle: subtitle)),
      );
}
