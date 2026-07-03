import 'package:equatable/equatable.dart';

import '../../../data/models/artist_model.dart';

abstract class StaffState extends Equatable {
  const StaffState();

  @override
  List<Object?> get props => [];
}

class StaffInitial extends StaffState {
  const StaffInitial();
}

class StaffLoading extends StaffState {
  const StaffLoading();
}

class StaffLoaded extends StaffState {
  final List<ArtistModel> artists;
  final ArtistModel? currentArtist;

  const StaffLoaded(this.artists, {this.currentArtist});

  /// Single source of truth for role-gating in the UI — true only once the
  /// current user's own artist row is known and its role is 'owner'.
  bool get isOwner => currentArtist?.isOwner ?? false;

  @override
  List<Object?> get props => [artists, currentArtist];
}

class StaffError extends StaffState {
  final String message;

  const StaffError(this.message);

  @override
  List<Object?> get props => [message];
}
