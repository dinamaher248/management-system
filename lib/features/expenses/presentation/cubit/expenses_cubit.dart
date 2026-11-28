import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repo/expenses_repository.dart';
import 'expenses_state.dart';
import '../../../dashboard/presentation/cubit/dashboard_cubit.dart'; // عدّلي المسار حسب مشروعك

class ExpensesCubit extends Cubit<ExpensesState> {
  final ExpensesRepository _repo;
  final DashboardCubit?
  _dashboardCubit; // اختياري عشان ما يكسرش الكود في أي مكان مش موجود فيه

  ExpensesCubit(this._repo, {DashboardCubit? dashboardCubit})
    : _dashboardCubit = dashboardCubit,
      super(ExpensesLoading());

  Future<void> load() async {
    emit(ExpensesLoading());
    try {
      final list = await _repo.getAllExpenses();
      final total = list.fold(0.0, (sum, e) => sum + e.amount);
      emit(ExpensesLoaded(list, total));
    } catch (e) {
      emit(ExpensesError(e.toString()));
    }
  }

  Future<void> add(Map<String, Object?> values) async {
    try {
      await _repo.addExpense(values);
      await load();
      await _refreshDashboard();
    } catch (e) {
      emit(ExpensesError(e.toString()));
    }
  }

  Future<void> update(int id, Map<String, Object?> values) async {
    try {
      await _repo.updateExpense(id, values);
      await load();
      await _refreshDashboard();
    } catch (e) {
      emit(ExpensesError(e.toString()));
    }
  }

  Future<void> delete(int id) async {
    try {
      await _repo.deleteExpense(id);
      await load();
      await _refreshDashboard();
    } catch (e) {
      emit(ExpensesError(e.toString()));
    }
  }

  Future<void> _refreshDashboard() async {
    // لو DashboardCubit متسجل كـ singleton عند الـ DI، هيتحدث فورًا
    await _dashboardCubit?.load();
  }
}
