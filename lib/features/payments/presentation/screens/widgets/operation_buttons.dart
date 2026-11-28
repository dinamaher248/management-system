import 'package:flutter/material.dart';

import 'op_button.dart';
import 'operation_type.dart';

class OperationButtons extends StatelessWidget {
  final Function(OperationType) onOperationTap;

  const OperationButtons({super.key, required this.onOperationTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        children: [
          Row(
            children: [
              OpButton(
                type: OperationType.collect,
                onTap: () => onOperationTap(OperationType.collect),
              ),
              const SizedBox(width: 8),
              OpButton(
                type: OperationType.receiveEmptyCrates,
                onTap: () => onOperationTap(OperationType.receiveEmptyCrates),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              OpButton(
                type: OperationType.payDeposit,
                onTap: () => onOperationTap(OperationType.payDeposit),
              ),
              const SizedBox(width: 8),
              OpButton(
                type: OperationType.receiveDepositFromCustomer,
                onTap: () =>
                    onOperationTap(OperationType.receiveDepositFromCustomer),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
