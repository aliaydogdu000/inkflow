import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../data/models/appointment_model.dart';
import '../../../data/repositories/appointment_repository.dart';
import '../../../data/repositories/inbox_repository.dart';
import '../../../data/repositories/customer_repository.dart';
import '../../../data/models/customer_model.dart';
import 'inbox_event.dart';
import 'inbox_state.dart';

class InboxBloc extends Bloc<InboxEvent, InboxState> {
  final InboxRepository _inboxRepository;
  final CustomerRepository _customerRepository;
  final AppointmentRepository _appointmentRepository;

  InboxBloc({
    required InboxRepository inboxRepository,
    required CustomerRepository customerRepository,
    required AppointmentRepository appointmentRepository,
  })  : _inboxRepository = inboxRepository,
        _customerRepository = customerRepository,
        _appointmentRepository = appointmentRepository,
        super(InboxInitial()) {
    on<LoadRequests>(_onLoadRequests);
    on<ApproveRequest>(_onApproveRequest);
    on<DeclineRequest>(_onDeclineRequest);
  }

  Future<void> _onLoadRequests(LoadRequests event, Emitter<InboxState> emit) async {
    emit(InboxLoading());
    try {
      final requests = await _inboxRepository.fetchIncomingRequests();
      emit(InboxLoaded(requests));
    } catch (e) {
      emit(InboxError('Failed to load requests: ${e.toString()}'));
    }
  }

  Future<void> _onApproveRequest(ApproveRequest event, Emitter<InboxState> emit) async {
    final currentState = state;
    if (currentState is! InboxLoaded) return;

    try {
      // 1. Claim the request FIRST (atomic compare-and-set on
      // status='pending'). Creating the customer before claiming caused a
      // real bug: two devices approving the same cached request produced
      // duplicate customer records — the loser must bail before any insert.
      final claimed =
          await _inboxRepository.claimRequest(event.request.id!, 'approved');
      if (!claimed) {
        emit(const InboxActionSuccess(
          'This request was already handled on another device.',
        ));
        final requests = await _inboxRepository.fetchIncomingRequests();
        emit(InboxLoaded(requests));
        return;
      }

      // 2. Create a Customer from the Request — the tattoo description and
      // reference photo travel with the customer so dateless requests don't
      // lose them (they're visible in the customer detail view).
      final newCustomer = await _customerRepository.addCustomer(CustomerModel(
        name: event.request.customerName,
        email: event.request.customerEmail,
        phone: event.request.customerPhone,
        notes: event.request.tattooDescription,
        photoPath: event.request.photoPath,
      ));

      // 3. When a preferred date exists, also create a pending appointment
      // on it (midday, so date-only values don't drift across timezones),
      // carrying over the description and the tattoo reference photo.
      // Without a date, inventing one would be wrong — customer only, the
      // studio schedules manually.
      var appointmentCreated = false;
      final preferred = event.request.preferredDate;
      if (preferred != null && newCustomer.id != null) {
        await _appointmentRepository.addAppointment(AppointmentModel(
          customerId: newCustomer.id!,
          appointmentDate:
              DateTime(preferred.year, preferred.month, preferred.day, 12),
          notes: event.request.tattooDescription,
          photoPath: event.request.photoPath,
          status: 'pending',
        ));
        appointmentCreated = true;
      }

      // 4. Update UI
      final updatedRequests = List.of(currentState.requests)
        ..removeWhere((req) => req.id == event.request.id);

      emit(InboxActionSuccess(
        appointmentCreated
            ? 'Request approved! Customer and a pending appointment on the preferred date were created.'
            : 'Request approved! The customer has been created — no preferred date was given, please schedule the appointment in the Calendar.',
        isApproved: true,
      ));
      emit(InboxLoaded(updatedRequests));
    } catch (e) {
      emit(InboxError('Failed to approve request: ${e.toString()}'));
      emit(InboxLoaded(currentState.requests)); // Re-emit loaded state
    }
  }

  Future<void> _onDeclineRequest(DeclineRequest event, Emitter<InboxState> emit) async {
    final currentState = state;
    if (currentState is! InboxLoaded) return;

    try {
      final claimed =
          await _inboxRepository.claimRequest(event.requestId, 'declined');

      final updatedRequests = List.of(currentState.requests)
        ..removeWhere((req) => req.id == event.requestId);

      emit(InboxActionSuccess(claimed
          ? 'Request declined.'
          : 'This request was already handled on another device.'));
      emit(InboxLoaded(updatedRequests));
    } catch (e) {
      emit(InboxError('Failed to decline request: ${e.toString()}'));
      emit(InboxLoaded(currentState.requests)); // Re-emit loaded state
    }
  }
}
