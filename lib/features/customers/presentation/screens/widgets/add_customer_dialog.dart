import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../cubit/customers_cubit.dart';
import '../../cubit/customers_state.dart';
import 'add_customer_data.dart';
import 'add_meal.dart';
import '../../../../dashboard/presentation/cubit/dashboard_cubit.dart';

class AddCustomerDialog extends StatefulWidget {
  const AddCustomerDialog({
    super.key,
    required this.isMeal,
    this.customerId,
    this.existing,
  });
  final bool isMeal;
  final int? customerId;
  final Map<String, dynamic>? existing;

  @override
  State<AddCustomerDialog> createState() => _AddCustomerDialogState();
}

class _AddCustomerDialogState extends State<AddCustomerDialog> {
  final _formKey = GlobalKey<FormState>();

  // ── حقول بيانات العميل ─────────────────────────────
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();

  // ── حقول الرصيد الافتتاحي ──────────────────────────
  bool _isOldCustomer = false;
  final _openingDebtController = TextEditingController();
  final _openingCratesController = TextEditingController();
  final _openingDepositController = TextEditingController();

  // ── حقول الوجبة ─────────────────────────────────────
  final _tomatoQuantityController = TextEditingController();
  final _unitPriceController = TextEditingController();
  final _cratesDeliveredController = TextEditingController();
  final _discountController = TextEditingController();
  final _cratesReturnedController = TextEditingController();

  // ── ملخص الحساب يُحسب ديناميكياً ────────────────────
  double _calculatedAmount = 0;

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      final e = widget.existing!;

      _nameController.text = e['name'] ?? '';
      _phoneController.text = e['phone'] ?? '';
      _addressController.text = e['address'] ?? '';
      _notesController.text = e['notes'] ?? '';

      final openingDebt = (e['opening_debt'] as num?)?.toDouble() ?? 0;

      final openingCrates = (e['opening_crates'] as int?) ?? 0;

      final openingDeposit =
          (e['opening_deposit_paid'] as num?)?.toDouble() ?? 0;

      // لو فيه أي بيانات افتتاحية يبقى عميل قديم
      _isOldCustomer =
          openingDebt > 0 || openingCrates > 0 || openingDeposit > 0;

      _openingDebtController.text = openingDebt.toString();
      _openingCratesController.text = openingCrates.toString();
      _openingDepositController.text = openingDeposit.toString();
    }

    // استمع للتغييرات لحساب الإجمالي تلقائياً
    _tomatoQuantityController.addListener(_recalculate);
    _unitPriceController.addListener(_recalculate);
    _discountController.addListener(_recalculate);
  }

  /// حساب إجمالي قيمة الوجبة تلقائياً
  void _recalculate() {
    final qty = double.tryParse(_tomatoQuantityController.text) ?? 0.0;
    final price = double.tryParse(_unitPriceController.text) ?? 0.0;
    final discount = double.tryParse(_discountController.text) ?? 0.0;
    // الإجمالي = الكمية × السعر - الخصم
    setState(() => _calculatedAmount = (qty * price) - discount);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    _openingDebtController.dispose();
    _openingCratesController.dispose();
    _openingDepositController.dispose();
    _tomatoQuantityController.dispose();
    _unitPriceController.dispose();
    _cratesDeliveredController.dispose();
    _discountController.dispose();
    _cratesReturnedController.dispose();
    super.dispose();
  }

  Future<void> _saveCustomer() async {
    if (!_formKey.currentState!.validate()) return;

    final cubit = context.read<CustomersCubit>();

    if (widget.isMeal && widget.customerId != null) {
      // ── إضافة وجبة جديدة ─────────────────────────────
      final qty = double.tryParse(_tomatoQuantityController.text) ?? 0.0;
      final unitPrice = double.tryParse(_unitPriceController.text) ?? 0.0;
      final discount = double.tryParse(_discountController.text) ?? 0.0;
      final cratesDelivered =
          int.tryParse(_cratesDeliveredController.text) ?? 0;
      final cratesReturned = int.tryParse(_cratesReturnedController.text) ?? 0;

      // إجمالي قيمة الوجبة = الكمية × السعر - الخصم
      final mealAmount = (qty * unitPrice) - discount;

      // جلب بيانات العميل الحالية
      final state = cubit.state;
      Map<String, dynamic>? existing;
      if (state is CustomersLoaded) {
        final matches = state.customers
            .where((x) => x.id == widget.customerId)
            .toList();
        if (matches.isNotEmpty) {
          final c = matches.first;
          existing = {
            'tomato_quantity': c.tomatoQuantity,
            'tomato_amount': c.tomatoAmount,
            'crates_taken': c.cratesTaken,
            'crates_returned': c.cratesReturned,
          };
        }
      }

      // تجميع القيم الجديدة بإضافة قيم الوجبة إلى القيم الحالية
      final newTomQty = (existing?['tomato_quantity'] as double? ?? 0.0) + qty;

      // إجمالي مبلغ الطماطم المستحق على العميل
      final newTomAmount =
          (existing?['tomato_amount'] as double? ?? 0.0) + mealAmount;

      // إجمالي الأقفاص الخارجة (لا تُضاف الكمية بل عدد الأقفاص المحددة)
      final newCratesTaken =
          (existing?['crates_taken'] as int? ?? 0) + cratesDelivered;

      // إجمالي الأقفاص المرتجعة
      final newCratesReturned =
          (existing?['crates_returned'] as int? ?? 0) + cratesReturned;

      await cubit.addMealForCustomer(
        customerId: widget.customerId!,
        updateValues: {
          'tomato_quantity': newTomQty,
          'tomato_amount': newTomAmount,
          'crates_taken': newCratesTaken,
          'crates_returned': newCratesReturned,
          'notes': _notesController.text.trim(),
        },
        invoiceData: {
          'customer_id': widget.customerId,
          'transaction_type': 'بيع طماطم',
          'quantity': qty.toInt(),
          'unit_price': unitPrice,
          'amount': mealAmount,
          'discount': discount,
          'remaining_amount': mealAmount,
          'crates_delivered': cratesDelivered,
          'crates_returned': cratesReturned,
          'status': 'unpaid',
          'notes': _notesController.text.trim(),
        },
        cratesDelivered: cratesDelivered,
        cratesReturned: cratesReturned,
      );
    } else if (widget.existing != null && widget.existing!['id'] != null) {
      // ── تعديل بيانات العميل ───────────────────────────
      await cubit.updateCustomer(widget.existing!['id'] as int, {
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'notes': _notesController.text.trim(),
        'opening_tomato_debt':
            _isOldCustomer // ← الاسم الصح
            ? double.tryParse(_openingDebtController.text) ?? 0
            : 0,
        'opening_crates': _isOldCustomer
            ? int.tryParse(_openingCratesController.text) ?? 0
            : 0,
        'opening_deposit_paid': _isOldCustomer
            ? double.tryParse(_openingDepositController.text) ?? 0
            : 0,
      });
    } else {
      // ── إضافة عميل جديد ──────────────────────────────
      await cubit.addCustomer({
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'notes': _notesController.text.trim(),

        'tomato_quantity': 0.0,
        'tomato_amount': 0.0,
        'paid_amount': 0.0,
        'deposit_paid': 0.0,
        'crates_taken': 0,
        'crates_returned': 0,

        'opening_tomato_debt': _isOldCustomer
            ? double.tryParse(_openingDebtController.text) ?? 0
            : 0,

        'opening_crates': _isOldCustomer
            ? int.tryParse(_openingCratesController.text) ?? 0
            : 0,

        'opening_deposit_paid': _isOldCustomer
            ? double.tryParse(_openingDepositController.text) ?? 0
            : 0,

        'created_at': DateTime.now().toIso8601String(),
      });
    }

    if (mounted) {
      try {
        context.read<DashboardCubit>().load();
      } catch (_) {}
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        width: 700,
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── العنوان ──────────────────────────────────────
                Row(
                  children: [
                    Icon(
                      widget.isMeal ? Icons.restaurant_menu : Icons.person_add,
                      color: const Color(0xff1565C0),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      widget.isMeal ? 'إضافة وجبة جديدة' : 'إضافة عميل جديد',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // ── الحقول حسب النوع ─────────────────────────────
                if (!widget.isMeal)
                  AddCustomerDataWidget(
                    nameController: _nameController,
                    phoneController: _phoneController,
                    addressController: _addressController,
                    buildTextField: _buildTextField,
                  )
                else
                  AddMealWidget(
                    tomatoQuantityController: _tomatoQuantityController,
                    unitPriceController: _unitPriceController,
                    cratesDeliveredController: _cratesDeliveredController,
                    discountController: _discountController,
                    cratesReturnedController: _cratesReturnedController,
                    buildTextField: _buildTextField,
                  ),

                const SizedBox(height: 16),
                if (!widget.isMeal) ...[
                  const SizedBox(height: 16),

                  // SwitchListTile(
                  //   value: _isOldCustomer,
                  //   title: const Text('عميل قديم'),
                  //   subtitle: const Text('تفعيل الرصيد والأقفاص السابقة'),
                  //   onChanged: (value) {
                  //     setState(() {
                  //       _isOldCustomer = value;

                  //       if (!value) {
                  //         _openingDebtController.clear();
                  //         _openingCratesController.clear();
                  //         _openingDepositController.clear();
                  //       }
                  //     });
                  //   },
                  // ),
                  Material(
                    color: const Color(0xffF8FAFC),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.grey.shade300),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _isOldCustomer,
                      onChanged: (value) {
                        setState(() {
                          _isOldCustomer = value ?? false;
                        });
                      },
                      title: const Text(
                        'عميل قديم (له رصيد سابق)',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: const Text(
                        'تفعيل هذا الخيار لإدخال الرصيد الافتتاحي للعميل',
                      ),
                      controlAffinity: ListTileControlAffinity.leading,
                    ),
                  ),
                ),

                  if (_isOldCustomer) ...[
                    const SizedBox(height: 16),

                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.orange.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        children: [
                          _buildTextField(
                            controller: _openingDebtController,
                            label: 'الرصيد الافتتاحي (مديونية سابقة ج.م)',
                            icon: Icons.account_balance_wallet,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],

                // ── عرض الإجمالي المحسوب (للوجبة فقط) ───────────
                if (widget.isMeal)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xff1565C0).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'إجمالي قيمة الوجبة:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          '${_calculatedAmount.toStringAsFixed(2)} ج',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Color(0xff1565C0),
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 16),

                _buildTextField(
                  controller: _notesController,
                  label: 'ملاحظات',
                  icon: Icons.note_alt,
                  maxLines: 3,
                ),

                const SizedBox(height: 32),

                // ── أزرار الحفظ والإلغاء ─────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('إلغاء'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: _saveCustomer,
                      icon: const Icon(Icons.save),
                      label: const Text('حفظ'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xff1565C0),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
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

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    bool required = false,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: maxLines == 1
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.multiline,
      validator: required
          ? (value) {
              if (value == null || value.trim().isEmpty) {
                return 'هذا الحقل مطلوب';
              }
              return null;
            }
          : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: const Color(0xffF8FAFC),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
