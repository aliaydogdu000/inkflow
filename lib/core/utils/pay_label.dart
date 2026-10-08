import 'package:intl/intl.dart';

import '../../data/models/artist_model.dart';
import '../../l10n/app_localizations.dart';

/// "%60", "Sabit ₺20.000", "Sabit ₺20.000 + %20" — how an artist is paid,
/// short enough for a pill. [money] should format without decimals.
String payLabel(ArtistModel artist, AppLocalizations l10n, NumberFormat money) {
  final rate = artist.commissionRate.toStringAsFixed(0);
  final salary = money.format(artist.monthlySalary ?? 0);
  switch (artist.payType) {
    case PayType.commission:
      return l10n.payLabelCommission(rate);
    case PayType.fixed:
      return l10n.payLabelFixed(salary);
    case PayType.fixedPlusCommission:
      return l10n.payLabelFixedPlus(salary, rate);
  }
}
