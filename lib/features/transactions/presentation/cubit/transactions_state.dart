// import 'package:equatable/equatable.dart';

// import '../../domain/entities/transaction_model.dart';
// import '../../../customers/domain/entities/customer.dart';

// abstract class TransactionsState extends Equatable {
//   @override
//   List<Object?> get props => [];
// }

// class TransactionsLoading extends TransactionsState {}

// class TransactionsLoaded extends TransactionsState {
//   final List<TransactionModel> transactions;
//   final List<Customer> customers;
//   TransactionsLoaded(this.transactions, {this.customers = const []});
//   @override
//   List<Object?> get props => [transactions, customers];
// }

// class TransactionsError extends TransactionsState {
//   final String message;
//   TransactionsError(this.message);
//   @override
//   List<Object?> get props => [message];
// }
