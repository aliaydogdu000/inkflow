part of 'inventory_bloc.dart';

abstract class InventoryEvent extends Equatable {
  const InventoryEvent();

  @override
  List<Object?> get props => [];
}

class LoadInventory extends InventoryEvent {
  const LoadInventory();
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

class DeleteInventoryItem extends InventoryEvent {
  final String id;

  const DeleteInventoryItem(this.id);

  @override
  List<Object?> get props => [id];
}
