import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../customers/domain/entities/customer.dart';
import '../../../../customers/presentation/cubit/customers_cubit.dart';
import '../../../../customers/presentation/cubit/customers_state.dart';

class CustomerSearchBar extends StatelessWidget {
  final Customer? selectedCustomer;
  final ValueChanged<Customer?> onSelected;

  const CustomerSearchBar({
    super.key,
    required this.selectedCustomer,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: BlocBuilder<CustomersCubit, CustomersState>(
        builder: (context, state) {
          if (state is CustomersLoading) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final customers = state is CustomersLoaded
              ? state.customers
              : <Customer>[];

          return Autocomplete<Customer>(
            displayStringForOption: (c) => c.name,
            optionsBuilder: (tv) {
              final q = tv.text.toLowerCase();
              if (q.isEmpty) return customers;
              return customers.where((c) => c.name.toLowerCase().contains(q));
            },
            onSelected: onSelected,
            fieldViewBuilder: (ctx, ctrl, focus, _) {
              if (selectedCustomer != null &&
                  ctrl.text != selectedCustomer!.name) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  ctrl.text = selectedCustomer!.name;
                });
              }
              return TextFormField(
                controller: ctrl,
                focusNode: focus,
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
                decoration: InputDecoration(
                  hintText: 'بحث باسم العميل...',
                  hintStyle: GoogleFonts.cairo(
                    color: const Color(0xFF6B7A8D),
                    fontSize: 13,
                  ),
                  prefixIcon: const Icon(
                    Icons.person_search_rounded,
                    color: Color(0xFF1565C0),
                  ),
                  suffixIcon: selectedCustomer != null
                      ? IconButton(
                          icon: const Icon(
                            Icons.cancel_rounded,
                            color: Color(0xFF6B7A8D),
                            size: 20,
                          ),
                          onPressed: () {
                            ctrl.clear();
                            onSelected(null);
                          },
                        )
                      : const Icon(
                          Icons.arrow_drop_down_rounded,
                          color: Color(0xFF6B7A8D),
                        ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              );
            },
            optionsViewBuilder: (ctx, onSel, opts) => Align(
              alignment: Alignment.topLeft,
              child: Material(
                elevation: 8,
                color: Colors.white,
                shadowColor: Colors.black.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 250),
                  child: ListView.separated(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: opts.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (ctx, i) {
                      final c = opts.elementAt(i);
                      return ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          backgroundColor: const Color(
                            0xFF1565C0,
                          ).withValues(alpha: 0.1),
                          radius: 16,
                          child: const Icon(
                            Icons.person,
                            size: 16,
                            color: Color(0xFF1565C0),
                          ),
                        ),
                        title: Text(
                          c.name,
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        subtitle: Text(
                          'متبقي: ${c.customerDebt.toStringAsFixed(0)} ج',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: c.customerDebt > 0
                                ? Colors.red
                                : Colors.green,
                          ),
                        ),
                        onTap: () => onSel(c),
                      );
                    },
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
