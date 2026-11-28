import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:ui' as ui;

import '../../../../customers/domain/entities/customer.dart';
import 'operation_type.dart';

class OperationDialog extends StatefulWidget {
  final Customer customer;
  final OperationType type;
  final void Function(Map<String, dynamic>) onSave;

  const OperationDialog({
    super.key,
    required this.customer,
    required this.type,
    required this.onSave,
  });

  @override
  State<OperationDialog> createState() => _OperationDialogState();
}

class _OperationDialogState extends State<OperationDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _cratesCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  // قيمة الرهن المحسوبة تلقائياً عند استلام الأقفاص
  double _calculatedDeposit = 0.0;

  @override
  void initState() {
    super.initState();
    _cratesCtrl.addListener(_recalcDeposit);
  }

  void _recalcDeposit() {
    if (widget.type == OperationType.receiveEmptyCrates) {
      final crates = int.tryParse(_cratesCtrl.text) ?? 0;
      // قيمة الرهن = عدد الأقفاص × سعر القفص
      setState(() => _calculatedDeposit = crates * widget.customer.cratePrice);
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _cratesCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 400, vertical: 20),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Header ──────────────────────────────────────
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: widget.type.color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          widget.type.icon,
                          color: widget.type.color,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.type.label,
                              style: GoogleFonts.cairo(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF0D1F35),
                              ),
                            ),
                            Text(
                              widget.customer.name,
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                color: const Color(0xFF6B7A8D),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ── معلومات العميل الحالية ─────────────────────
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF4F6FB),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        _infoLine(
                          'ديون الطماطم المتبقية',
                          '${widget.customer.customerDebt.toStringAsFixed(0)} ج',
                          Colors.red,
                        ),
                        const SizedBox(height: 4),
                        _infoLine(
                          'أقفاص عنده',
                          '${widget.customer.remainingCrates}',
                          Colors.blue,
                        ),
                        _infoLine(
                          'رهن تم استلامه من العميل',
                          '${widget.customer.depositReceived.toStringAsFixed(0)} ج',
                          const Color(0xFF6A1B9A),
                        ),
                        // _infoLine(
                        //   'رهن مستحق (أقفاص مرتجعة)',
                        //   '${widget.customer.payableDeposit.toStringAsFixed(0)} ج',
                        //   Colors.green,
                        // ),
                        _infoLine(
                          'رهن مصروف (تم دفعه للعميل)',
                          '${widget.customer.depositPaid.toStringAsFixed(0)} ج',
                          Colors.orange,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 16),

                  // ── الحقول ──────────────────────────────────────
                  if (widget.type == OperationType.collect) ...[
                    _buildLabel('المبلغ المحصّل'),
                    _buildNumberField(_amountCtrl, 'أدخل المبلغ بالجنيه'),
                    const SizedBox(height: 8),
                    // تلميح: ديون الطماطم الحالية
                    Text(
                      'ديون الطماطم الحالية: ${widget.customer.customerDebt.toStringAsFixed(0)} ج',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],

                  if (widget.type == OperationType.receiveEmptyCrates) ...[
                    _buildLabel('عدد الأقفاص المستلمة'),
                    _buildNumberField(_cratesCtrl, 'عدد الأقفاص', isInt: true),
                    if (_calculatedDeposit > 0) ...[
                      const SizedBox(height: 12),
                      // عرض قيمة الرهن المحسوبة تلقائياً
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.green.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calculate,
                              color: Colors.green,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'قيمة الرهن المحسوبة:',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  Text(
                                    '${_calculatedDeposit.toStringAsFixed(0)} ج',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green,
                                    ),
                                  ),
                                  Text(
                                    '${_cratesCtrl.text} قفص × ${widget.customer.cratePrice.toStringAsFixed(0)} ج',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                  if (widget.type == OperationType.payDeposit) ...[
                    _buildLabel('قيمة الرهن المصروف للعميل'),
                    _buildNumberField(_amountCtrl, 'أدخل المبلغ بالجنيه'),
                    const SizedBox(height: 8),
                    Text(
                      'الرهن المستحق: ${widget.customer.customerCredit.toStringAsFixed(0)} ج'
                      ' | مصروف: ${widget.customer.depositPaid.toStringAsFixed(0)} ج',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                  if (widget.type ==
                      OperationType.receiveDepositFromCustomer) ...[
                    _buildLabel('قيمة الرهن المستلم من العميل'),
                    _buildNumberField(_amountCtrl, 'أدخل المبلغ بالجنيه'),
                    const SizedBox(height: 8),
                    // معلومات توضيحية
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3E5F5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'تأمين الأقفاص المتوقع: '
                        '${widget.customer.cratesDepositBalance.toStringAsFixed(0)} ج'
                        '\n(${widget.customer.remainingCrates} قفص × '
                        '${widget.customer.cratePrice.toStringAsFixed(0)} ج)',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF6A1B9A),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  _buildLabel('ملاحظات (اختياري)'),
                  TextFormField(
                    controller: _notesCtrl,
                    maxLines: 2,
                    style: GoogleFonts.cairo(fontSize: 13),
                    decoration: _inputDeco('أضف ملاحظة...'),
                  ),
                  const SizedBox(height: 24),

                  // ── أزرار ────────────────────────────────────────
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
                            side: const BorderSide(color: Color(0xFFE8EDF4)),
                          ),
                          child: Text(
                            'إلغاء',
                            style: GoogleFonts.cairo(
                              color: const Color(0xFF6B7A8D),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: () {
                            if (!_formKey.currentState!.validate()) return;

                            // تحديد المبلغ حسب نوع العملية
                            String amountStr;
                            if (widget.type ==
                                OperationType.receiveEmptyCrates) {
                              // عند استلام الأقفاص: المبلغ = عدد الأقفاص
                              amountStr = _cratesCtrl.text;
                            } else {
                              amountStr = _amountCtrl.text;
                            }

                            widget.onSave({
                              'type': widget.type.name,
                              'amount': amountStr,
                              'crates': _cratesCtrl.text,
                              'notes': _notesCtrl.text,
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: widget.type.color,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            'حفظ العملية',
                            style: GoogleFonts.cairo(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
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

  Widget _infoLine(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: GoogleFonts.cairo(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF6B7A8D),
        ),
      ),
    );
  }

  Widget _buildNumberField(
    TextEditingController ctrl,
    String hint, {
    bool isInt = false,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: isInt
          ? TextInputType.number
          : const TextInputType.numberWithOptions(decimal: true),
      style: GoogleFonts.cairo(fontSize: 14),
      decoration: _inputDeco(hint),
      validator: (v) {
        if (v == null || v.isEmpty) return 'هذا الحقل مطلوب';
        final n = double.tryParse(v);
        if (n == null) return 'يرجى إدخال رقم صحيح';
        if (n <= 0) return 'يجب أن يكون الرقم أكبر من صفر';
        return null;
      },
    );
  }

  InputDecoration _inputDeco(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.cairo(color: const Color(0xFF6B7A8D), fontSize: 13),
    filled: true,
    fillColor: const Color(0xFFF4F6FB),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFF2979FF), width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Colors.red),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Colors.red, width: 1.5),
    ),
  );
}
