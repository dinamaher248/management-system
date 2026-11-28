import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/hubs_repository.dart';
import 'hubs_state.dart';

class HubsCubit extends Cubit<HubsState> {
  final HubsRepository _repo;
  HubsCubit(this._repo) : super(const HubsLoading());

  Future<void> load() async {
    emit(const HubsLoading());
    try {
      final hubs = await _repo.getAllHubs();
      final stock = await _repo.getAllHubStock();
      emit(HubsLoaded(hubs: hubs, allStock: stock));
    } catch (e) {
      emit(HubsError(e.toString()));
    }
  }

  Future<void> addHub(Map<String, Object?> values) async {
    emit(const HubsLoading());
    try {
      await _repo.addHub({
        ...values,
        'is_active': 1,
        'created_at': DateTime.now().toIso8601String(),
      });
      await load();
    } catch (e) {
      emit(HubsError(e.toString()));
    }
  }

  Future<void> updateHub(int id, Map<String, Object?> values) async {
    emit(const HubsLoading());
    try {
      await _repo.updateHub(id, values);
      await load();
    } catch (e) {
      emit(HubsError(e.toString()));
    }
  }

  Future<void> deactivateHub(int id) async {
    emit(const HubsLoading());
    try {
      await _repo.deactivateHub(id);
      await load();
    } catch (e) {
      emit(HubsError(e.toString()));
    }
  }
}

