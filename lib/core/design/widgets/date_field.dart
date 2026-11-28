import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../app_tokens.dart';

/// Date picker field. Never earlier than the opening date (19/11/2026).
class AppDateField extends StatelessWidget {
  const AppDateField({
    super.key,
    required this.value,
    required this.onChanged,
    this.label = 'التاريخ',
  });

  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: AppTokens.borderRadius,
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value,
          firstDate: AppConfig.openingDate,
          lastDate: DateTime(2100),
        );
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        child: Text(
          AppConfig.displayDate(AppConfig.isoDate(value)),
          style: AppType.body,
        ),
      ),
    );
  }
}
