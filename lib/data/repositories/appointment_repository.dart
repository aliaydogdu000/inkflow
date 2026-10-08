import 'dart:typed_data';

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
        .select('*, customers(*), consent_forms(*), appointment_inks(inventory(*)), payments(*)')
        .gte('appointment_date', start.toUtc().toIso8601String())
        .lte('appointment_date', end.toUtc().toIso8601String())
        .order('appointment_date', ascending: true);

    return (response as List<dynamic>)
        .map((json) => AppointmentModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Lean date-range fetch for reporting: skips the customers/consent_forms
  /// joins (dead weight for aggregates) but keeps the inks join for the
  /// most-used-inks metric. AppointmentModel tolerates the missing joins.
  Future<List<AppointmentModel>> fetchAppointmentsLean(
    DateTime start,
    DateTime end,
  ) async {
    final response = await _client
        .from('appointments')
        .select('*, appointment_inks(inventory(*))')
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
        .select('*, customers(*), consent_forms(*), appointment_inks(inventory(*)), payments(*)')
        .single();

    return AppointmentModel.fromJson(response);
  }

  /// Update the status of an appointment
  /// (pending, confirmed, cancelled, completed, no_show).
  Future<AppointmentModel> updateAppointmentStatus(
    String id,
    String status,
  ) async {
    final response = await _client
        .from('appointments')
        .update({'status': status})
        .eq('id', id)
        .select('*, customers(*), consent_forms(*), appointment_inks(inventory(*)), payments(*)')
        .single();

    return AppointmentModel.fromJson(response);
  }

  /// Saves the editable fields of an existing appointment. Unlike toJson,
  /// nulls are sent: clearing the artist, service, price or duration in the
  /// edit form has to clear it in the database too.
  Future<AppointmentModel> updateAppointment(AppointmentModel appointment) async {
    final response = await _client
        .from('appointments')
        .update({
          'customer_id': appointment.customerId,
          'artist_id': appointment.artistId,
          'appointment_date': appointment.appointmentDate.toUtc().toIso8601String(),
          'duration_minutes': appointment.durationMinutes,
          'service_id': appointment.serviceId,
          'price': appointment.price,
          'notes': appointment.notes,
          'procedure': appointment.procedure.dbValue,
          'procedure_details': appointment.procedureDetails,
          'location_id': appointment.locationId,
        })
        .eq('id', appointment.id!)
        .select('*, customers(*), consent_forms(*), appointment_inks(inventory(*)), payments(*)')
        .single();

    return AppointmentModel.fromJson(response);
  }

  /// Sets or clears the planned duration. Null means "not set".
  Future<AppointmentModel> updateAppointmentDuration(
    String id,
    int? minutes,
  ) async {
    final response = await _client
        .from('appointments')
        .update({'duration_minutes': minutes})
        .eq('id', id)
        .select('*, customers(*), consent_forms(*), appointment_inks(inventory(*)), payments(*)')
        .single();

    return AppointmentModel.fromJson(response);
  }

  /// Delete/cancel an appointment.
  Future<void> deleteAppointment(String id) async {
    await _client.from('appointments').delete().eq('id', id);
  }

  /// Uploads a tattoo reference photo to the private tattoo-photos bucket
  /// and returns its storage path. Caller is responsible for attaching the
  /// path to an appointment (at insert, or via updateAppointmentPhoto).
  Future<String> uploadTattooPhoto(Uint8List bytes) async {
    final path =
        'appointments/${DateTime.now().millisecondsSinceEpoch}_${bytes.length}.jpg';
    await _client.storage.from('tattoo-photos').uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    return path;
  }

  /// Attach/replace the photo of an existing appointment.
  Future<AppointmentModel> updateAppointmentPhoto(String id, String path) async {
    final response = await _client
        .from('appointments')
        .update({'photo_path': path})
        .eq('id', id)
        .select('*, customers(*), consent_forms(*), appointment_inks(inventory(*)), payments(*)')
        .single();

    return AppointmentModel.fromJson(response);
  }

  /// Short-lived signed URL for displaying a tattoo photo. The bucket is
  /// private by design (guideline §3.2 — tattoo photos are personal data),
  /// so plain public URLs are never generated.
  Future<String> getTattooPhotoUrl(String path) {
    return _client.storage.from('tattoo-photos').createSignedUrl(path, 300);
  }

  /// Link multiple inventory items (inks) to an appointment.
  Future<void> linkInksToAppointment(String appointmentId, List<String> inventoryIds) async {
    // First, clear existing inks for this appointment to handle updates easily
    await _client.from('appointment_inks').delete().eq('appointment_id', appointmentId);
    
    if (inventoryIds.isEmpty) return;

    final insertData = inventoryIds.map((inventoryId) => {
      'appointment_id': appointmentId,
      'inventory_id': inventoryId,
    }).toList();

    await _client.from('appointment_inks').insert(insertData);
  }
}
