import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/customer_model.dart';
import '../../../data/repositories/customer_repository.dart';
import '../../../core/utils/turkish_case.dart';
import 'customer_event.dart';
import 'customer_state.dart';

export 'customer_event.dart';
export 'customer_state.dart';

class CustomerBloc extends Bloc<CustomerEvent, CustomerState> {
  final CustomerRepository _repository;
  List<CustomerModel> _allCustomers = [];

  CustomerBloc({required CustomerRepository repository})
      : _repository = repository,
        super(const CustomerInitial()) {
    on<LoadCustomers>(_onLoadCustomers);
    on<AddCustomer>(_onAddCustomer);
    on<UpdateCustomer>(_onUpdateCustomer);
    on<MarkCustomerViewed>(_onMarkCustomerViewed);
    on<AnonymizeCustomer>(_onAnonymizeCustomer);
  }

  Future<void> _onMarkCustomerViewed(
    MarkCustomerViewed event,
    Emitter<CustomerState> emit,
  ) async {
    // No loading flash — this is a background stamp triggered by opening
    // the detail view; optimistic local update, fire-and-forget DB write.
    final index = _allCustomers.indexWhere((c) => c.id == event.id);
    if (index != -1 && _allCustomers[index].viewedAt == null) {
      _allCustomers[index] =
          _allCustomers[index].copyWith(viewedAt: DateTime.now());
      emit(CustomerLoaded(List.of(_allCustomers)));
      try {
        await _repository.markCustomerViewed(event.id);
      } catch (_) {
        // Badge will simply reappear on next fetch if the stamp failed.
      }
    }
  }

  Future<void> _onLoadCustomers(
    LoadCustomers event,
    Emitter<CustomerState> emit,
  ) async {
    emit(const CustomerLoading());
    try {
      _allCustomers = await _repository.fetchCustomers();
      
      // foldForSearch, not toLowerCase: typing "ışık" must find "Işık".
      final query = foldForSearch(event.query);
      if (query.isNotEmpty) {
        final filtered = _allCustomers
            .where((c) => foldForSearch(c.name).contains(query))
            .toList();
        emit(CustomerLoaded(filtered));
      } else {
        emit(CustomerLoaded(_allCustomers));
      }
    } catch (e) {
      emit(CustomerError(e.toString()));
    }
  }

  Future<void> _onAddCustomer(
    AddCustomer event,
    Emitter<CustomerState> emit,
  ) async {
    // Keep the current list state if possible
    final currentState = state;
    
    emit(const CustomerLoading());
    try {
      final newCustomer = await _repository.addCustomer(event.customer);
      _allCustomers.insert(0, newCustomer);
      
      // If we were showing a filtered list, we might want to clear the filter or re-apply it.
      // For simplicity, we just show all customers after adding.
      emit(CustomerLoaded(_allCustomers));
    } catch (e) {
      emit(CustomerError(e.toString()));
      if (currentState is CustomerLoaded) {
        emit(currentState);
      } else {
        emit(CustomerLoaded(_allCustomers));
      }
    }
  }

  Future<void> _onUpdateCustomer(
    UpdateCustomer event,
    Emitter<CustomerState> emit,
  ) async {
    final currentState = state;
    
    emit(const CustomerLoading());
    try {
      final updatedCustomer = await _repository.updateCustomer(event.customer);
      final index = _allCustomers.indexWhere((c) => c.id == updatedCustomer.id);
      if (index != -1) {
        _allCustomers[index] = updatedCustomer;
      }
      
      emit(CustomerLoaded(_allCustomers));
    } catch (e) {
      emit(CustomerError(e.toString()));
      if (currentState is CustomerLoaded) {
        emit(currentState);
      } else {
        emit(CustomerLoaded(_allCustomers));
      }
    }
  }

  Future<void> _onAnonymizeCustomer(
    AnonymizeCustomer event,
    Emitter<CustomerState> emit,
  ) async {
    final currentState = state;

    emit(const CustomerLoading());
    try {
      await _repository.anonymizeCustomer(event.id);
      _allCustomers.removeWhere((c) => c.id == event.id);
      
      emit(CustomerLoaded(_allCustomers));
    } catch (e) {
      emit(CustomerError(e.toString()));
      if (currentState is CustomerLoaded) {
        emit(currentState);
      } else {
        emit(CustomerLoaded(_allCustomers));
      }
    }
  }
}
