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
