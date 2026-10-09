// CSV exports for the accountant. What matters is that Excel opens them as
// columns with readable Turkish letters and amounts it can sum.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/core/enums/expense_category.dart';
import 'package:inkflow/data/models/artist_model.dart';
import 'package:inkflow/data/models/expense_model.dart';
import 'package:inkflow/data/models/payment_model.dart';
import 'package:inkflow/data/models/payout_model.dart';
import 'package:inkflow/features/finance/export/finance_csv.dart';
import 'package:inkflow/l10n/app_localizations.dart';

void main() {
  late AppLocalizations tr;
  late AppLocalizations en;

  setUpAll(() async {
    tr = await AppLocalizations.delegate.load(const Locale('tr'));
    en = await AppLocalizations.delegate.load(const Locale('en'));
  });

  List<String> lines(String csv) {
    expect(csv.startsWith(FinanceCsv.bom), isTrue, reason: 'Excel needs the BOM');
    return csv.substring(1).split('\r\n');
  }

  test('Turkish: semicolons, decimal comma, oldest first', () {
    final csv = FinanceCsv(tr, CsvDialect.turkish).payments([
      PaymentModel(
        amount: 500.5,
        customerId: 'c2',
        paymentType: 'deposit',
        paymentMethod: 'bank_transfer',
        paymentDate: DateTime(2026, 10, 9, 15),
      ),
      PaymentModel(
        amount: 1500,
        customerId: 'c1',
        paymentMethod: 'credit_card',
        paymentDate: DateTime(2026, 10, 2, 11),
      ),
    ], {'c1': 'Ayşe Öztürk', 'c2': 'Çağrı Işık'});

    expect(lines(csv), [
      'Tarih;Müşteri;Miktar;Ödeme Türü;Ödeme Yöntemi;Ürün',
      '2026-10-02;Ayşe Öztürk;1500,00;Tam Ödeme;Kredi Kartı;',
      '2026-10-09;Çağrı Işık;500,50;Kaparo;Havale / EFT;',
    ]);
  });

  test('English: commas and decimal point', () {
    final csv = FinanceCsv(en, CsvDialect.english).expenses([
      ExpenseModel(
        category: ExpenseCategory.rent,
        amount: 25000,
        expenseDate: DateTime(2026, 10, 1),
      ),
    ]);
    expect(lines(csv).last, '2026-10-01,Rent,25000.00,');
  });

  test('quotes a field that contains the separator, a quote or a newline', () {
    final csv = FinanceCsv(tr, CsvDialect.turkish).expenses([
      ExpenseModel(
        category: ExpenseCategory.supplies,
        amount: 120,
        description: 'Kartuş; 3RL "Cheyenne"\nikinci satır',
        expenseDate: DateTime(2026, 10, 3),
      ),
    ]);
    expect(csv.substring(1).split('\r\n').skip(1).join('\r\n'),
        '2026-10-03;Malzeme;120,00;"Kartuş; 3RL ""Cheyenne""\nikinci satır"');
  });

  test('payouts list each artist with their figures', () {
    final csv = FinanceCsv(tr, CsvDialect.turkish).payouts(
      const [
        ArtistEarnings(
            artistId: 'a1',
            collected: 10000,
            earned: 7000,
            paid: 2000,
            balance: 5000,
            salary: 5000),
      ],
      const [ArtistModel(id: 'a1', name: 'Selin Koç', commissionRate: 20)],
    );
    expect(lines(csv), [
      'Sanatçı;Komisyon %;Tahsilat;Sabit;Hakediş;Ödenen;Bekleyen',
      'Selin Koç;20;10000,00;5000,00;7000,00;2000,00;5000,00',
    ]);
  });

  test('a branch column only once a row has a branch', () {
    final names = {'l1': 'Kadıköy'};
    final csv = FinanceCsv(tr, CsvDialect.turkish);

    final plain = lines(csv.payments(
        [PaymentModel(amount: 100, paymentDate: DateTime(2026, 10, 1))], const {},
        locationNames: names));
    expect(plain.first.split(';'), isNot(contains('Şube')));

    final payments = lines(csv.payments([
      PaymentModel(amount: 100, paymentDate: DateTime(2026, 10, 1), locationId: 'l1'),
      PaymentModel(amount: 50, paymentDate: DateTime(2026, 10, 2)),
    ], const {}, locationNames: names));
    expect(payments.first.split(';').last, 'Şube');
    expect(payments[1].split(';').last, 'Kadıköy');
    expect(payments[2].split(';').last, '');

    final expenses = lines(csv.expenses([
      ExpenseModel(
          category: ExpenseCategory.rent,
          amount: 3000,
          expenseDate: DateTime(2026, 10, 1),
          locationId: 'l1'),
      ExpenseModel(
          category: ExpenseCategory.rent, amount: 900, expenseDate: DateTime(2026, 10, 2)),
    ], locationNames: names));
    expect(expenses[1].split(';').last, 'Kadıköy');
    // No branch on an expense means shared, and the file says so.
    expect(expenses[2].split(';').last, 'Ortak (tüm şubeler)');
  });
}
