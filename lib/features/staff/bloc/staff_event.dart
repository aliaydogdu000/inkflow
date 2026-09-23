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

class UpdateArtistCommission extends StaffEvent {
  final String id;
  final double rate;

  const UpdateArtistCommission({required this.id, required this.rate});

  @override
  List<Object?> get props => [id, rate];
}

class RemoveArtist extends StaffEvent {
  final String id;

  const RemoveArtist(this.id);

  @override
  List<Object?> get props => [id];
}
