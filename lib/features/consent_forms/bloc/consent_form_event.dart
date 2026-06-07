import 'dart:typed_data';
import 'package:equatable/equatable.dart';
import '../../../data/models/consent_form_model.dart';

abstract class ConsentFormEvent extends Equatable {
  const ConsentFormEvent();

  @override
  List<Object?> get props => [];
}

class SubmitFormRequested extends ConsentFormEvent {
  final ConsentFormModel form;
  final Uint8List signatureBytes;
  final String appointmentId;

  const SubmitFormRequested({
    required this.form,
    required this.signatureBytes,
    required this.appointmentId,
  });

  @override
  List<Object?> get props => [form, signatureBytes, appointmentId];
}

class LoadFormForAppointment extends ConsentFormEvent {
  final String appointmentId;

  const LoadFormForAppointment(this.appointmentId);

  @override
  List<Object?> get props => [appointmentId];
}
