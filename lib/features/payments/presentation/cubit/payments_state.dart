import 'package:equatable/equatable.dart';

abstract class PaymentsState extends Equatable {
  @override
  List<Object?> get props => [];
}

class PaymentsLoading extends PaymentsState {}

class PaymentsLoaded extends PaymentsState {
  final List<Map<String, Object?>> payments;
  final double total;
  PaymentsLoaded(this.payments, this.total);
  @override
  List<Object?> get props => [payments, total];
}

class PaymentsError extends PaymentsState {
  final String message;
  PaymentsError(this.message);
  @override
  List<Object?> get props => [message];
}
