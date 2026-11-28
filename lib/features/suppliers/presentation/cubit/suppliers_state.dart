import 'package:equatable/equatable.dart';
import '../../domain/entities/supplier.dart';

abstract class SuppliersState extends Equatable {
  const SuppliersState();
  @override
  List<Object?> get props => [];
}

class SuppliersLoading extends SuppliersState {
  const SuppliersLoading();
}

class SuppliersLoaded extends SuppliersState {
  final List<Supplier> suppliers;
  const SuppliersLoaded(this.suppliers);
  @override
  List<Object?> get props => [suppliers];
}

class SuppliersError extends SuppliersState {
  final String message;
  const SuppliersError(this.message);
  @override
  List<Object?> get props => [message];
}

