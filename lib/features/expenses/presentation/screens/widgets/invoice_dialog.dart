import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'dart:ui' as ui;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../../invoices/domain/entities/bill_invoice.dart';
import '../../../../invoices/presentation/cubit/billing_cubit.dart';
import '../../../data/entity/expense.dart';
import '../../cubit/expenses_cubit.dart';

class InvoiceDialog extends StatefulWidget {
  /// لو موجودة → وضع تعديل، ولو null → وضع إضافة جديدة
  final BillInvoice? existingBill;

  /// id المصروف المرتبط بالفاتورة (مطلوب في وضع التعديل)
  final int? existingExpenseId;
  const InvoiceDialog({super.key, this.existingBill, this.existingExpenseId});

  bool get isEdit => existingBill != null;

  @override
  State<InvoiceDialog> createState() => _InvoiceDialogState();
}

class _InvoiceDialogState extends State<InvoiceDialog> {
  final _formKey = GlobalKey<FormState>();

  final _customerNameCtrl = TextEditingController();
  final _countCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _nowlonCtrl = TextEditingController(text: '0');
  final _hebaCtrl = TextEditingController(text: '0');
  final _commissionCtrl = TextEditingController(text: '0');
  final _workersCtrl = TextEditingController(text: '0');

  // ── خاص بوضع التعديل: إجمالي البضاعة قابل للتعديل مباشرة ──
  late final TextEditingController _grossTotalEditCtrl;

  DateTime _selectedDate = DateTime.now();

  double _accumulatedGrossTotal = 0.0;
  final List<String> _addedItemsSummary = [];

  double _finalNetPayable = 0.0;
  bool get _isEdit => widget.isEdit;

  @override
  void initState() {
    super.initState();

    if (_isEdit) {
      // ── تعبئة الحقول من الفاتورة الموجودة ──
      final bill = widget.existingBill!;
      _customerNameCtrl.text = bill.customerName;
      _nowlonCtrl.text = bill.nowlon.toStringAsFixed(2);
      _hebaCtrl.text = bill.heba.toStringAsFixed(2);
      // العمولة كانت محفوظة كقيمة (مبلغ) لا كنسبة، فبنعرضها كمبلغ ونحسب
      // عمولة 0% افتراضياً عشان مانكررش حساب نسبة من قيمة محفوظة سلفاً
      final originalCommissionPercent = bill.grossTotal > 0
          ? (bill.commission / bill.grossTotal * 100)
          : 0.0;
      _commissionCtrl.text = originalCommissionPercent.toStringAsFixed(2);
      _workersCtrl.text = bill.workers.toStringAsFixed(2);
      _accumulatedGrossTotal = bill.grossTotal;
      _grossTotalEditCtrl = TextEditingController(
        text: bill.grossTotal.toStringAsFixed(2),
      );
      _selectedDate = DateTime.tryParse(bill.invoiceDate) ?? DateTime.now();
      _grossTotalEditCtrl.addListener(_calculateFinalNetEditMode);
    } else {
      _grossTotalEditCtrl = TextEditingController();
    }
    _countCtrl.addListener(_calculateFinalNet);
    _priceCtrl.addListener(_calculateFinalNet);
    _nowlonCtrl.addListener(
      _isEdit ? _calculateFinalNetEditMode : _calculateFinalNet,
    );
    _hebaCtrl.addListener(
      _isEdit ? _calculateFinalNetEditMode : _calculateFinalNet,
    );
    _commissionCtrl.addListener(
      _isEdit ? _calculateFinalNetEditMode : _calculateFinalNet,
    );
    _workersCtrl.addListener(
      _isEdit ? _calculateFinalNetEditMode : _calculateFinalNet,
    );

    if (_isEdit) _calculateFinalNetEditMode();
  }

  double get _liveGrossTotal {
    final double count = double.tryParse(_countCtrl.text.trim()) ?? 0.0;
    final double price = double.tryParse(_priceCtrl.text.trim()) ?? 0.0;
    return _accumulatedGrossTotal + (count * price);
  }

  void _addItemToAccumulated() {
    final double count = double.tryParse(_countCtrl.text.trim()) ?? 0.0;
    final double price = double.tryParse(_priceCtrl.text.trim()) ?? 0.0;

    if (count <= 0 || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال عدد وسعر صحيحين لإضافتهما.')),
      );
      return;
    }

    final itemTotal = count * price;
    setState(() {
      _accumulatedGrossTotal += itemTotal;
      _addedItemsSummary.add('($count عدد × $price ج) = $itemTotal ج');
      _countCtrl.clear();
      _priceCtrl.clear();
      _calculateFinalNet();
    });
  }

  void _calculateFinalNet() {
    final double nowlon = double.tryParse(_nowlonCtrl.text.trim()) ?? 0.0;
    final double heba = double.tryParse(_hebaCtrl.text.trim()) ?? 0.0;
    final double commissionPercentage =
        double.tryParse(_commissionCtrl.text.trim()) ?? 0.0;
    final double workers = double.tryParse(_workersCtrl.text.trim()) ?? 0.0;

    final double liveGross = _liveGrossTotal;
    final double commissionValue = (liveGross * commissionPercentage) / 100;
    final totalDeductions = nowlon + heba + commissionValue + workers;
    setState(() {
      _finalNetPayable = liveGross - totalDeductions;
    });
  }

  /// نفس الحساب لكن في وضع التعديل بإجمالي بضاعة قابل للتعديل مباشرة
  void _calculateFinalNetEditMode() {
    final double gross =
        double.tryParse(_grossTotalEditCtrl.text.trim()) ?? 0.0;
    final double nowlon = double.tryParse(_nowlonCtrl.text.trim()) ?? 0.0;
    final double heba = double.tryParse(_hebaCtrl.text.trim()) ?? 0.0;
    final double commissionPercentage =
        double.tryParse(_commissionCtrl.text.trim()) ?? 0.0;
    final double workers = double.tryParse(_workersCtrl.text.trim()) ?? 0.0;

    final double commissionValue = (gross * commissionPercentage) / 100;
    final totalDeductions = nowlon + heba + commissionValue + workers;

    setState(() {
      _accumulatedGrossTotal = gross;
      _finalNetPayable = gross - totalDeductions;
    });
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

  Future<void> _saveInvoiceAsExpense() async {
    if (!_formKey.currentState!.validate()) return;

    // في وضع الإضافة: تثبيت الصنف الحالي لو موجود
    if (!_isEdit) {
      final double count = double.tryParse(_countCtrl.text.trim()) ?? 0.0;
      final double price = double.tryParse(_priceCtrl.text.trim()) ?? 0.0;
      if (count > 0 && price > 0) {
        final itemTotal = count * price;
        _accumulatedGrossTotal += itemTotal;
        _addedItemsSummary.add('($count عدد × $price ج) = $itemTotal ج');
        _countCtrl.clear();
        _priceCtrl.clear();
        _calculateFinalNet();
      }
    }
    if (_finalNetPayable <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('المبلغ النهائي يجب أن يكون أكبر من الصفر.'),
        ),
      );
      return;
    }

    final now = DateTime.now();
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final commissionValue = _isEdit
        ? (_accumulatedGrossTotal *
                  (double.tryParse(_commissionCtrl.text.trim()) ?? 0.0)) /
              100
        : (_accumulatedGrossTotal *
                  (double.tryParse(_commissionCtrl.text.trim()) ?? 0.0)) /
              100;

    final expenseCubit = context.read<ExpensesCubit>();
    final billCubit = context.read<BillInvoicesCubit>();

    final String description =
        'فاتورة لعميل: ${_customerNameCtrl.text.trim()} '
        '| البضاعة: ${_isEdit ? _accumulatedGrossTotal.toStringAsFixed(2) + " ج" : _addedItemsSummary.join(' + ')} '
        '| نولون: ${_nowlonCtrl.text} | هبة: ${_hebaCtrl.text} '
        '| عمولة: ${_commissionCtrl.text} | عمال: ${_workersCtrl.text}';

    if (_isEdit) {
      // ── وضع التعديل: تحديث الفاتورة والمصروف المرتبط بها ──
      final billId = widget.existingBill!.id;

      await billCubit.updateBillInvoice(billId, {
        'customer_name': _customerNameCtrl.text.trim(),
        'gross_total': _accumulatedGrossTotal,
        'nowlon': double.tryParse(_nowlonCtrl.text.trim()) ?? 0.0,
        'heba': double.tryParse(_hebaCtrl.text.trim()) ?? 0.0,
        'commission': commissionValue,
        'workers': double.tryParse(_workersCtrl.text.trim()) ?? 0.0,
        'net_total': _finalNetPayable,
        'invoice_date': dateStr,
      });

      if (widget.existingExpenseId != null) {
        await expenseCubit.update(widget.existingExpenseId!, {
          'amount': _finalNetPayable,
          'description': description,
          'date': dateStr,
        });
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم تعديل الفاتورة، الصافي الجديد: ${_finalNetPayable.toStringAsFixed(2)} ج',
            ),
          ),
        );
      }
    } else {
      // ── وضع الإضافة: إنشاء فاتورة جديدة + مصروف مرتبط بها ──
      final invoiceData = {
        'invoice_number': 'BILL${now.millisecondsSinceEpoch}',
        'invoice_type': 'outgoing',
        'customer_name': _customerNameCtrl.text.trim(),
        'gross_total': _accumulatedGrossTotal,
        'nowlon': double.tryParse(_nowlonCtrl.text.trim()) ?? 0.0,
        'heba': double.tryParse(_hebaCtrl.text.trim()) ?? 0.0,
        'commission': commissionValue,
        'workers': double.tryParse(_workersCtrl.text.trim()) ?? 0.0,
        'net_total': _finalNetPayable,
        'invoice_date': dateStr,
        'items_summary': _addedItemsSummary.join(' | '),
      };

      // ننشئ الفاتورة أولاً ونحصل على الـ id بتاعها
      final billId = await billCubit.createBillInvoiceAndGetId(invoiceData);

      await expenseCubit.add({
        'amount': _finalNetPayable,
        'description': description,
        'category': Expense.categories.first,
        'date': dateStr,
        'created_at': now.toIso8601String(),
        'related_bill_invoice_id': billId, // ← الربط
      });
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم تسجيل الفاتورة بمبلغ ${_finalNetPayable.toStringAsFixed(2)} ج',
            ),
          ),
        );
      }
    }
  }

  // ميزة الطباعة: توليد ملف PDF بشكل سريع وإرساله للطابعة
  Future<void> _printInvoice() async {
    if (!_formKey.currentState!.validate()) return;

    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        pageFormat:
            PdfPageFormat.roll80, // مناسب لطابعات الفواتير الصغيرة الحرارية
        build: (pw.Context context) {
          return pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(
                  child: pw.Text(
                    'فاتورة صادرة - سوق الجملة',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.Divider(),
                pw.Text(
                  'التاريخ: ${DateFormat('dd/MM/yyyy').format(_selectedDate)}',
                ),
                pw.Text('العميل: ${_customerNameCtrl.text}'),
                pw.Divider(),

                pw.Text(
                  'إجمالي البضاعة: ${_liveGrossTotal.toStringAsFixed(2)} ج',
                ),
                pw.Divider(),
                pw.Text('نولون: ${_nowlonCtrl.text} ج'),
                pw.Text('هبة: ${_hebaCtrl.text} ج'),
                pw.Text(
                  'عمولة (${_commissionCtrl.text}%): ${(_liveGrossTotal * (double.tryParse(_commissionCtrl.text.trim()) ?? 0.0) / 100).toStringAsFixed(2)} ج',
                ),
                pw.Divider(),
                pw.Text(
                  'صافي المبلغ المدفوع للعميل:',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
                pw.Text(
                  '${_finalNetPayable.toStringAsFixed(2)} ج',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );

    // رسالة تنبيهية مؤقتة
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'جاهز للطباعة! قومي بتفعيل حزمة pdf و printing لإرسالها للطابعة فوراً.',
        ),
      ),
    );
  }

  @override
  void dispose() {
    _customerNameCtrl.dispose();
    _countCtrl.dispose();
    _priceCtrl.dispose();
    _nowlonCtrl.dispose();
    _hebaCtrl.dispose();
    _commissionCtrl.dispose();
    _workersCtrl.dispose();
    _grossTotalEditCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 500),
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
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
                          Icons.receipt_long,
                          color: Color(0xffE65100),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _isEdit ? 'تعديل فاتورة التوريد' : 'فاتورة توريد جديدة',
                        style: const TextStyle(
                          fontSize: 18,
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
                  const Divider(height: 24),
                  _buildLabel('تاريخ الفاتورة'),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: _pickDate,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xffF4F6FB),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today_rounded,
                                  size: 16,
                                  color: Color(0xff6B7A8D),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  DateFormat(
                                    'dd/MM/yyyy',
                                  ).format(_selectedDate),
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildLabel('اسم العميل'),
                  TextFormField(
                    controller: _customerNameCtrl,
                    decoration: _inputDeco(
                      'أدخل اسم العميل كاملاً',
                      Icons.person_outline,
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'يرجى إدخال اسم العميل'
                        : null,
                  ),
                  const SizedBox(height: 16),

                  // ── وضع الإضافة: عدد + سعر لكل صنف ──
                  // ── وضع التعديل: إجمالي البضاعة مباشرة ──
                  if (_isEdit) ...[
                    _buildLabel('إجمالي البضاعة'),
                    TextFormField(
                      controller: _grossTotalEditCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: _inputDeco('0.00', Icons.calculate_outlined),
                    ),
                  ] else ...[
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('العدد'),
                              TextFormField(
                                controller: _countCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: _inputDeco('0', Icons.pin_outlined),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('السعر'),
                              TextFormField(
                                controller: _priceCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: _inputDeco(
                                  '0.00',
                                  Icons.attach_money,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xffE8F5E9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calculate_outlined,
                            size: 18,
                            color: Color(0xff2E7D32),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'إجمالي البضاعة (تلقائي): ${_liveGrossTotal.toStringAsFixed(2)} ج',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xff2E7D32),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: _addItemToAccumulated,
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(
                            0xffE65100,
                          ).withValues(alpha: 0.1),
                          foregroundColor: const Color(0xffE65100),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.playlist_add_rounded, size: 20),
                        label: const Text(
                          'إضافة صنف جديد (اختياري)',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    if (_addedItemsSummary.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'الأصناف المثبتة سابقاً:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            ..._addedItemsSummary.map(
                              (item) => Text(
                                '• $item',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.blueGrey,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],

                  const SizedBox(height: 16),
                  const Text(
                    'الخصومات والمصاريف الصادرة مسبقاً:',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xff1565C0),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('نولون'),
                            TextFormField(
                              controller: _nowlonCtrl,
                              keyboardType: TextInputType.number,
                              decoration: _inputDeco(
                                '0',
                                Icons.local_shipping_outlined,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('وهبة / إكرامية'),
                            TextFormField(
                              controller: _hebaCtrl,
                              keyboardType: TextInputType.number,
                              decoration: _inputDeco(
                                '0',
                                Icons.volunteer_activism_outlined,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('عمولة %'),
                            TextFormField(
                              controller: _commissionCtrl,
                              keyboardType: TextInputType.number,
                              decoration: _inputDeco(
                                '0',
                                Icons.percent_rounded,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('م/ عمال'),
                            TextFormField(
                              controller: _workersCtrl,
                              keyboardType: TextInputType.number,
                              decoration: _inputDeco('0', Icons.person),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xffFFF3E0),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xffFFE0B2)),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'صافي المبلغ المطلوب صرفه م الخزنة للعميل',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xffE65100),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${_finalNetPayable.toStringAsFixed(2)} جنيهاً',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: Color(0xffE65100),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _printInvoice,
                          icon: const Icon(Icons.print),
                          label: const Text('طباعة'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xff64748B),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: _saveInvoiceAsExpense,
                          icon: const Icon(Icons.check_circle_outline),
                          label: Text(
                            _isEdit ? 'حفظ التعديل' : 'صرف وتسجيل بالخزنة',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xffE65100),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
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
      ),
    );
  }

  Widget _buildLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 4, top: 4),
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
    prefixIcon: Icon(icon, size: 16, color: const Color(0xff6B7A8D)),
    filled: true,
    fillColor: const Color(0xffF4F6FB),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
