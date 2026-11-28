import 'package:flutter/material.dart';

import '../../../domain/entities/invoice.dart';
import 'invoice_status_chip.dart';

/// نافذة عرض تفاصيل الفاتورة
class InvoicePreviewDialog extends StatelessWidget {
  final Invoice invoice;
  final VoidCallback onPrint;

  const InvoicePreviewDialog({
    super.key,
    required this.invoice,
    required this.onPrint,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          width: 500,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xff1565C0).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.receipt_long,
                      color: Color(0xff1565C0),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'فاتورة ${invoice.invoiceNumber}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          invoice.customerName,
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  InvoiceStatusChip(status: invoice.status, withBorder: true),
                ],
              ),
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 16),
              _InfoRow(
                label: 'التاريخ',
                value: invoice.date.length >= 10
                    ? invoice.date.substring(0, 10)
                    : invoice.date,
              ),
              _InfoRow(label: 'النوع', value: invoice.transactionType),
              _InfoRow(label: 'الكمية', value: '${invoice.quantity}'),
              _InfoRow(
                label: 'سعر الوحدة',
                value: '${invoice.unitPrice.toStringAsFixed(2)} ج',
              ),
              _InfoRow(
                label: 'الأقفاص المُسلَّمة',
                value: '${invoice.cratesDelivered}',
              ),
              _InfoRow(
                label: 'أقفاص متبقية عند العميل',
                value: '${invoice.currentBalance}',
              ),
              _InfoRow(
                label: 'الخصم',
                value: '${invoice.discount.toStringAsFixed(2)} ج',
              ),
              const Divider(),
              _InfoRow(
                label: 'إجمالي الفاتورة',
                value: '${invoice.amount.toStringAsFixed(2)} ج',
                bold: true,
                color: const Color(0xff1565C0),
              ),
              _InfoRow(
                label: 'المبلغ المدفوع',
                value: '${invoice.paidAmount.toStringAsFixed(2)} ج',
                color: Colors.green,
              ),
              _InfoRow(
                label: 'المبلغ المتبقي',
                value: '${invoice.remainingAmount.toStringAsFixed(2)} ج',
                bold: true,
                color: invoice.remainingAmount > 0 ? Colors.red : Colors.green,
              ),
              if (invoice.notes?.isNotEmpty == true) ...[
                const SizedBox(height: 8),
                _InfoRow(label: 'ملاحظات', value: invoice.notes!),
              ],
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('إغلاق'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onPrint();
                    },
                    icon: const Icon(Icons.picture_as_pdf, size: 18),
                    label: const Text('طباعة'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff1565C0),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? color;

  const _InfoRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: bold ? FontWeight.bold : FontWeight.w500,
                color: color ?? const Color(0xff1E293B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
