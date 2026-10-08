part of 'change_request_bloc.dart';

abstract class ChangeRequestEvent extends Equatable {
  const ChangeRequestEvent();

  @override
  List<Object?> get props => [];
}

class LoadChangeRequests extends ChangeRequestEvent {
  const LoadChangeRequests();
}

class CreateChangeRequest extends ChangeRequestEvent {
  final ChangeRequestModel request;

  const CreateChangeRequest(this.request);

  @override
  List<Object?> get props => [request];
}

class DecideChangeRequest extends ChangeRequestEvent {
  final String id;
  final bool approve;

  /// Called after an approval or rejection went through — the calendar
  /// reloads so an approved change shows up.
  final void Function()? onDone;

  const DecideChangeRequest({required this.id, required this.approve, this.onDone});

  @override
  List<Object?> get props => [id, approve];
}

class WithdrawChangeRequest extends ChangeRequestEvent {
  final String id;

  const WithdrawChangeRequest(this.id);

  @override
  List<Object?> get props => [id];
}
