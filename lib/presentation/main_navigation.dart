import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/di/injection.dart' as di;
import '../core/utils/widgets/header_widget.dart';
import '../features/customers/presentation/cubit/customers_cubit.dart';
import '../features/customers/presentation/cubit/customers_state.dart';
import '../features/customers/presentation/screens/customers_screen.dart';
import '../features/dashboard/presentation/cubit/dashboard_cubit.dart';
import '../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../features/expenses/presentation/cubit/expenses_cubit.dart';
import '../features/expenses/presentation/screens/expenses_screen.dart';
import '../features/hubs/presentation/cubit/hubs_cubit.dart';
import '../features/hubs/presentation/screens/hubs_screen.dart';
import '../features/inventory/presentation/cubit/inventory_cubit.dart';
import '../features/invoices/presentation/cubit/billing_cubit.dart';
import '../features/invoices/presentation/cubit/billing_state.dart';
import '../features/invoices/presentation/cubit/invoices_cubit.dart';
import '../features/invoices/presentation/cubit/invoices_state.dart';
import '../features/invoices/presentation/screens/invoices_screen.dart';
import '../features/payments/presentation/cubit/payments_cubit.dart';
import '../features/payments/presentation/cubit/payments_state.dart';
import '../features/payments/presentation/screens/payment_screen2.dart';
import '../features/products/presentation/cubit/products_cubit.dart';
import '../features/products/presentation/screens/products_screen.dart';
import '../features/purchases/presentation/cubit/purchases_cubit.dart';
import '../features/purchases/presentation/screens/purchases_screen.dart';
import '../features/reports/presentation/screens/reports_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';
import '../features/stock_transfers/presentation/cubit/transfers_cubit.dart';
import '../features/stock_transfers/presentation/screens/transfers_screen.dart';
import '../features/supplier_payments/presentation/cubit/supplier_payments_cubit.dart';
import '../features/suppliers/presentation/cubit/suppliers_cubit.dart';
import '../features/suppliers/presentation/screens/suppliers_screen.dart';
import '../features/treasury/presentation/screens/treasury_screen.dart';

class _SidebarEntry {
  final String title;
  final IconData icon;
  final int screenIndex;
  final String? sectionHeader;

  const _SidebarEntry({
    required this.title,
    required this.icon,
    required this.screenIndex,
    this.sectionHeader,
  });
}

class NavigationShell extends StatefulWidget {
  const NavigationShell({super.key});

  @override
  State<NavigationShell> createState() => _NavigationShellState();
}

class _NavigationShellState extends State<NavigationShell> {
  int _index = 0;
  late final InventoryCubit _inventoryCubit;
  late final DashboardCubit _dashboardCubit;

  final List<_SidebarEntry> _menuEntries = const [
    // ── 1. الرئيسية ──
    _SidebarEntry(
      sectionHeader: 'الرئيسية',
      title: 'لوحة التحكم',
      icon: Icons.dashboard_rounded,
      screenIndex: 0,
    ),

    // ── 2. إدارة البيانات ──
    _SidebarEntry(
      sectionHeader: 'إدارة البيانات',
      title: 'المنتجات والأصناف',
      icon: Icons.inventory_2_outlined,
      screenIndex: 1,
    ),
    _SidebarEntry(
      title: 'الموردون',
      icon: Icons.local_shipping_rounded,
      screenIndex: 2,
    ),
    _SidebarEntry(
      title: 'العملاء',
      icon: Icons.people_alt_rounded,
      screenIndex: 3,
    ),
    _SidebarEntry(
      title: 'المواقع والمخازن والسيارات',
      icon: Icons.warehouse_rounded,
      screenIndex: 4,
    ),

    // ── 3. العمليات ──
    _SidebarEntry(
      sectionHeader: 'العمليات',
      title: 'المشتريات',
      icon: Icons.shopping_cart_rounded,
      screenIndex: 5,
    ),
    _SidebarEntry(
      title: 'التحويلات المخزنية',
      icon: Icons.swap_horiz_rounded,
      screenIndex: 6,
    ),
    _SidebarEntry(
      title: 'فواتير المبيعات',
      icon: Icons.receipt_long_rounded,
      screenIndex: 7,
    ),
    _SidebarEntry(
      title: 'التسويات والمرتجعات',
      icon: Icons.fact_check_rounded,
      screenIndex: 8,
    ),

    // ── 4. الإدارة المالية ──
    _SidebarEntry(
      sectionHeader: 'الإدارة المالية',
      title: 'الخزينة والعهد',
      icon: Icons.account_balance_wallet_rounded,
      screenIndex: 9,
    ),
    _SidebarEntry(
      title: 'تحصيلات العملاء',
      icon: Icons.payments_rounded,
      screenIndex: 10,
    ),
    _SidebarEntry(
      title: 'المصروفات العامة',
      icon: Icons.money_off_rounded,
      screenIndex: 11,
    ),

    // ── 5. التقارير ──
    _SidebarEntry(
      sectionHeader: 'التقارير',
      title: 'التقارير المالية والأرباح',
      icon: Icons.analytics_outlined,
      screenIndex: 12,
    ),

    // ── 6. الإعدادات ──
    _SidebarEntry(
      sectionHeader: 'النظام',
      title: 'الإعدادات والمزامنة',
      icon: Icons.settings_rounded,
      screenIndex: 13,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _inventoryCubit = di.sl<InventoryCubit>();
    _dashboardCubit = di.sl<DashboardCubit>();
    _dashboardCubit.load();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<InventoryCubit>.value(value: _inventoryCubit),
        BlocProvider<DashboardCubit>.value(value: _dashboardCubit),
        BlocProvider<CustomersCubit>(
          create: (_) => di.sl<CustomersCubit>()..load(),
        ),
        BlocProvider<InvoicesCubit>(
          create: (_) => di.sl<InvoicesCubit>()..load(),
        ),
        BlocProvider<PaymentsCubit>(
          create: (_) => di.sl<PaymentsCubit>()..load(),
        ),
        BlocProvider<BillInvoicesCubit>(
          create: (_) => di.sl<BillInvoicesCubit>(),
        ),
        BlocProvider<ExpensesCubit>(
          create: (_) => di.sl<ExpensesCubit>()..load(),
        ),
        BlocProvider<ProductsCubit>(
          create: (_) => di.sl<ProductsCubit>()..load(),
        ),
        BlocProvider<SuppliersCubit>(
          create: (_) => di.sl<SuppliersCubit>()..load(),
        ),
        BlocProvider<HubsCubit>(
          create: (_) => di.sl<HubsCubit>()..load(),
        ),
        BlocProvider<PurchasesCubit>(
          create: (_) => di.sl<PurchasesCubit>()..load(),
        ),
        BlocProvider<TransfersCubit>(
          create: (_) => di.sl<TransfersCubit>()..load(),
        ),
        BlocProvider<SupplierPaymentsCubit>(
          create: (_) => di.sl<SupplierPaymentsCubit>()..load(),
        ),
      ],
      child: MultiBlocListener(
        listeners: [
          BlocListener<CustomersCubit, CustomersState>(
            listener: (context, state) {
              if (state is CustomersLoaded) {
                context.read<DashboardCubit>().load();
              }
            },
          ),
          BlocListener<InvoicesCubit, InvoicesState>(
            listener: (context, state) {
              if (state is InvoicesLoaded) {
                context.read<DashboardCubit>().load();
                context.read<HubsCubit>().load();
              }
            },
          ),
          BlocListener<PaymentsCubit, PaymentsState>(
            listener: (context, state) {
              if (state is PaymentsLoaded) {
                context.read<DashboardCubit>().load();
              }
            },
          ),
          BlocListener<BillInvoicesCubit, BillInvoicesState>(
            listener: (context, state) {
              if (state is BillInvoicesLoaded) {
                context.read<DashboardCubit>().load();
                context.read<ExpensesCubit>().load();
              }
            },
          ),
        ],
        child: Builder(
          builder: (context) {
            final screens = [
              // 0: الرئيسية
              const DashboardScreen(),
              // 1-4: إدارة البيانات
              const ProductsScreen(),
              const SuppliersScreen(),
              const CustomersListScreen(),
              const HubsScreen(),
              // 5-8: العمليات
              const PurchasesScreen(),
              const TransfersScreen(),
              const InvoicesScreen(),
              const HubsScreen(key: ValueKey('hubs_rec_tab'), initialTab: 2),
              // 9-11: الإدارة المالية
              const TreasuryScreen(),
              const PaymentsCollectionsScreen(),
              const ExpensesScreen(),
              // 12: التقارير
              const ReportsScreen(),
              // 13: الإعدادات
              const SettingsScreen(),
            ];

            return Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: Column(
                  children: [
                    const HeaderWidget(),
                    Expanded(
                      child: Row(
                        children: [
                          // ── القائمة الجانبية (Sidebar) ──────────────────
                          Container(
                            width: 260,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xff0D47A1), Color(0xff1565C0)],
                              ),
                            ),
                            child: Column(
                              children: [
                                // Sidebar Brand Header
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                                  decoration: const BoxDecoration(
                                    border: Border(bottom: BorderSide(color: Colors.white12)),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Icon(Icons.local_shipping_rounded, color: Colors.white, size: 22),
                                      ),
                                      const SizedBox(width: 12),
                                      const Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Distribution ERP',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                                letterSpacing: 0.3,
                                              ),
                                            ),
                                            Text(
                                              'نظام إدارة التوزيع',
                                              style: TextStyle(color: Colors.white70, fontSize: 11),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Menu items list
                                Expanded(
                                  child: ListView.builder(
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    itemCount: _menuEntries.length,
                                    itemBuilder: (context, idx) {
                                      final item = _menuEntries[idx];
                                      final isSelected = _index == item.screenIndex;

                                      return Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          if (item.sectionHeader != null)
                                            Padding(
                                              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                                              child: Text(
                                                item.sectionHeader!,
                                                style: TextStyle(
                                                  color: Colors.white.withOpacity(0.55),
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                  letterSpacing: 0.5,
                                                ),
                                              ),
                                            ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                                            child: Material(
                                              color: isSelected ? Colors.white.withOpacity(0.22) : Colors.transparent,
                                              borderRadius: BorderRadius.circular(10),
                                              clipBehavior: Clip.antiAlias,
                                              child: ListTile(
                                              dense: true,
                                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                                              leading: Icon(
                                                item.icon,
                                                color: isSelected ? Colors.white : Colors.white70,
                                                size: 20,
                                              ),
                                              title: Text(
                                                item.title,
                                                style: TextStyle(
                                                  color: isSelected ? Colors.white : Colors.white70,
                                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                                  fontSize: 13.5,
                                                ),
                                              ),
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                              onTap: () => setState(() => _index = item.screenIndex),
                                            ),
                                          ),
                                        ),
                                        ],
                                      );
                                    },
                                  ),
                                ),

                                // Clean ERP Footer
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  margin: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: Colors.white12),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          color: Color(0xff4ADE80),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Expanded(
                                        child: Text(
                                          'نظام متصل ومحدث',
                                          style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
                                        ),
                                      ),
                                      const Text(
                                        'v18',
                                        style: TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // ── المحتوى الرئيسي ─────────────────────────
                          Expanded(
                            child: IndexedStack(
                              index: _index,
                              children: screens,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
