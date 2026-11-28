import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/inventory_repository.dart';
import 'inventory_state.dart';

class InventoryCubit extends Cubit<InventoryState> {
  final InventoryRepository _repo;
  InventoryCubit(this._repo) : super(InventoryLoading());

  Future<void> load() async {
    emit(InventoryLoading());
    try {
      await (_repo as dynamic).recalculateCustomerCrates();

      final inv = await _repo.getInventory();
      if (inv == null) throw Exception('لم يتم تهيئة المخزون');
      emit(InventoryLoaded(inv));
    } catch (e) {
      emit(InventoryError(e.toString()));
    }
  }

  Future<void> applyTransaction(String type, int quantity) async {
    try {
      await (_repo as dynamic).applyTransaction(type, quantity);
      await load();
    } catch (e) {
      emit(InventoryError(e.toString()));
    }
  }

  /// تعديل عدد الأقفاص التالفة والمفقودة يدوياً
  Future<void> updateLosses({required int damaged, required int lost}) async {
    try {
      final inv = await _repo.getInventory();
      if (inv == null) return;

      // إجمالي الأقفاص المتاحة = الكل - عند العملاء - تالف - مفقود
      final warehouseAfter =
          inv.totalCratesOwned - inv.customerCrates - damaged - lost;

      await _repo.updateInventory(
        {
          'damaged_crates': damaged,
          'lost_crates': lost,
          // إعادة حساب المخزن بعد تعديل الخسائر
          'warehouse_crates': warehouseAfter < 0 ? 0 : warehouseAfter,
          'updated_at': DateTime.now().toIso8601String(),
        },
        'id = ?',
        [inv.id],
      );
      await load();
    } catch (e) {
      emit(InventoryError(e.toString()));
    }
  }

  /// إعادة مزامنة المخزون مع بيانات العملاء
  Future<void> syncWithCustomers() async {
    try {
      await (_repo as dynamic).recalculateWarehouse();
      await load();
    } catch (e) {
      emit(InventoryError(e.toString()));
    }
  }
}
