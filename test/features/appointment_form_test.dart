// The add-appointment sheet grew a service picker (#5) and a price field (#4).
// The interesting behaviour is the link between them: picking a service fills
// the price, but must never overwrite an amount the user typed themselves.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/core/enums/app_currency.dart';
import 'package:inkflow/core/services/analytics_service.dart';
import 'package:inkflow/data/models/appointment_model.dart';
import 'package:inkflow/data/models/artist_model.dart';
import 'package:inkflow/data/models/customer_model.dart';
import 'package:inkflow/data/models/service_model.dart';
import 'package:inkflow/data/models/studio_model.dart';
import 'package:inkflow/data/repositories/appointment_repository.dart';
import 'package:inkflow/data/repositories/artist_repository.dart';
import 'package:inkflow/data/repositories/customer_repository.dart';
import 'package:inkflow/data/repositories/service_repository.dart';
import 'package:inkflow/data/repositories/studio_repository.dart';
import 'package:inkflow/features/appointments/bloc/appointment_bloc.dart';
import 'package:inkflow/features/appointments/views/calendar_screen.dart';
import 'package:inkflow/features/customers/bloc/customer_bloc.dart';
import 'package:inkflow/features/settings/bloc/service_bloc.dart';
import 'package:inkflow/features/settings/bloc/studio_bloc.dart';
import 'package:inkflow/features/staff/bloc/staff_bloc.dart';

import '../helpers/test_harness.dart';

class _FakeStudioRepository extends StudioRepository {
  _FakeStudioRepository() : super(client: stubSupabaseClient());

  @override
  Future<StudioModel> fetchMyStudio() async => const StudioModel(
        id: 'studio-1',
        name: 'Test Stüdyo',
        currency: AppCurrency.tryLira,
        slug: 'test-studyo',
      );
}

class _FakeAppointmentRepository extends AppointmentRepository {
  _FakeAppointmentRepository([this.appointments = const []])
      : super(client: stubSupabaseClient());

  final List<AppointmentModel> appointments;
  final List<(String, int?)> durationUpdates = [];
  final List<AppointmentModel> updates = [];

  @override
  Future<AppointmentModel> updateAppointment(AppointmentModel appointment) async {
    updates.add(appointment);
    return appointment;
  }

  @override
  Future<List<AppointmentModel>> fetchAppointments(
    DateTime start,
    DateTime end,
  ) async =>
      List.of(appointments);

  @override
  Future<AppointmentModel> updateAppointmentDuration(
    String id,
    int? minutes,
  ) async {
    durationUpdates.add((id, minutes));
    return appointments
        .firstWhere((a) => a.id == id)
        .copyWith(durationMinutes: minutes);
  }
}

class _FakeCustomerRepository extends CustomerRepository {
  _FakeCustomerRepository() : super(client: stubSupabaseClient());

  @override
  Future<List<CustomerModel>> fetchCustomers() async =>
      [const CustomerModel(id: 'c1', name: 'Ayşe Nur Karaahmetoğlu')];
}

class _FakeArtistRepository extends ArtistRepository {
  _FakeArtistRepository() : super(client: stubSupabaseClient());

  @override
  Future<List<ArtistModel>> fetchArtists() async => [];
}

class _FakeServiceRepository extends ServiceRepository {
  _FakeServiceRepository() : super(client: stubSupabaseClient());

  @override
  Future<List<ServiceModel>> fetchServices({bool activeOnly = false}) async =>
      const [
        ServiceModel(id: 's1', name: 'Küçük dövme', price: 2500, durationMinutes: 90),
        // No default price: picking this one must leave the field alone.
        ServiceModel(id: 's2', name: 'Kol kaplama (sleeve)'),
      ];
}

Widget _wrap([_FakeAppointmentRepository? appointments]) {
  final appointmentRepository = appointments ?? _FakeAppointmentRepository();
  final customerRepository = _FakeCustomerRepository();
  return MultiBlocProvider(
    providers: [
      RepositoryProvider<AnalyticsService>(create: (_) => AnalyticsService()),
      RepositoryProvider<AppointmentRepository>.value(
          value: appointmentRepository),
      RepositoryProvider<CustomerRepository>.value(value: customerRepository),
      BlocProvider(
        create: (_) =>
            StudioBloc(repository: _FakeStudioRepository())..add(LoadStudio()),
      ),
      BlocProvider(
        create: (_) => AppointmentBloc(repository: appointmentRepository),
      ),
      BlocProvider(create: (_) => CustomerBloc(repository: customerRepository)),
      BlocProvider(create: (_) => StaffBloc(repository: _FakeArtistRepository())),
      BlocProvider(
        create: (_) => ServiceBloc(repository: _FakeServiceRepository()),
      ),
    ],
    child: wrapWithApp(const CalendarScreen()),
  );
}

/// Taps the calendar's "add appointment" button and waits for the sheet.
Future<void> _openForm(WidgetTester tester) async {
  await tester.tap(find.byType(FloatingActionButton).first);
  await tester.pumpAndSettle();
}

/// The service picker is the only `String?` dropdown on the form — the
/// customer and artist pickers are `String`, because neither is optional.
final _serviceDropdown = find.byType(DropdownButtonFormField<String?>);

/// Opens the service dropdown and picks [name] from the menu.
///
/// Two taps, not one: a closed DropdownButtonFormField renders only the
/// selected entry, so the options do not exist in the tree until it opens.
Future<void> _pickService(WidgetTester tester, String name) async {
  await tester.tap(_serviceDropdown);
  await tester.pumpAndSettle();
  await tester.tap(find.text(name).last);
  await tester.pumpAndSettle();
}

Finder _priceField() => find.ancestor(
      of: find.text('Anlaşılan tutar (isteğe bağlı)'),
      matching: find.byType(TextFormField),
    );

String _priceText(WidgetTester tester) =>
    tester.widget<TextFormField>(_priceField()).controller?.text ?? '';

void main() {
  testWidgets('the add-appointment sheet opens without throwing',
      (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();
    await _openForm(tester);

    expectNoOverflow(tester);
    // The service picker only appears when the studio has active services,
    // and this fake has two.
    expect(_serviceDropdown, findsOneWidget);
    expect(_priceField(), findsOneWidget);
    // Nothing picked yet, so the dropdown shows the "no service" entry.
    expect(find.text('Hizmet yok'), findsOneWidget);
  });

  testWidgets('picking a service fills an empty price field', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();
    await _openForm(tester);

    await _pickService(tester, 'Küçük dövme');

    expectNoOverflow(tester);
    expect(_priceText(tester), '2500');
  });

  testWidgets('picking a service does not overwrite a typed price',
      (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();
    await _openForm(tester);

    // The studio agreed 4000 with this client, whatever the catalogue says,
    // and that number must survive picking the service.
    await tester.enterText(_priceField(), '4000');
    await tester.pumpAndSettle();

    await _pickService(tester, 'Küçük dövme');

    expectNoOverflow(tester);
    expect(_priceText(tester), '4000');
  });

  testWidgets('a service with no default price leaves the field alone',
      (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();
    await _openForm(tester);

    await _pickService(tester, 'Kol kaplama (sleeve)');

    expectNoOverflow(tester);
    expect(_priceText(tester), '');
  });

  group('duration', () {
    final durationDropdown = find.byType(DropdownButtonFormField<int?>);

    Future<void> pickDuration(WidgetTester tester, String label) async {
      await tester.tap(durationDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    testWidgets('starts unset', (tester) async {
      await tester.pumpWidget(_wrap());
      await tester.pumpAndSettle();
      await _openForm(tester);

      expect(durationDropdown, findsOneWidget);
      expect(find.text('Belirtilmedi'), findsOneWidget);
    });

    testWidgets('picking a service fills its duration', (tester) async {
      await tester.pumpWidget(_wrap());
      await tester.pumpAndSettle();
      await _openForm(tester);

      await _pickService(tester, 'Küçük dövme');

      expectNoOverflow(tester);
      expect(find.text('1 sa 30 dk'), findsOneWidget);
    });

    testWidgets('a picked duration survives picking a service',
        (tester) async {
      await tester.pumpWidget(_wrap());
      await tester.pumpAndSettle();
      await _openForm(tester);

      await pickDuration(tester, '3 sa');
      await _pickService(tester, 'Küçük dövme');

      expect(find.text('3 sa'), findsOneWidget);
      expect(find.text('1 sa 30 dk'), findsNothing);
    });
  });

  group('changing the duration of a saved appointment', () {
    final now = DateTime.now();
    AppointmentModel appt(String id, int hour, {int? duration}) =>
        AppointmentModel(
          id: id,
          customerId: 'c1',
          artistId: 'a1',
          appointmentDate: DateTime(now.year, now.month, now.day, hour),
          durationMinutes: duration,
          status: 'confirmed',
          customer: CustomerModel(id: 'c1', name: 'Müşteri $id'),
        );

    Future<void> openChangeDuration(WidgetTester tester, String customer) async {
      final card = find.ancestor(
          of: find.text(customer), matching: find.byType(Card)).first;
      await tester.tap(
          find.descendant(of: card, matching: find.byIcon(Icons.more_vert)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Süreyi değiştir'));
      await tester.pumpAndSettle();
    }

    testWidgets('saves the picked duration', (tester) async {
      final repo = _FakeAppointmentRepository([appt('x', 10)]);
      await tester.pumpWidget(_wrap(repo));
      await tester.pumpAndSettle();

      await openChangeDuration(tester, 'Müşteri x');
      await tester.tap(find.text('2 sa'));
      await tester.pumpAndSettle();

      expect(repo.durationUpdates, [('x', 120)]);
      expectNoOverflow(tester);
    });

    testWidgets('warns when the new duration runs into the next appointment',
        (tester) async {
      final repo = _FakeAppointmentRepository([appt('x', 10), appt('y', 12)]);
      await tester.pumpWidget(_wrap(repo));
      await tester.pumpAndSettle();

      await openChangeDuration(tester, 'Müşteri x');
      await tester.tap(find.text('3 sa'));
      await tester.pumpAndSettle();

      expect(find.text('Saat çakışıyor'), findsOneWidget);
      await tester.tap(find.text('İptal'));
      await tester.pumpAndSettle();
      expect(repo.durationUpdates, isEmpty);
    });
  });

  group('editing a saved appointment', () {
    final now = DateTime.now();
    final saved = AppointmentModel(
      id: 'x',
      customerId: 'c1',
      appointmentDate: DateTime(now.year, now.month, now.day, 15, 30),
      durationMinutes: 120,
      status: 'confirmed',
      price: 4000,
      notes: 'Ön kol',
      photoPath: 'appointments/p.jpg',
      customer: const CustomerModel(id: 'c1', name: 'Ayşe Nur Karaahmetoğlu'),
    );

    Future<void> openEdit(WidgetTester tester) async {
      await tester.tap(find.byIcon(Icons.more_vert).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Randevuyu düzenle'));
      await tester.pumpAndSettle();
    }

    testWidgets('opens prefilled', (tester) async {
      await tester.pumpWidget(_wrap(_FakeAppointmentRepository([saved])));
      await tester.pumpAndSettle();
      await openEdit(tester);

      expectNoOverflow(tester);
      expect(find.text('Randevuyu düzenle'), findsWidgets);
      expect(_priceText(tester), '4000');
      expect(find.text('2 sa'), findsOneWidget);
      expect(find.text('15:30'), findsWidgets);
      // The photo is changed from the card menu, not here.
      expect(find.byIcon(Icons.add_a_photo_outlined), findsNothing);
    });

    testWidgets('saves edits and keeps id, status and photo', (tester) async {
      final repo = _FakeAppointmentRepository([saved]);
      await tester.pumpWidget(_wrap(repo));
      await tester.pumpAndSettle();
      await openEdit(tester);

      // Clearing the price must clear it, not leave the old 4000.
      await tester.enterText(_priceField(), '');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(ElevatedButton).last);
      await tester.tap(find.byType(ElevatedButton).last);
      await tester.pumpAndSettle();

      final u = repo.updates.single;
      expect(u.id, 'x');
      expect(u.status, 'confirmed');
      expect(u.photoPath, 'appointments/p.jpg');
      expect(u.price, isNull);
      expect(u.durationMinutes, 120);
      expect(u.appointmentDate, saved.appointmentDate);
    });
  });
}
