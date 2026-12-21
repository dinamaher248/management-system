import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../presentation/page_data_cubit.dart';
import '../app_tokens.dart';

/// Page frame: padding + the page's loading / error / data states.
class PageBody<T> extends StatelessWidget {
  const PageBody({super.key, required this.builder});

  final Widget Function(BuildContext context, T data) builder;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppTokens.s3),
      child: BlocBuilder<PageDataCubit<T>, PageDataState<T>>(
        builder: (context, state) => switch (state) {
          PageDataLoading<T>() => const Center(child: CircularProgressIndicator()),
          PageDataError<T>(:final message) => Center(
              child: Text(message, style: AppType.body.copyWith(color: AppTokens.danger)),
            ),
          PageDataLoaded<T>(:final data) => builder(context, data),
        },
      ),
    );
  }
}

/// A row of [NumberCard]s that wraps on narrow screens.
class NumberCardsRow extends StatelessWidget {
  const NumberCardsRow({super.key, required this.cards});

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        const gap = AppTokens.s2;
        final perRow = c.maxWidth >= 900 ? cards.length : (c.maxWidth >= 560 ? 2 : 1);
        final w = (c.maxWidth - gap * (perRow - 1)) / perRow;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (final card in cards) SizedBox(width: w, child: card)],
        );
      },
    );
  }
}

/// Frame for a page that scrolls as one piece: [content] (title, cards, tabs,
/// filters) first, then the table's slivers — see `SliverTable`. The whole page
/// scrolls, so a table shows all of its rows instead of a small inner box.
class ScrollingPageBody extends StatefulWidget {
  const ScrollingPageBody({
    super.key,
    required this.content,
    this.tableSlivers = const [],
  });

  final Widget content;
  final List<Widget> tableSlivers;

  @override
  State<ScrollingPageBody> createState() => _ScrollingPageBodyState();
}

class _ScrollingPageBodyState extends State<ScrollingPageBody> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      controller: _controller,
      thumbVisibility: true,
      trackVisibility: true,
      child: CustomScrollView(
        controller: _controller,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.s3,
              AppTokens.s3,
              AppTokens.s3,
              AppTokens.s2,
            ),
            sliver: SliverToBoxAdapter(child: widget.content),
          ),
          if (widget.tableSlivers.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.s3,
                0,
                AppTokens.s3,
                AppTokens.s3,
              ),
              sliver: SliverMainAxisGroup(slivers: widget.tableSlivers),
            ),
        ],
      ),
    );
  }
}

/// Tabs for a page that scrolls as a whole: [TabBarView] needs a bounded
/// height, so the selected tab's content is built by the page itself.
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.tabs,
    required this.index,
    required this.onChanged,
  });

  final List<String> tabs;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < tabs.length; i++)
              InkWell(
                onTap: () => onChanged(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.s2,
                    vertical: AppTokens.s1,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: i == index ? AppTokens.primary : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                  child: Text(
                    tabs[i],
                    style: i == index
                        ? AppType.bodyBold.copyWith(color: AppTokens.primary)
                        : AppType.body.copyWith(color: AppTokens.textSecondary),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Simple tab bar styled for the design system.
class PageTabs extends StatelessWidget {
  const PageTabs({super.key, required this.tabs});

  final List<String> tabs;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TabBar(
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        labelStyle: AppType.bodyBold,
        unselectedLabelStyle: AppType.body,
        labelColor: AppTokens.primary,
        unselectedLabelColor: AppTokens.textSecondary,
        indicatorColor: AppTokens.primary,
        tabs: [for (final t in tabs) Tab(text: t)],
      ),
    );
  }
}
