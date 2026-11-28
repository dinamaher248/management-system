import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../core/utils/app_colors.dart';

class PaymentTile extends StatelessWidget {
  final Map<String, Object?> payment;
  const PaymentTile({super.key, required this.payment});

  @override
  Widget build(BuildContext context) {
    final type = payment['type'] as String? ?? 'collect';
    final colors = {
      'collect': AppColors.success,
      'receiveEmptyCrates': AppColors.blue,
      'payDeposit': AppColors.orange,
      'receiveDepositFromCustomer': const Color(0xFF6A1B9A),
    };
    final labels = {
      'collect': 'تحصيل',
      'receiveEmptyCrates': 'استلام أقفاص',
      'payDeposit': 'صرف رهن',
      'receiveDepositFromCustomer': 'استلام رهن من العميل',
    };
    final icons = {
      'collect': Icons.payments_rounded,
      'receiveEmptyCrates': Icons.inventory_2_rounded,
      'payDeposit': Icons.account_balance_wallet_rounded,
      'receiveDepositFromCustomer': Icons.move_to_inbox_rounded,
    };

    final color = colors[type] ?? AppColors.success;
    final amount = (payment['amount'] as num?)?.toStringAsFixed(0) ?? '0';
    final customer = (payment['customer_name'] as String?) ?? 'غير محدد';
    final date = payment['created_at'] as String? ?? '';

    return ListTile(
      dense: true,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icons[type], color: color, size: 18),
      ),
      title: Text(
        customer,
        style: GoogleFonts.cairo(fontWeight: FontWeight.w600, fontSize: 13),
      ),
      subtitle: Text(
        labels[type] ?? type,
        style: GoogleFonts.cairo(fontSize: 11, color: AppColors.textSecondary),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '$amount ج',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: color,
            ),
          ),
          Text(
            date.length >= 10 ? date.substring(0, 10) : date,
            style: GoogleFonts.cairo(
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
