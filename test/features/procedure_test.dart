// Piercing and tattoo removal: stored as the appointment's procedure with
// procedure-specific details, summarised on the card, and choosing which
// consent templates are offered.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/core/enums/procedure.dart';
import 'package:inkflow/data/models/appointment_model.dart';
import 'package:inkflow/data/models/service_model.dart';
import 'package:inkflow/features/appointments/views/calendar_screen.dart';
import 'package:inkflow/features/consent_forms/templates/form_templates.dart';
import 'package:inkflow/l10n/app_localizations.dart';

AppointmentModel _a(Procedure p, Map<String, dynamic> d) => AppointmentModel(
      customerId: 'c',
      appointmentDate: DateTime(2026, 10, 9, 12),
      procedure: p,
      procedureDetails: d,
    );

void main() {
  late AppLocalizations l10n;
  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('tr'));
  });

  test('procedure and details round-trip; unknown reads as tattoo', () {
    final json = _a(Procedure.removal, {'session': 3, 'total_sessions': 8}).toJson();
    expect(json['procedure'], 'removal');
    expect(json['procedure_details'], {'session': 3, 'total_sessions': 8});
    final back = AppointmentModel.fromJson({
      'customer_id': 'c',
      'appointment_date': '2026-10-09T09:00:00Z',
      'procedure': 'piercing',
      'procedure_details': {'placement': 'Heliks'},
    });
    expect(back.procedure, Procedure.piercing);
    expect(back.procedureDetails['placement'], 'Heliks');
    expect(Procedure.fromDbValue('henna'), Procedure.tattoo);
    expect(ServiceModel.fromJson({'name': 'x', 'procedure': 'piercing'}).procedure,
        Procedure.piercing);
  });

  test('card summary', () {
    expect(procedureSummary(_a(Procedure.tattoo, const {}), l10n), isNull);
    expect(procedureSummary(_a(Procedure.piercing, {'placement': 'Heliks'}), l10n),
        'Piercing · Heliks');
    expect(procedureSummary(_a(Procedure.piercing, const {}), l10n), 'Piercing');
    expect(
        procedureSummary(_a(Procedure.removal, {'session': 3, 'total_sessions': 8}), l10n),
        'Dövme silme · 3/8. seans');
    expect(procedureSummary(_a(Procedure.removal, {'session': 2}), l10n),
        'Dövme silme · 2. seans');
  });

  test('consent templates follow the procedure', () {
    List<ConsentFormType> types(Procedure p) =>
        FormTemplate.forProcedure(p).map((t) => t.type).toList();
    expect(types(Procedure.tattoo), contains(ConsentFormType.aftercare));
    expect(types(Procedure.tattoo), isNot(contains(ConsentFormType.piercing)));
    expect(types(Procedure.piercing),
        containsAll([ConsentFormType.intake, ConsentFormType.guardian, ConsentFormType.piercing]));
    expect(types(Procedure.removal), contains(ConsentFormType.removal));
    expect(types(Procedure.removal), isNot(contains(ConsentFormType.guardian)));
  });
}
