// The add-appointment form warns when the artist is already booked. The rule
// lives on the model so it can be tested without a calendar.

import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/data/models/appointment_model.dart';

AppointmentModel _appt(
  int hour, {
  int minute = 0,
  int? duration,
  String? artist = 'a1',
  String status = 'confirmed',
  String? id,
}) =>
    AppointmentModel(
      id: id,
      customerId: 'c1',
      artistId: artist,
      appointmentDate: DateTime(2026, 10, 8, hour, minute),
      durationMinutes: duration,
      status: status,
    );

void main() {
  test('end date follows the duration', () {
    expect(_appt(14, duration: 150).endDate, DateTime(2026, 10, 8, 16, 30));
    expect(_appt(14).endDate, isNull);
  });

  test('overlapping ranges for the same artist conflict', () {
    expect(_appt(14, duration: 120).overlaps(_appt(15, duration: 60)), isTrue);
    expect(_appt(15).overlaps(_appt(14, duration: 120)), isTrue);
  });

  test('back-to-back appointments do not conflict', () {
    expect(_appt(14, duration: 120).overlaps(_appt(16, duration: 60)), isFalse);
    expect(_appt(16).overlaps(_appt(14, duration: 120)), isFalse);
  });

  test('an unknown duration counts as one hour', () {
    expect(_appt(14).overlaps(_appt(14, minute: 30)), isTrue);
    expect(_appt(14).overlaps(_appt(15)), isFalse);
  });

  test('different artists, or no artist, never conflict', () {
    expect(_appt(14).overlaps(_appt(14, artist: 'a2')), isFalse);
    expect(_appt(14, artist: null).overlaps(_appt(14, artist: null)), isFalse);
  });

  test('cancelled and no-show appointments free the slot', () {
    expect(_appt(14).overlaps(_appt(14, status: 'cancelled')), isFalse);
    expect(_appt(14, status: 'no_show').overlaps(_appt(14)), isFalse);
  });

  test('an appointment does not conflict with itself', () {
    expect(_appt(14, id: 'x').overlaps(_appt(14, id: 'x')), isFalse);
  });

  test('duration round-trips through JSON and is omitted when unset', () {
    final json = _appt(14, duration: 90).toJson();
    expect(json['duration_minutes'], 90);
    expect(_appt(14).toJson().containsKey('duration_minutes'), isFalse);
    expect(
      AppointmentModel.fromJson({
        'customer_id': 'c1',
        'appointment_date': '2026-10-08T11:00:00Z',
        'duration_minutes': 45,
      }).durationMinutes,
      45,
    );
  });
}
