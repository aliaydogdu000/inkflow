import '../../l10n/app_localizations.dart';

/// Expense categories a tattoo studio actually uses.
///
/// The `dbValue` strings are what the `expenses_category_check` constraint
/// accepts — changing one here without a migration will start failing inserts.
enum ExpenseCategory {
  rent('rent'),
  supplies('supplies'),
  equipment('equipment'),
  salary('salary'),
  utilities('utilities'),
  marketing('marketing'),
  other('other');

  const ExpenseCategory(this.dbValue);

  final String dbValue;

  static ExpenseCategory fromDbValue(String? value) => values.firstWhere(
        (c) => c.dbValue == value,
        orElse: () => ExpenseCategory.other,
      );
}

extension ExpenseCategoryL10n on ExpenseCategory {
  String localize(AppLocalizations l10n) {
    switch (this) {
      case ExpenseCategory.rent:
        return l10n.expenseCategoryRent;
      case ExpenseCategory.supplies:
        return l10n.expenseCategorySupplies;
      case ExpenseCategory.equipment:
        return l10n.expenseCategoryEquipment;
      case ExpenseCategory.salary:
        return l10n.expenseCategorySalary;
      case ExpenseCategory.utilities:
        return l10n.expenseCategoryUtilities;
      case ExpenseCategory.marketing:
        return l10n.expenseCategoryMarketing;
      case ExpenseCategory.other:
        return l10n.expenseCategoryOther;
    }
  }
}
