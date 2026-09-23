import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/expense_model.dart';

class ExpenseRepository {
  final SupabaseClient _client;

  ExpenseRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  Future<List<ExpenseModel>> fetchExpenses(DateTime start, DateTime end) async {
    final response = await _client
        .from('expenses')
        .select('*')
        .gte('expense_date', start.toUtc().toIso8601String())
        .lte('expense_date', end.toUtc().toIso8601String())
        .order('expense_date', ascending: false);

    return (response as List<dynamic>)
        .map((json) => ExpenseModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<ExpenseModel> addExpense(ExpenseModel expense) async {
    final response = await _client
        .from('expenses')
        .insert(expense.toJson())
        .select('*')
        .single();

    return ExpenseModel.fromJson(response);
  }

  Future<void> deleteExpense(String id) async {
    await _client.from('expenses').delete().eq('id', id);
  }
}
