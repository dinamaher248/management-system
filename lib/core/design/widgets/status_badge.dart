import 'package:flutter/material.dart';

import '../app_tokens.dart';

enum PaymentStatus { cash, credit, overdue }

/// Component 5: status badge. cash = green, credit = orange, overdue = red.
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key});

  final PaymentStatus status;

  String get _label => switch (status) {
        PaymentStatus.cash => 'نقدي',
        PaymentStatus.credit => 'آجل',
        PaymentStatus.overdue => 'متأخر',
      };

  Color get _color => switch (status) {
        PaymentStatus.cash => AppTokens.success,
        PaymentStatus.credit => AppTokens.secondary,
        PaymentStatus.overdue => AppTokens.danger,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.12),
        borderRadius: AppTokens.borderRadius,
      ),
      child: Text(_label, style: AppType.bodyBold.copyWith(color: _color)),
    );
  }
}
