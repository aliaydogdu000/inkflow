part of 'change_request_bloc.dart';

class ChangeRequestState extends Equatable {
  final List<ChangeRequestModel> pending;
  final String? error;

  const ChangeRequestState({this.pending = const [], this.error});

  ChangeRequestModel? pendingFor(String? appointmentId) {
    if (appointmentId == null) return null;
    for (final r in pending) {
      if (r.appointmentId == appointmentId) return r;
    }
    return null;
  }

  @override
  List<Object?> get props => [pending, error];
}
