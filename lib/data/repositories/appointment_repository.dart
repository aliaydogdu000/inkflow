import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/appointment_model.dart';

class AppointmentRepository {
  final SupabaseClient _client;

  AppointmentRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  /// Fetch appointments between start and end dates (inclusive).
  /// Performs a join with customers to load customer names.
  Future<List<AppointmentModel>> fetchAppointments(
    DateTime start,
    DateTime end,
  ) async {
    final response = await _client
        .from('appointments')
        .select('*, customers(*), consent_forms(*)')
        .gte('appointment_date', start.toUtc().toIso8601String())
        .lte('appointment_date', end.toUtc().toIso8601String())
        .order('appointment_date', ascending: true);

    return (response as List<dynamic>)
        .map((json) => AppointmentModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Insert a new appointment.
  /// Returns the added appointment. Note that we might want to query back
  /// with customers if we need it immediately.
  Future<AppointmentModel> addAppointment(AppointmentModel appointment) async {
    final response = await _client
        .from('appointments')
        .insert(appointment.toJson())
        .select('*, customers(*), consent_forms(*)')
        .single();

    return AppointmentModel.fromJson(response);
  }

  /// Update the status of an appointment (confirmed, cancelled, pending).
  Future<AppointmentModel> updateAppointmentStatus(
    String id,
    String status,
  ) async {
    final response = await _client
        .from('appointments')
        .update({'status': status})
        .eq('id', id)
        .select('*, customers(*), consent_forms(*)')
        .single();

    return AppointmentModel.fromJson(response);
  }

  /// Delete/cancel an appointment.
  Future<void> deleteAppointment(String id) async {
    await _client.from('appointments').delete().eq('id', id);
  }
}
