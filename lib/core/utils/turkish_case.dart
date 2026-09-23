/// Case conversion that survives the Turkish dotted/dotless i.
///
/// Dart's [String.toUpperCase] applies the Unicode *default* mapping, which
/// is wrong in Turkish: it turns `i` into `I` where Turkish wants `İ`, and it
/// has no idea that `ı` is the letter that uppercases to `I`. Before this
/// existed the settings screen rendered `Dil` as **DIL** and `Abonelik` as
/// **ABONELIK** — a misspelling any Turkish speaker reads immediately.
///
/// Turkish is the app's first market, so this is not an edge case.
library;

import 'package:flutter/widgets.dart';

/// Languages that use the dotted/dotless i pair.
const _dottedILocales = {'tr', 'az'};

/// Uppercases [value] the way [locale] expects.
///
/// `i` becomes `İ` and `ı` becomes `I` in Turkish and Azerbaijani; every
/// other language keeps Dart's default behaviour.
String toUpperCaseForLocale(String value, Locale locale) {
  if (!_dottedILocales.contains(locale.languageCode)) {
    return value.toUpperCase();
  }
  // Rewrite the two special letters first, then let Dart handle the rest —
  // `İ` and `I` are already uppercase, so the second pass leaves them alone.
  return value.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();
}

/// Normalises [value] for case-insensitive substring search.
///
/// `'Işık'.toLowerCase()` is `'işık'` — the leading dotless `I` picks up a
/// dot — so a studio owner searching for their client *Işık* by typing
/// `ışık` used to find nothing. Folding every i-shaped letter onto plain `i`
/// makes the search match whichever of the four the person happens to type.
///
/// Locale-independent on purpose: `ı` is not a letter of any other language
/// the app ships, so folding it costs nothing elsewhere, and a studio in
/// Berlin may still have Turkish clients.
String foldForSearch(String value) => value.toLowerCase().replaceAll('ı', 'i');

/// The Turkish alphabet, with the three Latin letters Turkish does not use
/// (`q`, `w`, `x`) inserted where a Turkish dictionary puts them for foreign
/// words.
const _turkishAlphabet = 'abcçdefgğhıijklmnoöpqrsştuüvwxyz';

final Map<int, int> _turkishRank = {
  for (var i = 0; i < _turkishAlphabet.length; i++)
    _turkishAlphabet.codeUnitAt(i): 0x10000 + i,
};

/// Lowercases [value] with Turkish rules, so `I` becomes `ı` rather than `i`.
String _turkishLower(String value) =>
    value.replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase();

/// Compares two display names for sorting, honouring [locale]'s alphabet.
///
/// Dart compares strings by code unit, which puts every Turkish letter with a
/// diacritic after `z`: a customer list sorted A–Z ended with Çağla, Ömer,
/// Şule and Ülkü in a block at the bottom instead of in their proper places.
///
/// Only Turkish gets the special treatment; everything else keeps the plain
/// case-insensitive comparison. Letters outside the table (accented letters
/// of other languages, digits, punctuation) fall back to their code unit and
/// therefore sort before all letters — good enough for a name list, and
/// deliberately not a full Unicode collator.
int compareNamesForLocale(String a, String b, Locale locale) {
  if (locale.languageCode != 'tr') {
    return a.toLowerCase().compareTo(b.toLowerCase());
  }

  final left = _turkishLower(a);
  final right = _turkishLower(b);
  final shared = left.length < right.length ? left.length : right.length;

  for (var i = 0; i < shared; i++) {
    final l = left.codeUnitAt(i);
    final r = right.codeUnitAt(i);
    if (l == r) continue;
    final lRank = _turkishRank[l] ?? l;
    final rRank = _turkishRank[r] ?? r;
    if (lRank != rRank) return lRank.compareTo(rRank);
  }
  return left.length.compareTo(right.length);
}
