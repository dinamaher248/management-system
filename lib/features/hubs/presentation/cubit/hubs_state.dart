import 'package:equatable/equatable.dart';
import '../../domain/entities/hub.dart';
import '../../domain/entities/hub_stock.dart';

abstract class HubsState extends Equatable {
  const HubsState();
  @override
  List<Object?> get props => [];
}

class HubsLoading extends HubsState {
  const HubsLoading();
}

class HubsLoaded extends HubsState {
  final List<Hub> hubs;
  final List<HubStock> allStock;
  const HubsLoaded({required this.hubs, this.allStock = const []});
  @override
  List<Object?> get props => [hubs, allStock];
}

class HubsError extends HubsState {
  final String message;
  const HubsError(this.message);
  @override
  List<Object?> get props => [message];
}

