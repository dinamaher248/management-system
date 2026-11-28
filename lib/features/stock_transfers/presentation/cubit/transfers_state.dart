import 'package:equatable/equatable.dart';
import '../../domain/entities/stock_transfer.dart';

abstract class TransfersState extends Equatable {
  const TransfersState();
  @override
  List<Object?> get props => [];
}

class TransfersLoading extends TransfersState {
  const TransfersLoading();
}

class TransfersLoaded extends TransfersState {
  final List<StockTransfer> transfers;
  final double? availableStock;
  const TransfersLoaded({required this.transfers, this.availableStock});
  @override
  List<Object?> get props => [transfers, availableStock];
  TransfersLoaded copyWith({List<StockTransfer>? transfers, double? availableStock}) =>
      TransfersLoaded(
        transfers: transfers ?? this.transfers,
        availableStock: availableStock ?? this.availableStock,
      );
}

class TransfersError extends TransfersState {
  final String message;
  const TransfersError(this.message);
  @override
  List<Object?> get props => [message];
}

class TransferSuccess extends TransfersState {
  final String transferRef;
  final List<StockTransfer> transfers;
  const TransferSuccess({required this.transferRef, required this.transfers});
  @override
  List<Object?> get props => [transferRef, transfers];
}

