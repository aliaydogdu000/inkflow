import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/inventory_model.dart';

class InventoryRepository {
  final SupabaseClient _client;

  InventoryRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  Future<List<InventoryModel>> fetchInventory({bool onlyActive = true}) async {
    var query = _client.from('inventory').select('*');
    
    if (onlyActive) {
      query = query.eq('is_active', true);
    }
    
    final response = await query.order('created_at', ascending: false);

    return (response as List<dynamic>)
        .map((json) => InventoryModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<InventoryModel> addInventoryItem(InventoryModel item) async {
    final response = await _client
        .from('inventory')
        .insert(item.toJson())
        .select('*')
        .single();

    return InventoryModel.fromJson(response);
  }

  Future<InventoryModel> updateInventoryItem(InventoryModel item) async {
    final response = await _client
        .from('inventory')
        .update(item.toJson())
        .eq('id', item.id!)
        .select('*')
        .single();

    return InventoryModel.fromJson(response);
  }

  Future<void> deleteInventoryItem(String id) async {
    // Soft delete
    await _client.from('inventory').update({'is_active': false}).eq('id', id);
  }
}
