import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../data/repositories/consent_form_repository.dart';
import 'consent_form_event.dart';
import 'consent_form_state.dart';

class ConsentFormBloc extends Bloc<ConsentFormEvent, ConsentFormState> {
  final ConsentFormRepository _repository;

  ConsentFormBloc({required ConsentFormRepository repository})
      : _repository = repository,
        super(ConsentFormInitial()) {
    on<SubmitFormRequested>(_onSubmitFormRequested);
  }

  Future<void> _onSubmitFormRequested(
      SubmitFormRequested event, Emitter<ConsentFormState> emit) async {
    emit(ConsentFormSignatureUploading());
    try {
      // Form type in the filename keeps Storage auditable per template; the
      // timestamp already guarantees uniqueness.
      final fileName =
          'signature_${event.appointmentId}_${event.form.formType}_${DateTime.now().millisecondsSinceEpoch}';
      final path = await _repository.uploadSignatureImage(fileName, event.signatureBytes);

      emit(ConsentFormLoading());
      final formToSubmit = event.form.copyWith(signaturePath: path);
      await _repository.submitConsentForm(formToSubmit);

      emit(ConsentFormSubmitted());
    } catch (e) {
      emit(ConsentFormError('Failed to submit form: ${e.toString()}'));
    }
  }
}
