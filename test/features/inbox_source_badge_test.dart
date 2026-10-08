// The channel badge added in roadmap #6b sits in a Row next to the customer
// name and the "preferred date" pill. Only the name is Expanded — both pills
// are fixed-width — so the interesting question is what happens on a narrow
// phone in Turkish, where the date label is longest.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/data/models/appointment_request_model.dart';
import 'package:inkflow/data/repositories/appointment_repository.dart';
import 'package:inkflow/data/repositories/customer_repository.dart';
import 'package:inkflow/data/repositories/inbox_repository.dart';
import 'package:inkflow/features/inbox/bloc/inbox_bloc.dart';
// Not a `part` file: this bloc uses plain imports, unlike the finance and
// settings blocs, so the events have to be imported separately.
import 'package:inkflow/features/inbox/bloc/inbox_event.dart';
import 'package:inkflow/features/inbox/views/inbox_screen.dart';
import 'package:inkflow/features/appointments/bloc/change_request_bloc.dart';

import '../helpers/test_harness.dart';

class _FakeInboxRepository extends InboxRepository {
  _FakeInboxRepository(this.requests) : super(client: stubSupabaseClient());

  final List<AppointmentRequestModel> requests;

  @override
  Future<List<AppointmentRequestModel>> fetchIncomingRequests() async =>
      requests;
}

class _FakeCustomerRepository extends CustomerRepository {
  _FakeCustomerRepository() : super(client: stubSupabaseClient());
}

class _FakeAppointmentRepository extends AppointmentRepository {
  _FakeAppointmentRepository() : super(client: stubSupabaseClient());
}

Widget _wrap(List<AppointmentRequestModel> requests) {
  final appointmentRepository = _FakeAppointmentRepository();
  return RepositoryProvider<AppointmentRepository>.value(
    value: appointmentRepository,
    child: MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => InboxBloc(
            inboxRepository: _FakeInboxRepository(requests),
            customerRepository: _FakeCustomerRepository(),
            appointmentRepository: appointmentRepository,
          )..add(const LoadRequests()),
        ),
        BlocProvider(
          create: (_) =>
              ChangeRequestBloc(repository: FakeChangeRequestRepository()),
        ),
      ],
      child: wrapWithApp(const InboxScreen()),
    ),
  );
}

final _tagged = AppointmentRequestModel(
  id: 'r1',
  // A realistic long-ish Turkish name, which is what squeezes the row.
  customerName: 'Ayşe Nur Karaahmetoğlu',
  tattooDescription: 'Sol bilek, ince çizgi, küçük ay motifi',
  preferredDate: DateTime(2026, 9, 24),
  source: 'instagram',
);

final _untagged = AppointmentRequestModel(
  id: 'r2',
  customerName: 'Mehmet Yılmaz',
  tattooDescription: 'Sırt, geometrik',
  preferredDate: DateTime(2026, 9, 25),
  // Requests that came in before #6b, and untagged links, have no source.
);

void main() {
  testWidgets('shows the channel badge only on tagged requests', (tester) async {
    await tester.pumpWidget(_wrap([_tagged, _untagged]));
    await tester.pumpAndSettle();

    expectNoOverflow(tester);
    expect(find.text('Ayşe Nur Karaahmetoğlu'), findsOneWidget);
    expect(find.text('Mehmet Yılmaz'), findsOneWidget);
    // One badge for two requests: the untagged one must not grow one. The
    // label renders the raw tag, so it reads "instagram üzerinden" rather
    // than a capitalised "Instagram".
    expect(find.text('instagram üzerinden'), findsOneWidget);
  });

  testWidgets('name, date pill and badge fit on a narrow phone', (tester) async {
    // 320pt is the narrowest screen that can run this app (iPhone SE 1st gen
    // reached iOS 15). flutter_test also renders every glyph as a full em
    // square, so text here is roughly twice its real width — which makes this
    // a deliberately strict bound rather than a measurement of a real device.
    tester.view.physicalSize = const Size(320 * 3, 568 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap([_tagged]));
    await tester.pumpAndSettle();

    expectNoOverflow(tester);
  });
}
