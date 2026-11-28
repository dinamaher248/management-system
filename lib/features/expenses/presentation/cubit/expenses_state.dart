import '../../data/entity/expense.dart';

abstract class ExpensesState {}

class ExpensesLoading extends ExpensesState {}

class ExpensesLoaded extends ExpensesState {
  final List<Expense> expenses;
  final double totalAmount; // إجمالي المصاريف

  ExpensesLoaded(this.expenses, this.totalAmount);
}

class ExpensesError extends ExpensesState {
  final String message;
  ExpensesError(this.message);
}
