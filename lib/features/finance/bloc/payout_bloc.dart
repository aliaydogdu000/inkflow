import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../data/models/artist_model.dart';
import '../../../data/models/payout_model.dart';
import '../../../data/repositories/artist_repository.dart';
import '../../../data/repositories/payout_repository.dart';

part 'payout_event.dart';
part 'payout_state.dart';

class PayoutBloc extends Bloc<PayoutEvent, PayoutState> {
  final PayoutRepository _payoutRepository;
  final ArtistRepository _artistRepository;

  PayoutBloc({
    required PayoutRepository payoutRepository,
    required ArtistRepository artistRepository,
  })  : _payoutRepository = payoutRepository,
        _artistRepository = artistRepository,
        super(PayoutInitial()) {
    on<LoadPayouts>(_onLoad);
    on<RecordPayout>(_onRecord);
    on<DeletePayout>(_onDelete);
  }

  Future<void> _onLoad(LoadPayouts event, Emitter<PayoutState> emit) async {
    emit(PayoutLoading());
    try {
      final month = DateTime(event.month.year, event.month.month);
      final nextMonth = DateTime(month.year, month.month + 1);
      final results = await Future.wait([
        _payoutRepository.fetchEarnings(month, nextMonth),
        _artistRepository.fetchArtists(),
        _payoutRepository.fetchEarningsByLocation(month, nextMonth),
      ]);
      final byLocation = <String, Map<String?, LocationEarnings>>{};
      for (final e in results[2] as List<LocationEarnings>) {
        (byLocation[e.artistId] ??= {})[e.locationId] = e;
      }
      final earnings = {
        for (final e in results[0] as List<ArtistEarnings>) e.artistId: e,
      };
      final rows = <PayoutRow>[
        for (final artist in results[1] as List<ArtistModel>)
          if (artist.id != null)
            PayoutRow(
              artist: artist,
              earnings: earnings[artist.id] ??
                  ArtistEarnings(artistId: artist.id!),
              byLocation: byLocation[artist.id] ?? const {},
            ),
      ]
          // An owner who does not tattoo has nothing to show here.
          .where((r) =>
              !r.artist.isOwner ||
              r.earnings.collected != 0 ||
              r.earnings.salary != 0 ||
              r.earnings.balance != 0)
          .toList();
      emit(PayoutLoaded(month: month, rows: rows));
    } catch (e) {
      emit(PayoutError(e.toString()));
    }
  }

  Future<void> _onRecord(RecordPayout event, Emitter<PayoutState> emit) async {
    try {
      await _payoutRepository.addPayout(event.payout);
      add(LoadPayouts(event.month));
    } catch (e) {
      emit(PayoutError(e.toString()));
    }
  }

  Future<void> _onDelete(DeletePayout event, Emitter<PayoutState> emit) async {
    try {
      await _payoutRepository.deletePayout(event.id);
      add(LoadPayouts(event.month));
    } catch (e) {
      emit(PayoutError(e.toString()));
    }
  }
}
