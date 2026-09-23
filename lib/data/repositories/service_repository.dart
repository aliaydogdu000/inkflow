import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/service_model.dart';

class ServiceRepository {
  final SupabaseClient _client;

  ServiceRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  Future<List<ServiceModel>> fetchServices({bool activeOnly = false}) async {
    var query = _client.from('services').select('*');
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
    return ServiceModel.fromJson(response);
  }

  Future<ServiceModel> updateService(ServiceModel service) async {
    final response = await _client
        .from('services')
        .update(service.toJson())
        .eq('id', service.id!)
        .select('*')
        .single();
    return ServiceModel.fromJson(response);
  }

  /// Sert silme. Geçmiş randevular `on delete set null` sayesinde kalır ve
  /// tutarları `appointments.price`'ta kopyalanmış olduğu için bozulmaz.
  /// Hizmeti yalnızca seçiciden kaldırmak için `is_active` kullanılmalı.
  Future<void> deleteService(String id) async {
    await _client.from('services').delete().eq('id', id);
  }
}
