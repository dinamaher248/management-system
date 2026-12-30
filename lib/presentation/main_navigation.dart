import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/design/design.dart';
import '../core/di/injection.dart' as di;
import '../core/routing/app_route.dart';
import '../core/services/operations_service.dart';
import '../core/services/session_service.dart';
import '../core/utils/widgets/header_widget.dart';
import '../features/accounts/presentation/screens/accounts_page.dart';
import '../features/customers/presentation/cubit/customers_cubit.dart';
import '../features/customers/presentation/screens/customers_page.dart';
import '../features/dashboard/presentation/cubit/dashboard_cubit.dart';
import '../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../features/expenses/presentation/screens/expenses_page.dart';
import '../features/inventory/presentation/screens/stock_page.dart';
import '../features/invoices/presentation/screens/sales_page.dart';
import '../features/purchases/presentation/screens/purchases_page.dart';
import '../features/settings/presentation/screens/settings_screen.dart';

/// App shell: the dashboard is the home screen; the sidebar holds the five
/// pages plus invoices & accounts, with settings as a small gear under them.
/// Every add / card / settings opens as a window over the current page.
class NavigationShell extends StatefulWidget {
  const NavigationShell({super.key});

  @override
  State<NavigationShell> createState() => _NavigationShellState();
}

class _NavigationShellState extends State<NavigationShell> {
  /// null = dashboard (home).
  AppPage? _page;

  late final DashboardCubit _dashboardCubit;
  late final CustomersCubit _customersCubit;
  late final OperationsService _ops;
  late final SessionService _session;

  @override
  void initState() {
    super.initState();
    _ops = di.sl<OperationsService>();
    _session = di.sl<SessionService>();
    _dashboardCubit = di.sl<DashboardCubit>()..load();
    _customersCubit = di.sl<CustomersCubit>()..load();
    _ops.changes.addListener(_refreshHome);
  }

  void _refreshHome() {
    _dashboardCubit.load();
    _customersCubit.load();
  }

  @override
  void dispose() {
    _ops.changes.removeListener(_refreshHome);
    _customersCubit.close();
    super.dispose();
  }

  void _logout() {
    _session.signOut();
    Navigator.of(context).pushReplacementNamed(AppRouter.login);
  }

  void _openSettings() {
    showAppPanel(
      context,
      const OverlayPanel(title: 'الإعدادات', child: SettingsScreen()),
    );
  }

  int get _stackIndex => _page == null ? 0 : _page!.index + 1;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<DashboardCubit>.value(value: _dashboardCubit),
        BlocProvider<CustomersCubit>.value(value: _customersCubit),
      ],
      child: Scaffold(
        backgroundColor: AppTokens.background,
        body: Column(
          children: [
            const HeaderWidget(),
            Expanded(
              child: Row(
                children: [
                  // First child of an RTL Row sits on the right.
                  ListenableBuilder(
                    listenable: _session,
                    builder: (context, _) => AppSidebar(
                      selected: _page,
                      onSelect: (p) => setState(() => _page = p),
                      onHome: () => setState(() => _page = null),
                      onOpenSettings: _openSettings,
                      userName: _session.userName,
                      roleLabel: _session.roleLabel,
                      onLogout: _logout,
                    ),
                  ),
                  Expanded(
                    child: IndexedStack(
                      index: _stackIndex,
                      children: const [
                        DashboardScreen(),
                        PurchasesPage(),
                        SalesPage(),
                        CustomersPage(),
                        StockPage(),
                        ExpensesPage(),
                        AccountsPage(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
