import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/consent_form_model.dart';

class ConsentFormRepository {
  final SupabaseClient _client;

  ConsentFormRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  /// Uploads signature image to 'signatures' bucket and returns the file path
  Future<String> uploadSignatureImage(String fileName, Uint8List imageBytes) async {
    final path = 'appointments/$fileName.png';
    await _client.storage.from('signatures').uploadBinary(
          path,
          imageBytes,
          fileOptions: const FileOptions(contentType: 'image/png'),
        );
    return path;
  }

  /// Inserts the form into the database
  Future<ConsentFormModel> submitConsentForm(ConsentFormModel form) async {
    final response = await _client
        .from('consent_forms')
        .insert(form.toJson())
        .select()
        .single();
    return ConsentFormModel.fromJson(response);
  }

  /// Fetch a filled form by appointment ID
  Future<ConsentFormModel?> fetchConsentFormByAppointment(String appointmentId) async {
    final response = await _client
        .from('consent_forms')
        .select()
        .eq('appointment_id', appointmentId)
        .maybeSingle();
        
    if (response == null) return null;
    return ConsentFormModel.fromJson(response);
  }
}
