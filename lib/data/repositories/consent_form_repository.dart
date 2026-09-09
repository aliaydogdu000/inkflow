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

  /// Short-lived signed URL for displaying a stored signature.
  ///
  /// Signatures are personal data — a customer's actual handwriting — so the
  /// bucket is private and no public URL is ever generated, the same rule the
  /// tattoo-photos bucket already follows.
  Future<String> getSignatureUrl(String path) {
    return _client.storage.from('signatures').createSignedUrl(path, 300);
  }

  /// Inserts the form into the database. A unique index on
  /// (appointment_id, form_type) rejects a second form of the same template
  /// on one appointment — the UI's view-mode normally prevents this, the
  /// index is the backstop.
  Future<ConsentFormModel> submitConsentForm(ConsentFormModel form) async {
    final response = await _client
        .from('consent_forms')
        .insert(form.toJson())
        .select()
        .single();
    return ConsentFormModel.fromJson(response);
  }
}
