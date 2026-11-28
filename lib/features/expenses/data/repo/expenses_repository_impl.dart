import '../../domain/datasource/expenses_local_datasource.dart';
import '../../domain/repo/expenses_repository.dart';
import '../entity/expense.dart';

class ExpensesRepositoryImpl implements ExpensesRepository {
  final ExpensesLocalDataSource datasource;
  ExpensesRepositoryImpl(this.datasource);

  @override
  Future<List<Expense>> getAllExpenses() => datasource.fetchAll();

  @override
  Future<int> addExpense(Map<String, Object?> values) =>
      datasource.insert(values);

  @override
  Future<int> updateExpense(int id, Map<String, Object?> values) =>
      datasource.update(id, values);

  @override
  Future<int> deleteExpense(int id) => datasource.delete(id);

  @override
  Future<double> getTotalExpenses() => datasource.sumExpenses();
}
