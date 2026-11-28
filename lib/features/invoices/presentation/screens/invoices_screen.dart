import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/app_colors.dart';
import '../../../../core/utils/widgets/app_bar_widget.dart';
import '../cubit/billing_cubit.dart';
import 'widgets/bill_invoices_tab.dart';
import 'widgets/classic_invoices_tab.dart';

class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<BillInvoicesCubit>().load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _animController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  // kept for compatibility (not used in body)
  final _searchController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: SharedAppBar(
          title: 'الفواتير',
          icon: Icons.receipt_long_rounded,
        ),
        body: FadeTransition(
          opacity: _fadeAnim,
          child: Column(
            children: [
              // ── Tab Bar ──────────────────────────────────────
              Container(
                color: AppColors.primary,
                child: TabBar(
                  controller: _tabController,
                  indicatorColor: Colors.white,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white60,
                  tabs: const [
                    Tab(
                      text: 'فواتير المبيعات',
                      icon: Icon(Icons.point_of_sale),
                    ),
                    Tab(
                      text: 'الفواتير والمصروفات',
                      icon: Icon(Icons.receipt_long),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: const [
                    ClassicInvoicesTab(),
                    BillInvoicesTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
