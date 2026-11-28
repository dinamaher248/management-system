import 'package:flutter/material.dart';

import '../app_tokens.dart';

/// Component 1: number card (small title + big number).
class NumberCard extends StatelessWidget {
  const NumberCard({
    super.key,
    required this.title,
    required this.value,
    this.valueColor,
  });

  final String title;
  final String value;

  /// Use [AppTokens.success] for income, [AppTokens.danger] for debt,
  /// [AppTokens.secondary] for dues.
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTokens.s2),
      decoration: BoxDecoration(
        color: AppTokens.card,
        borderRadius: AppTokens.borderRadius,
        border: Border.all(color: AppTokens.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppType.secondary),
          const SizedBox(height: AppTokens.s1),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.money.copyWith(color: valueColor ?? AppTokens.text),
          ),
        ],
      ),
    );
  }
}
