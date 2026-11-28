// import 'package:flutter_bloc/flutter_bloc.dart';

// import '../../../customers/domain/repositories/customers_repository.dart';
// import '../../domain/repositories/transactions_repository.dart';
// import 'transactions_state.dart';

// class TransactionsCubit extends Cubit<TransactionsState> {
//   final TransactionsRepository _repo;
//   final CustomersRepository _customersRepo;

//   TransactionsCubit(this._repo, this._customersRepo) : super(TransactionsLoading());

//   Future<void> loadRecent({int limit = 20}) async {
//     emit(TransactionsLoading());
//     try {
//       final txs = await _repo.getTransactions(limit: limit);
//       final customers = await _customersRepo.getAllCustomers();
//       emit(TransactionsLoaded(txs, customers: customers));
//     } catch (e) {
//       emit(TransactionsError(e.toString()));
//     }
//   }

//   Future<void> create(Map<String, Object?> values) async {
//     emit(TransactionsLoading());
//     try {
//       await _repo.createTransaction(values);
//       await loadRecent();
//     } catch (e) {
//       emit(TransactionsError(e.toString()));
//     }
//   }
// }
