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

/// Optional date for a filter row: "الكل" until a day is picked, with a clear
/// (X) button that brings it back to "الكل".
class AppFilterDateField extends StatelessWidget {
  const AppFilterDateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.width = 190,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final double width;

  @override
  Widget build(BuildContext context) {
    final picked = value;
    return SizedBox(
      width: width,
      child: InkWell(
        borderRadius: AppTokens.borderRadius,
        onTap: () async {
          final first = AppConfig.openingDate;
          final day = await showDatePicker(
            context: context,
            initialDate: picked ?? (AppConfig.defaultOperationDate()),
            firstDate: first,
            lastDate: DateTime(2100),
          );
          if (day != null) onChanged(day);
        },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            suffixIcon: picked == null
                ? const Icon(Icons.calendar_today_outlined, size: 18)
                : IconButton(
                    tooltip: 'إلغاء',
                    icon: const Icon(Icons.close, size: 16),
                    onPressed: () => onChanged(null),
                  ),
          ),
          child: Text(
            picked == null ? 'الكل' : AppConfig.displayDate(AppConfig.isoDate(picked)),
            style: AppType.body,
          ),
        ),
      ),
    );
  }
}
