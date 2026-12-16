import 'package:material_ui/material_ui.dart';

import '../../core/models/expense_record.dart';
import '../../core/services/app_scope.dart';
import '../../core/services/khata_store.dart';
import '../../core/services/lang_controller.dart';
import '../../core/services/voice_command_parser.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/numbers.dart';
import '../../shared/widgets/form_dialog.dart';
import '../../shared/widgets/records_ui.dart';

const _categories = ['Rent', 'Transport', 'Electricity', 'Labour', 'Packaging', 'Other'];

class ExpensesScreen extends StatelessWidget {
  const ExpensesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return RecordsPage(
      title: 'Expenses',
      subtitle: 'Track shop rent, transport, utilities and more.',
      action: FilledButton.icon(onPressed: () => showExpenseDialog(context, store), icon: const Icon(Icons.add), label: const TrText('Add')),
      child: RecordList<ExpenseRecord>(
        items: store.expenses,
        idOf: (e) => e.id,
        deleteTitle: 'Delete expense?',
        deleteBody: 'This will remove the expense record.',
        onDelete: (e) => store.deleteExpense(e.id),
        empty: const CenteredEmpty(icon: Icons.account_balance_wallet_outlined, title: 'No expenses yet', subtitle: 'Add business expenses to include in profit calculations.'),
        tile: (e) => ListTile(
          onTap: () => showExpenseDialog(context, store, existing: e),
          leading: const IconBox(icon: Icons.payments_outlined),
          title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('${tr(context, e.category)} • ${tr(context, e.paymentMethod)}\n${fmtDateTime(context, e.date)}'),
          isThreeLine: true,
          trailing: Text(fmtPkr(context, e.amount), style: TextStyle(fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
        ),
      ),
    );
  }
}

/// Adds an expense, or edits [existing].
Future<void> showExpenseDialog(BuildContext context, KhataStore store, {ExpenseRecord? existing, VoiceIntent? voiceIntent}) async {
  final value = existing?.amount ?? voiceIntent?.number('amount') ?? voiceIntent?.number('total');
  final title = TextEditingController(text: existing?.title ?? voiceIntent?.text('title'));
  final amount = TextEditingController(text: value == null ? '' : numberText(value));
  final note = TextEditingController(text: existing?.note);
  final said = voiceIntent?.text('category');
  String category = existing?.category ?? (_categories.contains(said) ? said! : 'Other');
  String method = existing?.paymentMethod ?? 'Cash';
  DateTime date = existing?.date ?? DateTime.now();
  await showRecordForm(
    context,
    title: existing == null ? 'Add Expense' : 'Edit Expense',
    controllers: [title, amount, note],
    note: 'Expense saved',
    fields: (context, refresh) => [
      TextInput(controller: title, label: 'Expense title *', required: true),
      ChoiceInput(value: category, label: 'Category', options: _categories, onChanged: (v) => category = v),
      NumberInput(controller: amount, label: 'Amount ({cur}) *'),
      ChoiceInput(value: method, label: 'Payment method', options: const ['Cash', 'Bank', 'Other'], onChanged: (v) => method = v),
      TextInput(controller: note, label: 'Note (optional)', maxLength: 1000),
      DateInput(
        value: date,
        onChanged: (v) {
          date = v;
          refresh();
        },
      ),
    ],
    onSave: () {
      final a = parseNumber(amount.text) ?? 0;
      return existing == null
          ? store.addExpense(title: title.text, category: category, amount: a, paymentMethod: method, note: note.text, date: date)
          : store.updateExpense(ExpenseRecord(id: existing.id, title: title.text.trim(), category: category, amount: a, date: date, paymentMethod: method, note: note.text.trim()));
    },
  );
}
