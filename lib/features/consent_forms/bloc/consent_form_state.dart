import 'package:equatable/equatable.dart';
import '../../../data/models/consent_form_model.dart';

abstract class ConsentFormState extends Equatable {
  const ConsentFormState();
  
  @override
  List<Object?> get props => [];
}

class ConsentFormInitial extends ConsentFormState {}

class ConsentFormLoading extends ConsentFormState {}

class ConsentFormSignatureUploading extends ConsentFormState {}

class ConsentFormSubmitted extends ConsentFormState {}

class ConsentFormLoaded extends ConsentFormState {
  final ConsentFormModel form;

  const ConsentFormLoaded(this.form);

  @override
  List<Object?> get props => [form];
}

class ConsentFormError extends ConsentFormState {
  final String message;

  const ConsentFormError(this.message);

  @override
  List<Object?> get props => [message];
}
