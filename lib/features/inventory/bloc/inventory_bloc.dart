import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../data/models/inventory_model.dart';
import '../../../core/utils/turkish_case.dart';
import '../../../data/repositories/inventory_repository.dart';

part 'inventory_event.dart';
part 'inventory_state.dart';

class InventoryBloc extends Bloc<InventoryEvent, InventoryState> {
  final InventoryRepository _inventoryRepository;
  List<InventoryModel> _allInventory = [];

  InventoryBloc({required InventoryRepository inventoryRepository})
      : _inventoryRepository = inventoryRepository,
        super(InventoryInitial()) {
    on<LoadInventory>(_onLoadInventory);
    on<AddInventoryItem>(_onAddInventoryItem);
    on<UpdateInventoryItem>(_onUpdateInventoryItem);
    on<DeleteInventoryItem>(_onDeleteInventoryItem);
  }

  Future<void> _onLoadInventory(LoadInventory event, Emitter<InventoryState> emit) async {
    emit(InventoryLoading());
    try {
      _allInventory = await _inventoryRepository.fetchInventory();
      emit(InventoryLoaded(_filtered(event.query)));
    } catch (e) {
      emit(InventoryError(e.toString()));
    }
  }

  List<InventoryModel> _filtered(String query) {
    if (query.isEmpty) return _allInventory;
    final lower = foldForSearch(query);
    return _allInventory
        .where((i) =>
            foldForSearch(i.itemName).contains(lower) ||
            (i.brand != null && foldForSearch(i.brand!).contains(lower)))
        .toList();
  }

  Future<void> _onAddInventoryItem(AddInventoryItem event, Emitter<InventoryState> emit) async {
    try {
      await _inventoryRepository.addInventoryItem(event.item);
      add(const LoadInventory());
    } catch (e) {
      emit(InventoryError(e.toString()));
    }
  }

  Future<void> _onUpdateInventoryItem(UpdateInventoryItem event, Emitter<InventoryState> emit) async {
    try {
      await _inventoryRepository.updateInventoryItem(event.item);
      add(const LoadInventory());
    } catch (e) {
      emit(InventoryError(e.toString()));
    }
  }

  Future<void> _onDeleteInventoryItem(DeleteInventoryItem event, Emitter<InventoryState> emit) async {
    try {
      await _inventoryRepository.deleteInventoryItem(event.id);
      add(const LoadInventory());
    } catch (e) {
      emit(InventoryError(e.toString()));
    }
  }
}
