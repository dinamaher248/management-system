import '../../domain/entities/bill_invoice.dart';

abstract class BillInvoicesState {}

class BillInvoicesInitial extends BillInvoicesState {}

class BillInvoicesLoading extends BillInvoicesState {}

class BillInvoicesLoaded extends BillInvoicesState {
  final List<BillInvoice> all;
  final List<BillInvoice> filtered;
  final String typeFilter; // 'all' | 'incoming' | 'outgoing'
  final double totalIncoming;
  final double totalOutgoing;
  final int todayCount;

  BillInvoicesLoaded({
    required this.all,
    required this.filtered,
    required this.typeFilter,
    required this.totalIncoming,
    required this.totalOutgoing,
    required this.todayCount,
  });
}

class BillInvoicesError extends BillInvoicesState {
  final String message;
  BillInvoicesError(this.message);
}
