import 'package:equatable/equatable.dart';

import '../../../data/models/customer_model.dart';

abstract class CustomerEvent extends Equatable {
  const CustomerEvent();

  @override
  List<Object?> get props => [];
}

class LoadCustomers extends CustomerEvent {
  final String query;

  const LoadCustomers({this.query = ''});

  @override
  List<Object?> get props => [query];
}

class AddCustomer extends CustomerEvent {
  final CustomerModel customer;

  const AddCustomer(this.customer);

  @override
  List<Object?> get props => [customer];
}

class UpdateCustomer extends CustomerEvent {
  final CustomerModel customer;

  const UpdateCustomer(this.customer);

  @override
  List<Object?> get props => [customer];
}

/// Clears the NEW badge: first open of the customer detail view stamps
/// viewed_at (DB-backed so it stays consistent across devices).
class MarkCustomerViewed extends CustomerEvent {
  final String id;

  const MarkCustomerViewed(this.id);

  @override
  List<Object?> get props => [id];
}

/// GDPR/KVKK right-to-erasure — anonymizes the customer's PII rather than
/// hard-deleting the row (see CustomerRepository.anonymizeCustomer).
class AnonymizeCustomer extends CustomerEvent {
  final String id;

  const AnonymizeCustomer(this.id);

  @override
  List<Object?> get props => [id];
}
