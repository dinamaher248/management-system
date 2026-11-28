import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'dart:ui' as ui;

import '../../../data/entity/expense.dart';
import '../../cubit/expenses_cubit.dart';

class ExpenseDialog extends StatefulWidget {
  final Expense? existing;
  const ExpenseDialog({super.key, this.existing});

  @override
  State<ExpenseDialog> createState() => _ExpenseDialogState();
}

class _ExpenseDialogState extends State<ExpenseDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountCtrl;
  late final TextEditingController _descCtrl;
  late String _selectedCategory;
  late DateTime _selectedDate;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _amountCtrl = TextEditingController(
      text: e != null ? e.amount.toStringAsFixed(2) : '',
    );
    _descCtrl = TextEditingController(text: e?.description ?? '');
    _selectedCategory =
        (e?.category != null && Expense.categories.contains(e!.category))
        ? e.category!
        : Expense.categories.first;
    _selectedDate = e != null
        ? (DateTime.tryParse(e.date) ?? DateTime.now())
        : DateTime.now();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0.0;
    final cubit = context.read<ExpensesCubit>();
    final values = {
      'amount': amount,
      'description': _descCtrl.text.trim(),
      'category': _selectedCategory,
      'date': DateFormat('yyyy-MM-dd').format(_selectedDate),
      'created_at': DateTime.now().toIso8601String(),
    };

    if (_isEdit) {
      await cubit.update(widget.existing!.id, values);
    } else {
      await cubit.add(values);
    }

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 350, vertical: 40),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xffFFF3E0),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_rounded,
                        color: Color(0xffE65100),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      _isEdit ? 'تعديل مصروف' : 'إضافة مصروف جديد',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xff0D1F35),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _buildLabel('المبلغ'),
                TextFormField(
                  controller: _amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: _inputDeco('0.00', Icons.attach_money),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'أدخل المبلغ';
                    final n = double.tryParse(v);
                    if (n == null || n <= 0) {
                      return 'أدخل مبلغاً صحيحاً أكبر من صفر';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                _buildLabel('الوصف'),
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 2,
                  decoration: _inputDeco(
                    'مثال: تعبئة وقود السيارة',
                    Icons.description_outlined,
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'أدخل وصف المصروف'
                      : null,
                ),
                const SizedBox(height: 14),
                _buildLabel('التصنيف'),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCategory,
                  decoration: _inputDeco(
                    'اختر التصنيف',
                    Icons.category_outlined,
                  ),
                  items: Expense.categories
                      .map(
                        (cat) => DropdownMenuItem(value: cat, child: Text(cat)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedCategory = v);
                  },
                ),
                const SizedBox(height: 14),
                _buildLabel('التاريخ'),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xffF4F6FB),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          color: Color(0xff6B7A8D),
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          DateFormat('dd/MM/yyyy').format(_selectedDate),
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xff0D1F35),
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.arrow_drop_down,
                          color: Color(0xff6B7A8D),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('إلغاء'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: _save,
                        icon: const Icon(Icons.save),
                        label: Text(_isEdit ? 'حفظ التعديل' : 'إضافة'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xffE65100),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: Color(0xff6B7A8D),
      ),
    ),
  );

  InputDecoration _inputDeco(String hint, IconData icon) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Color(0xff6B7A8D), fontSize: 13),
    prefixIcon: Icon(icon, size: 18, color: const Color(0xff6B7A8D)),
    filled: true,
    fillColor: const Color(0xffF4F6FB),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xff1565C0), width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Colors.red),
    ),
  );
}
