import '../../data/entity/expense.dart';

abstract class ExpensesRepository {
  Future<List<Expense>> getAllExpenses();
  Future<int> addExpense(Map<String, Object?> values);
  Future<int> updateExpense(int id, Map<String, Object?> values);
  Future<int> deleteExpense(int id);

  /// إجمالي المصاريف — يُستخدم في حساب الأرباح بالـ Dashboard
  Future<double> getTotalExpenses();
}
