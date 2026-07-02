import 'package:equatable/equatable.dart';

import '../../../data/models/subscription_info.dart';

abstract class SubscriptionEvent extends Equatable {
  const SubscriptionEvent();

  @override
  List<Object?> get props => [];
}

/// Resolve the current entitlement (on login / app start / after purchase).
class SubscriptionCheckRequested extends SubscriptionEvent {
  const SubscriptionCheckRequested();
}

class SubscriptionPurchaseRequested extends SubscriptionEvent {
  final SubscriptionOffer offer;

  const SubscriptionPurchaseRequested(this.offer);

  @override
  List<Object?> get props => [offer];
}

class SubscriptionRestoreRequested extends SubscriptionEvent {
  const SubscriptionRestoreRequested();
}

/// Clear subscription state (dispatched on sign-out).
class SubscriptionResetRequested extends SubscriptionEvent {
  const SubscriptionResetRequested();
}
