import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_tokens.dart';

class TableColumnDef<T> {
  const TableColumnDef({
    required this.title,
    required this.cell,
    this.flex = 1,
    this.minWidth = 100,
  });

  final String title;
  final Widget Function(BuildContext context, T row) cell;

  /// Share of the available width.
  final int flex;

  /// The table scrolls horizontally if the columns need more than the screen.
  final double minWidth;
}

/// Component 2: simple table with a FIXED header row and ALWAYS-VISIBLE
/// scrollbars (vertical, plus horizontal when the columns do not fit).
///
/// Must be placed where its height is bounded (e.g. inside [Expanded]).
class SimpleTable<T> extends StatefulWidget {
  const SimpleTable({
    super.key,
    required this.columns,
    required this.rows,
    this.onRowTap,
    this.emptyText = 'لا توجد بيانات',
  });

  final List<TableColumnDef<T>> columns;
  final List<T> rows;
  final void Function(T row)? onRowTap;
  final String emptyText;

  @override
  State<SimpleTable<T>> createState() => _SimpleTableState<T>();
}

class _SimpleTableState<T> extends State<SimpleTable<T>> {
  final _h = ScrollController();
  final _v = ScrollController();

  @override
  void dispose() {
    _h.dispose();
    _v.dispose();
    super.dispose();
  }

  Widget _row(BuildContext context, List<Widget> cells, {Color? color, VoidCallback? onTap}) {
    final content = Container(
      color: color,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.s2,
        vertical: 12,
      ),
      child: Row(
        children: [
          for (var i = 0; i < cells.length; i++)
            Expanded(flex: widget.columns[i].flex, child: cells[i]),
        ],
      ),
    );
    return onTap == null ? content : InkWell(onTap: onTap, child: content);
  }

  @override
  Widget build(BuildContext context) {
    final cols = widget.columns;
    final minTotal = cols.fold<double>(0, (s, c) => s + c.minWidth);

    return Container(
      decoration: BoxDecoration(
        color: AppTokens.card,
        borderRadius: AppTokens.borderRadius,
        border: Border.all(color: AppTokens.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, c) {
          final width = math.max(c.maxWidth, minTotal);
          final header = _row(
            context,
            [for (final col in cols) Text(col.title, style: AppType.bodyBold.copyWith(color: AppTokens.primary))],
            color: AppTokens.primary.withValues(alpha: 0.08),
          );

          final body = widget.rows.isEmpty
              ? Center(child: Text(widget.emptyText, style: AppType.secondary))
              : Scrollbar(
                  controller: _v,
                  thumbVisibility: true,
                  trackVisibility: true,
                  child: ListView.builder(
                    controller: _v,
                    itemCount: widget.rows.length,
                    itemBuilder: (context, i) {
                      final r = widget.rows[i];
                      return _row(
                        context,
                        [for (final col in cols) col.cell(context, r)],
                        color: i.isOdd ? AppTokens.background : AppTokens.card,
                        onTap: widget.onRowTap == null ? null : () => widget.onRowTap!(r),
                      );
                    },
                  ),
                );

          return Scrollbar(
            controller: _h,
            thumbVisibility: true,
            trackVisibility: true,
            child: SingleChildScrollView(
              controller: _h,
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: width,
                height: c.maxHeight.isFinite ? c.maxHeight : null,
                child: Column(
                  mainAxisSize: c.maxHeight.isFinite ? MainAxisSize.max : MainAxisSize.min,
                  children: [header, Expanded(child: body)],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
