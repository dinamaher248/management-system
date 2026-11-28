import 'package:equatable/equatable.dart';
import '../../domain/entities/supplier_payment.dart';

abstract class SupplierPaymentsState extends Equatable {
  const SupplierPaymentsState();
  @override
  List<Object?> get props => [];
}

class SupplierPaymentsLoading extends SupplierPaymentsState {
  const SupplierPaymentsLoading();
}

class SupplierPaymentsLoaded extends SupplierPaymentsState {
  final List<SupplierPayment> payments;
  const SupplierPaymentsLoaded(this.payments);
  @override
  List<Object?> get props => [payments];
}

class SupplierPaymentsError extends SupplierPaymentsState {
  final String message;
  const SupplierPaymentsError(this.message);
  @override
  List<Object?> get props => [message];
}

