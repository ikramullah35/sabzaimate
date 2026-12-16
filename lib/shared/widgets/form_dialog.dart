import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/models/customer.dart';
import '../../core/services/khata_store.dart';
import '../../core/services/lang_controller.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/numbers.dart';

void showNote(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(tr(context, message))));

Future<bool?> confirmDialog(BuildContext context, String title, String message, {Map<String, Object> args = const {}}) {
  return showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr(context, title, args: args)),
      content: SingleChildScrollView(child: Text(tr(context, message, args: args))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const TrText('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const TrText('Yes')),
      ],
    ),
  );
}

/// Opens a form that stays open, with everything typed, until it is valid and
/// saved. Returns whether it was saved.
///
/// [fields] is built again after `refresh`. The dialog disposes [controllers].
Future<bool> showRecordForm(
  BuildContext context, {
  required String title,
  required List<TextEditingController> controllers,
  required List<Widget> Function(BuildContext context, VoidCallback refresh) fields,
  required Future<void> Function() onSave,
  String note = 'Saved',
}) async {
  final saved = await showDialog<bool>(
    context: context,
    // A stray tap beside the form must not throw away what was typed.
    barrierDismissible: false,
    builder: (_) => _RecordForm(title: title, controllers: controllers, fields: fields, onSave: onSave),
  );
  if (saved == true && context.mounted) showNote(context, note);
  return saved ?? false;
}

class _RecordForm extends StatefulWidget {
  const _RecordForm({required this.title, required this.controllers, required this.fields, required this.onSave});
  final String title;
  final List<TextEditingController> controllers;
  final List<Widget> Function(BuildContext, VoidCallback) fields;
  final Future<void> Function() onSave;

  @override
  State<_RecordForm> createState() => _RecordFormState();
}

class _RecordFormState extends State<_RecordForm> {
  final _form = GlobalKey<FormState>();
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    for (final c in widget.controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await widget.onSave();
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Form not saved: $e');
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final fields = widget.fields(context, _refresh);
    return AlertDialog(
      title: TrText(widget.title),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              // Leaves room for the first floating label.
              const SizedBox(height: 6),
              for (int i = 0; i < fields.length; i++) ...[if (i > 0) const SizedBox(height: 12), fields[i]],
              if (_failed) ...[
                const SizedBox(height: 12),
                TrText('Could not save. Please try again.', style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
            ]),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context, false), child: const TrText('Cancel')),
        FilledButton(key: const Key('saveForm'), onPressed: _busy ? null : _save, child: const TrText('Save')),
      ],
    );
  }
}

class TextInput extends StatelessWidget {
  const TextInput({super.key, required this.controller, required this.label, this.required = false, this.phone = false, this.enabled = true, this.maxLength = 200});
  final TextEditingController controller;
  final String label;
  final bool required;
  final bool phone;
  final bool enabled;

  /// Keeps records within the limits of `firestore.rules`.
  final int maxLength;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        enabled: enabled,
        keyboardType: phone ? TextInputType.phone : null,
        textDirection: phone ? TextDirection.ltr : null,
        textCapitalization: phone ? TextCapitalization.none : TextCapitalization.sentences,
        inputFormatters: [LengthLimitingTextInputFormatter(phone ? 40 : maxLength)],
        decoration: InputDecoration(label: TrLabel(label)),
        validator: (v) => required && (v ?? '').trim().isEmpty ? tr(context, 'This is required.') : null,
      );
}

class NumberInput extends StatelessWidget {
  const NumberInput({super.key, required this.controller, required this.label, this.optional = false, this.allowZero = false, this.max, this.onChanged});
  final TextEditingController controller;
  final String label;
  final bool optional;
  final bool allowZero;

  /// Largest allowed value, worked out when the form is checked.
  final double Function()? max;
  final VoidCallback? onChanged;

  String? _problem(String text) {
    if (text.trim().isEmpty) return optional ? null : 'This is required.';
    final v = parseNumber(text);
    if (v == null) return 'Enter a valid number.';
    if (v == 0 && !allowZero) return 'Enter a number above zero.';
    final limit = max?.call();
    // Totals are multiplied, so they can be off by a tiny fraction.
    if (limit != null && v > limit + 0.005) return 'This is more than the total.';
    return null;
  }

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textDirection: TextDirection.ltr,
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9۰-۹٠-٩.,،٬٫]')), LengthLimitingTextInputFormatter(18)],
        decoration: InputDecoration(label: TrLabel(label), errorMaxLines: 2),
        onChanged: onChanged == null ? null : (_) => onChanged!(),
        validator: (v) {
          final problem = _problem(v ?? '');
          return problem == null ? null : tr(context, problem);
        },
      );
}

/// Translated choices. A saved [value] that is no longer offered stays selectable.
class ChoiceInput extends StatelessWidget {
  const ChoiceInput({super.key, required this.value, required this.label, required this.options, required this.onChanged});
  final String value;
  final String label;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: value,
        decoration: InputDecoration(label: TrLabel(label)),
        items: [for (final o in {if (!options.contains(value)) value, ...options}) DropdownMenuItem(value: o, child: TrText(o, maxLines: 1, overflow: TextOverflow.ellipsis))],
        onChanged: (v) => onChanged(v ?? value),
      );
}

/// Quantity and unit side by side.
class QuantityRow extends StatelessWidget {
  const QuantityRow({super.key, required this.controller, required this.unit, required this.onUnit, this.onChanged, this.allowZero = false});
  final TextEditingController controller;
  final String unit;
  final ValueChanged<String> onUnit;
  final VoidCallback? onChanged;
  final bool allowZero;

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: NumberInput(controller: controller, label: 'Quantity', allowZero: allowZero, onChanged: onChanged)),
        const SizedBox(width: 10),
        Expanded(child: ChoiceInput(value: unit, label: 'Unit', options: itemUnits, onChanged: onUnit)),
      ]);
}

/// Customer picker. Nothing is chosen in advance when there are several, so a
/// record cannot land on the wrong person by accident.
class CustomerInput extends StatelessWidget {
  const CustomerInput({super.key, required this.store, required this.value, required this.onChanged, this.showBalance = false});
  final KhataStore store;
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool showBalance;

  static String? initial(KhataStore store, String? wanted) =>
      store.customerById(wanted ?? '')?.id ?? (store.customers.length == 1 ? store.customers.single.id : null);

  String _name(BuildContext context, Customer c) => showBalance ? '${c.name} (${fmtPkr(context, store.balanceForCustomer(c.id))})' : c.name;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: value,
        decoration: const InputDecoration(label: TrLabel('Customer')),
        items: [for (final c in store.customers) DropdownMenuItem(value: c.id, child: Text(_name(context, c), maxLines: 1, overflow: TextOverflow.ellipsis))],
        onChanged: onChanged,
        validator: (v) => v == null ? tr(context, 'Choose a customer.') : null,
      );
}

class DateInput extends StatelessWidget {
  const DateInput({super.key, required this.value, required this.onChanged});
  final DateTime value;
  final ValueChanged<DateTime> onChanged;

  Future<void> _pick(BuildContext context) async {
    final first = DateTime(2020);
    final day = await showDatePicker(
      context: context,
      initialDate: value,
      firstDate: value.isBefore(first) ? value : first,
      lastDate: DateTime(2100),
    );
    if (day == null || !context.mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(value));
    if (!context.mounted) return;
    onChanged(DateTime(day.year, day.month, day.day, time?.hour ?? value.hour, time?.minute ?? value.minute));
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: () => _pick(context),
        icon: const Icon(Icons.calendar_today_outlined, size: 18),
        label: Text(fmtDateTime(context, value)),
      );
}

class TotalLine extends StatelessWidget {
  const TotalLine(this.amount, {super.key});
  final double amount;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          const Expanded(child: TrText('Total', style: TextStyle(fontWeight: FontWeight.w600))),
          Flexible(flex: 2, child: Align(alignment: AlignmentDirectional.centerEnd, heightFactor: 1, child: FittedBox(fit: BoxFit.scaleDown, child: Text(fmtPkr(context, amount), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.primary))))),
        ]),
      );
}
