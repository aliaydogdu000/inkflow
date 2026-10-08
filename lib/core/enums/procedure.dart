import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// What kind of work an appointment (or a catalogue service) is. The
/// `dbValue` strings are what the `procedure` check constraints accept.
enum Procedure {
  tattoo('tattoo', Icons.brush_outlined),
  piercing('piercing', Icons.radio_button_unchecked),
  removal('removal', Icons.flare_outlined);

  const Procedure(this.dbValue, this.icon);

  final String dbValue;
  final IconData icon;

  static Procedure fromDbValue(String? value) =>
      values.firstWhere((p) => p.dbValue == value, orElse: () => tattoo);
}

extension ProcedureL10n on Procedure {
  String localize(AppLocalizations l10n) => switch (this) {
        Procedure.tattoo => l10n.procedureTattoo,
        Procedure.piercing => l10n.procedurePiercing,
        Procedure.removal => l10n.procedureRemoval,
      };
}
