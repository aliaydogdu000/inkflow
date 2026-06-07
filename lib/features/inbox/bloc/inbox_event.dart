import 'package:equatable/equatable.dart';
import '../../../data/models/appointment_request_model.dart';

abstract class InboxEvent extends Equatable {
  const InboxEvent();

  @override
  List<Object> get props => [];
}

class LoadRequests extends InboxEvent {
  const LoadRequests();
}

class ApproveRequest extends InboxEvent {
  final AppointmentRequestModel request;

  const ApproveRequest(this.request);

  @override
  List<Object> get props => [request];
}

class DeclineRequest extends InboxEvent {
  final String requestId;

  const DeclineRequest(this.requestId);

  @override
  List<Object> get props => [requestId];
}
