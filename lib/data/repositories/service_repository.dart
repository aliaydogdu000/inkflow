import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/service_model.dart';

class ServiceRepository {
  final SupabaseClient _client;

  ServiceRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  Future<List<ServiceModel>> fetchServices({bool activeOnly = false}) async {
    var query =
        _client.from('services').select('*, service_supplies(inventory_id, quantity)');
    if (activeOnly) query = query.eq('is_active', true);

    final response = await query.order('name');
    return (response as List<dynamic>)
        .map((json) => ServiceModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<ServiceModel> addService(ServiceModel service) async {
    final response = await _client
        .from('services')
        .insert(service.toJson())
        .select('*')
        .single();
    final added = ServiceModel.fromJson(response);
    if (service.supplies.isNotEmpty) {
      await _setSupplies(added.id!, service.supplies);
    }
    return added.copyWith(supplies: service.supplies);
  }

  /// Writes the recipe too, replacing it whole.
  Future<ServiceModel> updateService(ServiceModel service) async {
    final response = await _client
        .from('services')
        .update(service.toJson())
        .eq('id', service.id!)
        .select('*')
        .single();
    await _setSupplies(service.id!, service.supplies);
    return ServiceModel.fromJson(response).copyWith(supplies: service.supplies);
  }

  Future<void> _setSupplies(String serviceId, List<ServiceSupply> supplies) async {
    await _client.rpc('set_service_supplies', params: {
      'target_service_id': serviceId,
      'items': [for (final s in supplies) s.toJson()],
    });
  }

  /// Sert silme. Geçmiş randevular `on delete set null` sayesinde kalır ve
  /// tutarları `appointments.price`'ta kopyalanmış olduğu için bozulmaz.
  /// Hizmeti yalnızca seçiciden kaldırmak için `is_active` kullanılmalı.
  Future<void> deleteService(String id) async {
    await _client.from('services').delete().eq('id', id);
  }
}
