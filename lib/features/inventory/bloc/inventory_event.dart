part of 'inventory_bloc.dart';

abstract class InventoryEvent extends Equatable {
  const InventoryEvent();

  @override
  List<Object?> get props => [];
}

class LoadInventory extends InventoryEvent {
  final String query;

  const LoadInventory({this.query = ''});

  @override
  List<Object?> get props => [query];
}

class AddInventoryItem extends InventoryEvent {
  final InventoryModel item;

  const AddInventoryItem(this.item);

  @override
  List<Object?> get props => [item];
}

class UpdateInventoryItem extends InventoryEvent {
  final InventoryModel item;

  const UpdateInventoryItem(this.item);

  @override
  List<Object?> get props => [item];
}

/// The card's -/+ buttons: changes the count by [delta], never below zero.
class AdjustInventoryQuantity extends InventoryEvent {
  final InventoryModel item;
  final int delta;

  const AdjustInventoryQuantity(this.item, this.delta);

  @override
  List<Object?> get props => [item, delta];
}

class DeleteInventoryItem extends InventoryEvent {
  final String id;

  const DeleteInventoryItem(this.id);

  @override
  List<Object?> get props => [id];
}
