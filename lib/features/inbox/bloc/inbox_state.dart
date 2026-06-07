import 'package:equatable/equatable.dart';
import '../../../data/models/appointment_request_model.dart';

abstract class InboxState extends Equatable {
  const InboxState();

  @override
  List<Object> get props => [];
}

class InboxInitial extends InboxState {}

class InboxLoading extends InboxState {}

class InboxLoaded extends InboxState {
  final List<AppointmentRequestModel> requests;

  const InboxLoaded(this.requests);

  @override
  List<Object> get props => [requests];
}

class InboxError extends InboxState {
  final String message;

  const InboxError(this.message);

  @override
  List<Object> get props => [message];
}

class InboxActionSuccess extends InboxState {
  final String message;
  final bool isApproved;

  const InboxActionSuccess(this.message, {this.isApproved = false});

  @override
  List<Object> get props => [message, isApproved];
}
