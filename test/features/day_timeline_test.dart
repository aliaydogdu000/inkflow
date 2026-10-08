// Day timeline: lanes for overlapping appointments, and the grid itself.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/data/models/appointment_model.dart';
import 'package:inkflow/data/models/customer_model.dart';
import 'package:inkflow/features/appointments/views/day_timeline.dart';

import '../helpers/test_harness.dart';

AppointmentModel _a(String id, int h, {int m = 0, int? duration, String status = 'confirmed'}) =>
    AppointmentModel(
      id: id,
      customerId: 'c',
      appointmentDate: DateTime(2026, 10, 9, h, m),
      durationMinutes: duration,
      status: status,
      customer: CustomerModel(id: 'c', name: 'Müşteri $id'),
    );

Map<String, (int, int)> _lanes(List<TimelineSlot> slots) =>
    {for (final s in slots) s.appointment.id!: (s.lane, s.laneCount)};

void main() {
  test('separate appointments each take the full width', () {
    expect(_lanes(layoutDay([_a('x', 10), _a('y', 12)])),
        {'x': (0, 1), 'y': (0, 1)});
  });

  test('back-to-back is not an overlap', () {
    expect(_lanes(layoutDay([_a('x', 10, duration: 120), _a('y', 12)])),
        {'x': (0, 1), 'y': (0, 1)});
  });

  test('overlaps split into lanes; a free lane is reused', () {
    // x 10-13, y 11-12, z 12-13 → y and z share the second lane.
    final lanes = _lanes(layoutDay([
      _a('x', 10, duration: 180),
      _a('y', 11),
      _a('z', 12),
    ]));
    expect(lanes, {'x': (0, 2), 'y': (1, 2), 'z': (1, 2)});
  });

  test('three at once make three lanes, then the next group starts fresh', () {
    final lanes = _lanes(layoutDay([
      _a('a', 14),
      _a('b', 14, m: 15),
      _a('c', 14, m: 30),
      _a('d', 16),
    ]));
    expect(lanes['a'], (0, 3));
    expect(lanes['c'], (2, 3));
    expect(lanes['d'], (0, 1));
  });

  testWidgets('renders blocks and opens one on tap', (tester) async {
    AppointmentModel? tapped;
    await tester.pumpWidget(wrapWithApp(Scaffold(
      body: DayTimeline(
        day: DateTime(2026, 10, 9),
        appointments: [_a('x', 10, duration: 150), _a('y', 11), _a('z', 20, m: 30, status: 'cancelled')],
        titleFor: (a) => a.customer!.name,
        onTap: (a) => tapped = a,
      ),
    )));
    await tester.pumpAndSettle();
    expectNoOverflow(tester);

    expect(find.text('Müşteri x'), findsOneWidget);
    expect(find.text('10:00–12:30'), findsOneWidget);
    await tester.tap(find.text('Müşteri y'));
    expect(tapped?.id, 'y');
  });

  testWidgets('fits a narrow phone with three overlapping blocks', (tester) async {
    tester.view.physicalSize = const Size(320 * 3, 568 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(wrapWithApp(Scaffold(
      body: DayTimeline(
        day: DateTime(2026, 10, 9),
        appointments: [_a('a', 14, duration: 30), _a('b', 14), _a('c', 14, m: 10)],
        titleFor: (a) => 'Ayşe Nur Karaahmetoğlu',
        onTap: (_) {},
      ),
    )));
    await tester.pumpAndSettle();
    expectNoOverflow(tester);
  });
}
