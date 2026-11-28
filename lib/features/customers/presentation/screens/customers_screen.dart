import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/customers_cubit.dart';
import '../cubit/customers_state.dart';
import 'widgets/customer_details_panel.dart';
import 'widgets/customers_panel.dart';
import 'widgets/empty_customer_state.dart';

class CustomersListScreen extends StatefulWidget {
  const CustomersListScreen({super.key});

  @override
  State<CustomersListScreen> createState() => _CustomersListScreenState();
}

class _CustomersListScreenState extends State<CustomersListScreen> {
  int? selectedCustomerId;
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF8FAFC),
      body: BlocBuilder<CustomersCubit, CustomersState>(
        builder: (context, state) {
          if (state is CustomersLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is CustomersError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    state.message,
                    style: const TextStyle(color: Colors.red),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.read<CustomersCubit>().load(),
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            );
          }

          final customers = (state as CustomersLoaded).customers;

          // تصفية العملاء بالبحث
          final filtered = _searchQuery.isEmpty
              ? customers
              : customers
                    .where(
                      (c) =>
                          c.name.toLowerCase().contains(
                            _searchQuery.toLowerCase(),
                          ) ||
                          (c.phone ?? '').contains(_searchQuery),
                    )
                    .toList();

          final selectedCustomer = customers
              .where((c) => c.id == selectedCustomerId)
              .firstOrNull;

          return Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                // ── قائمة العملاء ────────────────────────────────────
                Expanded(
                  flex: 4,
                  child: CustomersPanel(
                    customers: filtered,
                    allCount: customers.length,
                    selectedCustomerId: selectedCustomerId,
                    searchQuery: _searchQuery,
                    onSearchChanged: (q) => setState(() => _searchQuery = q),
                    onSelect: (id) => setState(() => selectedCustomerId = id),
                  ),
                ),

                const SizedBox(width: 24),

                // ── تفاصيل العميل المختار ────────────────────────────
                Expanded(
                  flex: 6,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: selectedCustomer == null
                        ? const EmptyCustomerState()
                        : CustomerDetailsPanel(
                            key: ValueKey(selectedCustomer.id),
                            customer: selectedCustomer,
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
