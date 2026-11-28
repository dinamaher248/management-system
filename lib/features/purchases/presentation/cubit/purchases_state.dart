import 'package:equatable/equatable.dart';
import '../../domain/entities/purchase_document.dart';
import '../../domain/entities/purchase_line.dart';

abstract class PurchasesState extends Equatable {
  const PurchasesState();
  @override
  List<Object?> get props => [];
}

class PurchasesLoading extends PurchasesState {
  const PurchasesLoading();
}

class PurchasesLoaded extends PurchasesState {
  final List<PurchaseDocument> purchases;
  final List<PurchaseLine> selectedLines;
  final int? selectedPurchaseId;

  const PurchasesLoaded({
    required this.purchases,
    this.selectedLines = const [],
    this.selectedPurchaseId,
  });

  @override
  List<Object?> get props => [purchases, selectedLines, selectedPurchaseId];

  PurchasesLoaded copyWith({
    List<PurchaseDocument>? purchases,
    List<PurchaseLine>? selectedLines,
    int? selectedPurchaseId,
  }) =>
      PurchasesLoaded(
        purchases: purchases ?? this.purchases,
        selectedLines: selectedLines ?? this.selectedLines,
        selectedPurchaseId: selectedPurchaseId ?? this.selectedPurchaseId,
      );
}

class PurchasesError extends PurchasesState {
  final String message;
  const PurchasesError(this.message);
  @override
  List<Object?> get props => [message];
}

