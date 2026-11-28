import 'package:flutter/material.dart';

/// Chip يُعرض حالة الفاتورة (مدفوعة / غير مدفوعة / جزئية)
/// مشترك بين جدول الفواتير ونافذة الـ Preview
class InvoiceStatusChip extends StatelessWidget {
  final String status;
  final bool withBorder;

  const InvoiceStatusChip({
    super.key,
    required this.status,
    this.withBorder = false,
  });

  static const _colors = {
    'paid': Colors.green,
    'unpaid': Colors.red,
    'partial': Colors.orange,
  };

  static const _labels = {
    'paid': 'مدفوعة',
    'unpaid': 'غير مدفوعة',
    'partial': 'جزئية',
  };

  @override
  Widget build(BuildContext context) {
    final color = _colors[status] ?? Colors.grey;
    final label = _labels[status] ?? status;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: withBorder ? Border.all(color: color.withValues(alpha: 0.4)) : null,
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}
