import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/entities/customer.dart';
import '../../cubit/customers_cubit.dart';
import 'add_customer_dialog.dart';
import 'customer_actions_dialog.dart';
import 'customer_tile.dart';

class CustomersPanel extends StatelessWidget {
  final List<Customer> customers;
  final int allCount;
  final int? selectedCustomerId;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<int> onSelect;

  const CustomersPanel({
    super.key,
    required this.customers,
    required this.allCount,
    required this.selectedCustomerId,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────────
          Row(
            children: [
              const Icon(Icons.people_alt_rounded, color: Color(0xff1565C0)),
              const SizedBox(width: 8),
              Text(
                'العملاء ($allCount)',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: Color(0xff1565C0),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Search ────────────────────────────────────────────
          TextField(
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: 'بحث بالاسم أو الهاتف...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: const Color(0xffF8FAFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ── Add Button ────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (_) => BlocProvider.value(
                    value: context.read<CustomersCubit>(),
                    child: const AddCustomerDialog(isMeal: false),
                  ),
                );
              },
              icon: const Icon(Icons.person_add),
              label: const Text('إضافة عميل جديد'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff1565C0),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ── List ──────────────────────────────────────────────
          Expanded(
            child: customers.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.people_outline,
                          size: 64,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          searchQuery.isEmpty
                              ? 'لا يوجد عملاء'
                              : 'لا توجد نتائج',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    itemCount: customers.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final customer = customers[index];
                      final selected = customer.id == selectedCustomerId;

                      return CustomerTile(
                        customer: customer,
                        selected: selected,
                        onTap: () => onSelect(customer.id),
                        onEdit: () {
                          showDialog(
                            context: context,
                            builder: (_) => BlocProvider.value(
                              value: context.read<CustomersCubit>(),
                              child: AddCustomerDialog(
                                isMeal: false,
                                existing: {
                                  'id': customer.id,
                                  'name': customer.name,
                                  'phone': customer.phone,
                                  'address': customer.address,
                                  'notes': customer.notes,
                                  'opening_debt': customer.openingTomatoDebt,
                                  'opening_crates': customer.openingCrates,
                                  'opening_deposit_paid':
                                      customer.openingDepositPaid,
                                },
                              ),
                            ),
                          );
                        },
                        onDelete: () async {
                          final cubitRef = context.read<CustomersCubit>();
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (dialogContext) => BlocProvider.value(
                              value: cubitRef,
                              child: CustomerActionsDialog(
                                customer: customer,
                                parentContext: context,
                              ),
                            ),
                          );

                          if (confirm == true && context.mounted) {
                            await context.read<CustomersCubit>().deleteCustomer(
                              customer.id,
                            );
                          }
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
