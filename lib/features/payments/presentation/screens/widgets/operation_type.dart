import 'package:flutter/material.dart';

enum OperationType {
  collect,
  receiveEmptyCrates,
  payDeposit,
  receiveDepositFromCustomer,
}

extension OperationTypeLabel on OperationType {
  String get label {
    switch (this) {
      case OperationType.collect:
        return 'تحصيل مبلغ';
      case OperationType.receiveEmptyCrates:
        return 'استلام أقفاص فارغة';
      case OperationType.payDeposit:
        return 'صرف رهن الأقفاص';
      case OperationType.receiveDepositFromCustomer:
        return 'استلام رهن من العميل';
    }
  }

  IconData get icon {
    switch (this) {
      case OperationType.collect:
        return Icons.payments_rounded;
      case OperationType.receiveEmptyCrates:
        return Icons.inventory_2_rounded;
      case OperationType.payDeposit:
        return Icons.account_balance_wallet_rounded;
      case OperationType.receiveDepositFromCustomer:
        return Icons.move_to_inbox_rounded;
    }
  }

  Color get color {
    switch (this) {
      case OperationType.collect:
        return const Color(0xFF2E7D32);
      case OperationType.receiveEmptyCrates:
        return const Color(0xFF1565C0);
      case OperationType.payDeposit:
        return const Color(0xFFE65100);
      case OperationType.receiveDepositFromCustomer:
        return const Color(0xFF6A1B9A);
    }
  }
}
