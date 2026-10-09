import 'package:equatable/equatable.dart';

abstract class StaffEvent extends Equatable {
  const StaffEvent();

  @override
  List<Object?> get props => [];
}

class LoadArtists extends StaffEvent {
  final String query;

  const LoadArtists({this.query = ''});

  @override
  List<Object?> get props => [query];
}

class InviteArtist extends StaffEvent {
  final String email;
  final String name;

  const InviteArtist({required this.email, required this.name});

  @override
  List<Object?> get props => [email, name];
}

class UpdateWorkingHours extends StaffEvent {
  final String id;
  final Map<String, dynamic> workingHours;

  const UpdateWorkingHours({required this.id, required this.workingHours});

  @override
  List<Object?> get props => [id, workingHours];
}

class UpdateArtistRole extends StaffEvent {
  final String id;
  final String role;

  const UpdateArtistRole({required this.id, required this.role});

  @override
  List<Object?> get props => [id, role];
}

/// Saves how an artist is paid: commission rate and monthly fixed pay. A
/// fixed-only artist has rate 0; a commission-only one salary 0.
class UpdateArtistPay extends StaffEvent {
  final String id;
  final double rate;
  final double salary;

  const UpdateArtistPay({
    required this.id,
    required this.rate,
    required this.salary,
  });

  @override
  List<Object?> get props => [id, rate, salary];
}

class UpdateArtistLocation extends StaffEvent {
  final String id;
  final String? locationId;

  const UpdateArtistLocation({required this.id, required this.locationId});

  @override
  List<Object?> get props => [id, locationId];
}

class RemoveArtist extends StaffEvent {
  final String id;

  const RemoveArtist(this.id);

  @override
  List<Object?> get props => [id];
}
