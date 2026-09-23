part of 'expense_bloc.dart';

abstract class ExpenseEvent extends Equatable {
  const ExpenseEvent();

  @override
  List<Object?> get props => [];
}

class LoadExpenses extends ExpenseEvent {
  final DateTime start;
  final DateTime end;

  const LoadExpenses(this.start, this.end);

  @override
  List<Object?> get props => [start, end];
}

class AddExpense extends ExpenseEvent {
  final ExpenseModel expense;
  final DateTime currentStart;
  final DateTime currentEnd;

  const AddExpense({
    required this.expense,
    required this.currentStart,
    required this.currentEnd,
  });

  @override
  List<Object?> get props => [expense, currentStart, currentEnd];
}

class DeleteExpense extends ExpenseEvent {
  final String id;
  final DateTime currentStart;
  final DateTime currentEnd;

  const DeleteExpense({
    required this.id,
    required this.currentStart,
    required this.currentEnd,
  });

  @override
  List<Object?> get props => [id, currentStart, currentEnd];
}
