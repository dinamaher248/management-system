import '../../domain/entities/invoice.dart';

abstract class InvoicesState {}

class InvoicesInitial extends InvoicesState {}

class InvoicesLoading extends InvoicesState {}

class InvoicesLoaded extends InvoicesState {
  final List<Invoice> invoices;
  final List<Invoice>? filteredInvoices;
  final String? searchQuery;
  final int? customerId;
  final DateTime? fromDate;
  final DateTime? toDate;
  final String? statusFilter;

  InvoicesLoaded(
    this.invoices, {
    this.filteredInvoices,
    this.searchQuery,
    this.customerId,
    this.fromDate,
    this.toDate,
    this.statusFilter,
  });

  List<Invoice> get currentInvoices => filteredInvoices ?? invoices;
}

class InvoicesError extends InvoicesState {
  final String message;
  InvoicesError(this.message);
}
