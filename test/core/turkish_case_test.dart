// Turkish is the app's first market and it is the one language where Dart's
// built-in case conversion is simply wrong. These are the exact cases that
// were visibly broken in the app before lib/core/utils/turkish_case.dart.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/core/utils/turkish_case.dart';

const _tr = Locale('tr');
const _en = Locale('en');

void main() {
  group('toUpperCaseForLocale', () {
    test('keeps the dot on Turkish i', () {
      // These two are the settings screen's section headers; they read as
      // "DIL" and "ABONELIK" with a plain toUpperCase().
      expect(toUpperCaseForLocale('Dil', _tr), 'DİL');
      expect(toUpperCaseForLocale('Abonelik', _tr), 'ABONELİK');
      expect(toUpperCaseForLocale('İbrahim', _tr), 'İBRAHİM');
    });

    test('keeps dotless ı dotless', () {
      expect(toUpperCaseForLocale('Işık', _tr), 'IŞIK');
      expect(toUpperCaseForLocale('ışık', _tr), 'IŞIK');
    });

    test('leaves other locales on the Unicode default', () {
      expect(toUpperCaseForLocale('Dil', _en), 'DIL');
      expect(toUpperCaseForLocale('title', _en), 'TITLE');
    });

    test('is a no-op on text with no i in it', () {
      expect(toUpperCaseForLocale('Görünüm', _tr), 'GÖRÜNÜM');
      expect(toUpperCaseForLocale('Stüdyo', _tr), 'STÜDYO');
    });
  });

  group('foldForSearch', () {
    test('matches a name however the searcher types the i', () {
      // 'Işık'.toLowerCase() is 'işık', so the old search missed this one.
      expect(foldForSearch('Işık').contains(foldForSearch('ışık')), isTrue);
      expect(foldForSearch('Işık').contains(foldForSearch('isik')), isFalse,
          reason: 'ş is a different letter and must still not match s');
      expect(foldForSearch('İrem').contains(foldForSearch('irem')), isTrue);
      expect(foldForSearch('İrem').contains(foldForSearch('ırem')), isTrue);
      expect(foldForSearch('Irmak').contains(foldForSearch('ırmak')), isTrue);
    });

    test('still behaves for plain ASCII', () {
      expect(foldForSearch('Intenze Ink').contains(foldForSearch('INTENZE')),
          isTrue);
      expect(foldForSearch('Eternal').contains(foldForSearch('nal')), isTrue);
      expect(foldForSearch('Eternal').contains(foldForSearch('xyz')), isFalse);
    });
  });

  group('compareNamesForLocale', () {
    List<String> sorted(List<String> names, Locale locale) {
      final list = List.of(names)
        ..sort((a, b) => compareNamesForLocale(a, b, locale));
      return list;
    }

    test('puts Turkish letters in their Turkish places', () {
      // Code-unit order pushes every diacritic past z, so this list used to
      // come back as Ahmet, Zeynep, Çağla, Ömer, Şule, Ülkü.
      expect(
        sorted(['Zeynep', 'Çağla', 'Ahmet', 'Ülkü', 'Ömer', 'Şule'], _tr),
        ['Ahmet', 'Çağla', 'Ömer', 'Şule', 'Ülkü', 'Zeynep'],
      );
    });

    test('orders ı before i, as the alphabet does', () {
      expect(sorted(['İrem', 'Irmak'], _tr), ['Irmak', 'İrem']);
    });

    test('is case insensitive', () {
      expect(sorted(['çağla', 'Ahmet'], _tr), ['Ahmet', 'çağla']);
    });

    test('sorts a prefix before the longer name', () {
      expect(sorted(['Aliye', 'Ali'], _tr), ['Ali', 'Aliye']);
    });

    test('leaves other locales on the plain comparison', () {
      expect(sorted(['banana', 'Apple'], _en), ['Apple', 'banana']);
    });
  });
}
