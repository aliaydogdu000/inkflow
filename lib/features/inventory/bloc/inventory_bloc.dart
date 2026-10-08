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
  String _query = '';

  InventoryBloc({required InventoryRepository inventoryRepository})
      : _inventoryRepository = inventoryRepository,
        super(InventoryInitial()) {
    on<LoadInventory>(_onLoadInventory);
    on<AddInventoryItem>(_onAddInventoryItem);
    on<UpdateInventoryItem>(_onUpdateInventoryItem);
    on<DeleteInventoryItem>(_onDeleteInventoryItem);
    on<AdjustInventoryQuantity>(_onAdjustQuantity);
  }

  Future<void> _onLoadInventory(LoadInventory event, Emitter<InventoryState> emit) async {
    emit(InventoryLoading());
    _query = event.query;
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

  /// Updated in place without a loading state: tapping + five times while
  /// counting should not flash a spinner five times. Rolled back on error.
  Future<void> _onAdjustQuantity(
      AdjustInventoryQuantity event, Emitter<InventoryState> emit) async {
    final id = event.item.id;
    if (id == null) return;
    final current = _allInventory.firstWhere((i) => i.id == id,
        orElse: () => event.item);
    final next = ((current.quantity ?? 0) + event.delta).clamp(0, 1 << 30);
    if (next == current.quantity) return;

    final before = _allInventory;
    _allInventory = [
      for (final i in _allInventory) i.id == id ? i.copyWith(quantity: next) : i,
    ];
    emit(InventoryLoaded(_filtered(_query)));
    try {
      await _inventoryRepository.setQuantity(id, next);
    } catch (e) {
      _allInventory = before;
      emit(InventoryError(e.toString()));
      emit(InventoryLoaded(_filtered(_query)));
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
