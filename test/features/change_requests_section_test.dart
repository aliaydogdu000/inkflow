// The Inbox's change request queue: the owner approves or rejects, anyone
// else can only take back their own request.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/core/enums/app_currency.dart';
import 'package:inkflow/data/models/appointment_model.dart';
import 'package:inkflow/data/models/artist_model.dart';
import 'package:inkflow/data/models/change_request_model.dart';
import 'package:inkflow/data/models/studio_model.dart';
import 'package:inkflow/data/repositories/appointment_repository.dart';
import 'package:inkflow/data/repositories/artist_repository.dart';
import 'package:inkflow/data/repositories/studio_repository.dart';
import 'package:inkflow/features/appointments/bloc/appointment_bloc.dart';
import 'package:inkflow/features/appointments/bloc/change_request_bloc.dart';
import 'package:inkflow/features/appointments/views/change_requests_section.dart';
import 'package:inkflow/features/settings/bloc/studio_bloc.dart';
import 'package:inkflow/features/staff/bloc/staff_bloc.dart';

import '../helpers/test_harness.dart';

class _Studio extends StudioRepository {
  _Studio() : super(client: stubSupabaseClient());

  @override
  Future<StudioModel> fetchMyStudio() async => const StudioModel(
      id: 'st', name: 'S', currency: AppCurrency.tryLira, slug: 's');
}

class _Artists extends ArtistRepository {
  _Artists(this.me) : super(client: stubSupabaseClient());

  final ArtistModel me;

  @override
  Future<List<ArtistModel>> fetchArtists() async => const [_owner, _selin];

  @override
  ArtistModel? findCurrentArtist(List<ArtistModel> artists) => me;
}

class _Appointments extends AppointmentRepository {
  _Appointments() : super(client: stubSupabaseClient());

  int loads = 0;

  @override
  Future<List<AppointmentModel>> fetchAppointments(DateTime s, DateTime e) async {
    loads++;
    return [];
  }
}

const _owner = ArtistModel(id: 'o', userId: 'u-o', name: 'Ali', role: 'owner');
const _selin = ArtistModel(id: 's', userId: 'u-s', name: 'Selin Koç');

final _request = ChangeRequestModel(
  id: 'cr1',
  appointmentId: 'a1',
  requestedBy: 'u-s',
  customerName: 'Ayşe Nur Karaahmetoğlu',
  changes: {
    'appointment_date': DateTime(2026, 10, 12, 16, 30).toUtc().toIso8601String(),
    'price': 4500,
  },
  previous: {
    'appointment_date': DateTime(2026, 10, 10, 14, 0).toUtc().toIso8601String(),
    'price': 4000,
  },
);

Widget _wrap(ArtistModel me, FakeChangeRequestRepository requests, _Appointments appts) {
  return MultiBlocProvider(
    providers: [
      BlocProvider(lazy: false, create: (_) => StudioBloc(repository: _Studio())..add(LoadStudio())),
      BlocProvider(
          lazy: false,
          create: (_) => StaffBloc(repository: _Artists(me))..add(const LoadArtists())),
      BlocProvider(create: (_) => AppointmentBloc(repository: appts)),
      BlocProvider(
          create: (_) =>
              ChangeRequestBloc(repository: requests)..add(const LoadChangeRequests())),
    ],
    child: wrapWithApp(const Scaffold(body: ChangeRequestsSection())),
  );
}

void main() {
  test('model reads what changes and what it was', () {
    expect(_request.changesDate, isTrue);
    expect(_request.changesPrice, isTrue);
    expect(_request.changesDuration, isFalse);
    expect(_request.newPrice, 4500);
    expect(_request.oldPrice, 4000);
    expect(_request.newDate, DateTime(2026, 10, 12, 16, 30));
  });

  testWidgets('nothing renders without pending requests', (tester) async {
    await tester.pumpWidget(_wrap(_owner, FakeChangeRequestRepository(), _Appointments()));
    await tester.pumpAndSettle();
    expect(find.text('Değişiklik talepleri'.toUpperCase()), findsNothing);
    expect(find.byType(Card), findsNothing);
  });

  testWidgets('the owner sees who asked for what, and approves', (tester) async {
    final requests = FakeChangeRequestRepository([_request]);
    final appts = _Appointments();
    await tester.pumpWidget(_wrap(_owner, requests, appts));
    await tester.pumpAndSettle();
    expectNoOverflow(tester);

    expect(find.text('Ayşe Nur Karaahmetoğlu'), findsOneWidget);
    expect(find.text('Selin Koç istiyor'), findsOneWidget);
    expect(find.textContaining('4.500,00'), findsOneWidget);
    expect(find.textContaining('4.000,00'), findsOneWidget);
    expect(find.text('Talebi geri çek'), findsNothing);

    await tester.tap(find.text('Onayla'));
    await tester.pumpAndSettle();
    expect(requests.decided, [('cr1', true)]);
    expect(find.byType(Card), findsNothing);
    expect(find.text('Değişiklik uygulandı.'), findsOneWidget);
  });

  testWidgets('the owner can reject', (tester) async {
    final requests = FakeChangeRequestRepository([_request]);
    await tester.pumpWidget(_wrap(_owner, requests, _Appointments()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reddet'));
    await tester.pumpAndSettle();
    expect(requests.decided, [('cr1', false)]);
  });

  testWidgets('the requester can only withdraw', (tester) async {
    final requests = FakeChangeRequestRepository([_request]);
    await tester.pumpWidget(_wrap(_selin, requests, _Appointments()));
    await tester.pumpAndSettle();
    expect(find.text('Onayla'), findsNothing);
    await tester.tap(find.text('Talebi geri çek'));
    await tester.pumpAndSettle();
    expect(requests.withdrawn, ['cr1']);
  });

  testWidgets('fits a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320 * 3, 568 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
        _wrap(_owner, FakeChangeRequestRepository([_request]), _Appointments()));
    await tester.pumpAndSettle();
    expectNoOverflow(tester);
  });
}
