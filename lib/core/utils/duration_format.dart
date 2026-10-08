import '../../l10n/app_localizations.dart';

/// "45 dk", "2 sa", "1 sa 30 dk" — short enough for a calendar card.
String formatDurationShort(int minutes, AppLocalizations l10n) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return l10n.durationMinutesShort(rest);
  if (rest == 0) return l10n.durationHoursShort(hours);
  return l10n.durationHoursMinutesShort(hours, rest);
}
