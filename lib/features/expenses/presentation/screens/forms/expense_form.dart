import 'package:flutter/material.dart';

import '../../../../../core/design/design.dart';
import '../../../../../core/di/injection.dart' as di;
import '../../../../../core/presentation/form_helpers.dart';
import '../../../../../core/services/operations_service.dart';
import '../../../data/entity/expense.dart';

class ExpenseForm extends StatefulWidget {
  const ExpenseForm({super.key});

  @override
  State<ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<ExpenseForm> with FormSaver {
  String _category = Expense.categories.first;
  final _amount = TextEditingController();
  final _description = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppFormScreen(
      title: 'مصروف جديد',
      saving: saving,
      error: error,
      onSave: () => save(
        () => di.sl<OperationsService>().addExpense(
          amount: numberOf(_amount),
          category: _category,
          description: _description.text,
          date: isoDate,
        ),
      ),
      fields: [
        AppDropdownField<String>(
          label: 'البند',
          value: _category,
          items: {for (final c in Expense.categories) c: c},
          onChanged: (v) => setState(() => _category = v ?? Expense.categories.first),
        ),
        AppTextField(label: 'المبلغ', controller: _amount, isNumber: true),
        AppTextField(label: 'الوصف', controller: _description),
        AppDateField(value: date, onChanged: (d) => setState(() => date = d)),
      ],
    );
  }
}
