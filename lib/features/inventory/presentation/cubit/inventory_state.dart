import 'package:equatable/equatable.dart';

import '../../domain/entities/inventory.dart';

abstract class InventoryState extends Equatable {
  @override
  List<Object?> get props => [];
}

class InventoryLoading extends InventoryState {}

class InventoryLoaded extends InventoryState {
  final Inventory inventory;
  InventoryLoaded(this.inventory);
  @override
  List<Object?> get props => [inventory];
}

class InventoryError extends InventoryState {
  final String message;
  InventoryError(this.message);
  @override
  List<Object?> get props => [message];
}
