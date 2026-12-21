import 'package:flutter/material.dart';

import '../app_tokens.dart';
import 'simple_table.dart';

/// A table for a page that scrolls as one piece.
///
/// Unlike [SimpleTable] it has no inner scroll box: every row renders at its
/// natural height inside the page's own scroll view, and the column header is
/// pinned so it stays visible while the rows scroll under it.
class SliverTable<T> extends StatelessWidget {
  const SliverTable({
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
  Widget build(BuildContext context) {
    return DecoratedSliver(
      decoration: BoxDecoration(
        color: AppTokens.card,
        borderRadius: AppTokens.borderRadius,
        border: Border.all(color: AppTokens.border),
      ),
      sliver: SliverMainAxisGroup(
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: _TableHeaderDelegate(columns),
          ),
          if (rows.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Center(child: Text(emptyText, style: AppType.secondary)),
              ),
            )
          else
            SliverList.builder(
              itemCount: rows.length,
              itemBuilder: (context, i) {
                final row = rows[i];
                final content = Container(
                  color: i.isOdd ? AppTokens.background : AppTokens.card,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.s2,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      for (var c = 0; c < columns.length; c++)
                        Expanded(flex: columns[c].flex, child: columns[c].cell(context, row)),
                    ],
                  ),
                );
                if (onRowTap == null) return content;
                return InkWell(onTap: () => onRowTap!(row), child: content);
              },
            ),
        ],
      ),
    );
  }
}

class _TableHeaderDelegate extends SliverPersistentHeaderDelegate {
  _TableHeaderDelegate(this.columns);

  final List<TableColumnDef<dynamic>> columns;

  static const double _height = 44;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppTokens.s2),
      alignment: AlignmentDirectional.centerStart,
      decoration: BoxDecoration(
        // Opaque: the rows scroll underneath the pinned header.
        color: Color.alphaBlend(
          AppTokens.primary.withValues(alpha: 0.08),
          AppTokens.card,
        ),
        border: const Border(bottom: BorderSide(color: AppTokens.border)),
      ),
      child: Row(
        children: [
          for (final col in columns)
            Expanded(
              flex: col.flex,
              child: Text(
                col.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.bodyBold.copyWith(color: AppTokens.primary),
              ),
            ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_TableHeaderDelegate oldDelegate) =>
      oldDelegate.columns.length != columns.length ||
      !List.generate(
        columns.length,
        (i) => oldDelegate.columns[i].title == columns[i].title,
      ).every((same) => same);
}
