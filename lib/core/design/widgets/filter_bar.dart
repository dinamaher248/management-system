import 'package:flutter/material.dart';

import '../app_tokens.dart';
import 'date_field.dart';
import 'form_fields.dart';
import 'page_header.dart';

/// One filter row above a table: a date range, dropdowns, and a reset button.
/// Every part is optional, so a page uses only the filters it needs.
class FilterBar extends StatelessWidget {
  const FilterBar({
    super.key,
    this.from,
    this.to,
    this.onFromChanged,
    this.onToChanged,
    this.dropdowns = const [],
    this.onReset,
    this.hasFilters = false,
  });

  /// Date range; omit both to leave dates out of the row.
  final DateTime? from;
  final DateTime? to;
  final ValueChanged<DateTime?>? onFromChanged;
  final ValueChanged<DateTime?>? onToChanged;

  /// Extra dropdown filters, already built (see [FilterDropdown]).
  final List<Widget> dropdowns;

  final VoidCallback? onReset;

  /// True when at least one filter is set, so the reset button shows.
  final bool hasFilters;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppTokens.s2,
      runSpacing: AppTokens.s1,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (onFromChanged != null)
          AppFilterDateField(
            label: 'من تاريخ',
            value: from,
            onChanged: onFromChanged!,
          ),
        if (onToChanged != null)
          AppFilterDateField(
            label: 'إلى تاريخ',
            value: to,
            onChanged: onToChanged!,
          ),
        ...dropdowns,
        if (hasFilters && onReset != null)
          SecondaryButton(label: 'مسح الفلاتر', onPressed: onReset),
      ],
    );
  }
}

/// A dropdown filter with an \"الكل\" entry, for [FilterBar].
/// [value] is null when no filter is applied.
class FilterDropdown extends StatelessWidget {
  const FilterDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.width = 210,
  });

  final String label;

  /// Selected id, or null for \"الكل\".
  final int? value;

  /// id -> text shown in the list.
  final Map<int, String> items;
  final ValueChanged<int?> onChanged;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: AppDropdownField<int>(
        label: label,
        value: value ?? 0,
        items: {
          0: 'الكل',
          for (final e in items.entries) e.key: e.value,
        },
        onChanged: (v) => onChanged(v == null || v == 0 ? null : v),
      ),
    );
  }
}
