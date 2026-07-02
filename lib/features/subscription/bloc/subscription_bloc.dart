import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/subscription_info.dart';
import '../../../data/repositories/studio_repository.dart';
import '../../../data/repositories/subscription_repository.dart';
import 'subscription_event.dart';
import 'subscription_state.dart';

export 'subscription_event.dart';
export 'subscription_state.dart';

class SubscriptionBloc extends Bloc<SubscriptionEvent, SubscriptionState> {
  final StudioRepository _studioRepository;
  final SubscriptionRepository _subscriptionRepository;

  SubscriptionBloc({
    required StudioRepository studioRepository,
    required SubscriptionRepository subscriptionRepository,
  })  : _studioRepository = studioRepository,
        _subscriptionRepository = subscriptionRepository,
        super(const SubscriptionUnknown()) {
    on<SubscriptionCheckRequested>(_onCheckRequested);
    on<SubscriptionPurchaseRequested>(_onPurchaseRequested);
    on<SubscriptionRestoreRequested>(_onRestoreRequested);
    on<SubscriptionResetRequested>(_onResetRequested);
  }

  Future<void> _onCheckRequested(
    SubscriptionCheckRequested event,
    Emitter<SubscriptionState> emit,
  ) async {
    emit(const SubscriptionUnknown());
    try {
      final studio = await _studioRepository.fetchMyStudio();
      final info = await _subscriptionRepository.fetchStatus(studio);

      switch (info.access) {
        case SubscriptionAccess.active:
          emit(SubscriptionActive(info));
        case SubscriptionAccess.trial:
          emit(SubscriptionTrial(info));
        case SubscriptionAccess.expired:
          final offers = await _fetchOffersSafely();
          emit(SubscriptionExpired(offers: offers));
      }
    } catch (_) {
      emit(const SubscriptionCheckFailed());
    }
  }

  Future<void> _onPurchaseRequested(
    SubscriptionPurchaseRequested event,
    Emitter<SubscriptionState> emit,
  ) async {
    final current = state;
    if (current is! SubscriptionExpired || current.isPurchasing) return;

    emit(current.copyWith(isPurchasing: true, error: null));
    try {
      final activated = await _subscriptionRepository.purchase(event.offer);
      if (activated) {
        add(const SubscriptionCheckRequested());
      } else {
        emit(current.copyWith(
          isPurchasing: false,
          error: SubscriptionErrorCode.purchaseFailed,
        ));
      }
    } on PurchaseCancelledException {
      emit(current.copyWith(isPurchasing: false, error: null));
    } on StoreNotConfiguredException {
      emit(current.copyWith(
        isPurchasing: false,
        error: SubscriptionErrorCode.storeNotConfigured,
      ));
    } catch (_) {
      emit(current.copyWith(
        isPurchasing: false,
        error: SubscriptionErrorCode.purchaseFailed,
      ));
    }
  }

  Future<void> _onRestoreRequested(
    SubscriptionRestoreRequested event,
    Emitter<SubscriptionState> emit,
  ) async {
    final current = state;
    if (current is! SubscriptionExpired || current.isPurchasing) return;

    emit(current.copyWith(isPurchasing: true, error: null));
    try {
      final activated = await _subscriptionRepository.restore();
      if (activated) {
        add(const SubscriptionCheckRequested());
      } else {
        emit(current.copyWith(
          isPurchasing: false,
          error: SubscriptionErrorCode.restoreNothingToRestore,
        ));
      }
    } on StoreNotConfiguredException {
      emit(current.copyWith(
        isPurchasing: false,
        error: SubscriptionErrorCode.storeNotConfigured,
      ));
    } catch (_) {
      emit(current.copyWith(
        isPurchasing: false,
        error: SubscriptionErrorCode.restoreFailed,
      ));
    }
  }

  void _onResetRequested(
    SubscriptionResetRequested event,
    Emitter<SubscriptionState> emit,
  ) {
    emit(const SubscriptionUnknown());
  }

  Future<List<SubscriptionOffer>> _fetchOffersSafely() async {
    try {
      return await _subscriptionRepository.fetchOffers();
    } catch (_) {
      return const [];
    }
  }
}
