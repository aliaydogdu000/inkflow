import 'package:equatable/equatable.dart';

abstract class ConsentFormState extends Equatable {
  const ConsentFormState();
  
  @override
  List<Object?> get props => [];
}

class ConsentFormInitial extends ConsentFormState {}

class ConsentFormLoading extends ConsentFormState {}

class ConsentFormSignatureUploading extends ConsentFormState {}

class ConsentFormSubmitted extends ConsentFormState {}

class ConsentFormError extends ConsentFormState {
  final String message;

  const ConsentFormError(this.message);

  @override
  List<Object?> get props => [message];
}
