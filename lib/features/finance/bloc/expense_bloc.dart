import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../data/models/expense_model.dart';
import '../../../data/repositories/expense_repository.dart';

part 'expense_event.dart';
part 'expense_state.dart';

class ExpenseBloc extends Bloc<ExpenseEvent, ExpenseState> {
  final ExpenseRepository _expenseRepository;

  ExpenseBloc({required ExpenseRepository expenseRepository})
      : _expenseRepository = expenseRepository,
        super(ExpenseInitial()) {
    on<LoadExpenses>(_onLoadExpenses);
    on<AddExpense>(_onAddExpense);
    on<DeleteExpense>(_onDeleteExpense);
  }

  Future<void> _onLoadExpenses(
      LoadExpenses event, Emitter<ExpenseState> emit) async {
    emit(ExpenseLoading());
    try {
      final expenses =
          await _expenseRepository.fetchExpenses(event.start, event.end);
      final double total = expenses.fold(0, (sum, item) => sum + item.amount);
      emit(ExpenseLoaded(expenses, total));
    } catch (e) {
      emit(ExpenseError(e.toString()));
    }
  }

  Future<void> _onAddExpense(
      AddExpense event, Emitter<ExpenseState> emit) async {
    try {
      await _expenseRepository.addExpense(event.expense);
      add(LoadExpenses(event.currentStart, event.currentEnd));
    } catch (e) {
      emit(ExpenseError(e.toString()));
    }
  }

  Future<void> _onDeleteExpense(
      DeleteExpense event, Emitter<ExpenseState> emit) async {
    try {
      await _expenseRepository.deleteExpense(event.id);
      add(LoadExpenses(event.currentStart, event.currentEnd));
    } catch (e) {
      emit(ExpenseError(e.toString()));
    }
  }
}
