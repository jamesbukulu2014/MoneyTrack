import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneytrack/data/seed.dart';
import 'package:moneytrack/logic/finance.dart';
import 'package:moneytrack/models/models.dart';
import 'package:moneytrack/services/backup_service.dart';

void main() {
  final now = DateTime(2026, 12, 17);
  final data = buildSeed(name: 'Amina Juma', email: 'amina@example.com', now: now);

  test('seed balance, income, expenses, and budget match the books', () {
    final month = monthRange(now);
    final previous = monthRange(DateTime(2026, 11, 1));
    final income = sumTransactions(data.transactions, type: TransactionType.income, range: month);
    final expenses = sumTransactions(data.transactions, type: TransactionType.expense, range: month);
    final previousIncome = sumTransactions(
      data.transactions,
      type: TransactionType.income,
      range: previous,
    );
    final previousNet = sumTransactions(data.transactions, type: TransactionType.income, range: previous) -
        sumTransactions(data.transactions, type: TransactionType.expense, range: previous);

    expect(totalBalance(data), kExpectedBalance);
    expect(income, kCurrentIncome);
    expect(expenses, kCurrentExpense);
    expect(previousIncome, kPreviousIncome);
    expect(percentChange(income, previousIncome), 12);
    expect(percentChange(income - expenses, previousNet), 12);
    expect(budgetUsedPercent(expenses, kMonthlyBudget), 74);
    expect(kMonthlyBudget - expenses, 265000);
  });

  test('this month category totals match the budget chart', () {
    final slices = spendSlices(data, monthRange(now));
    final byName = {for (final slice in slices) slice.name: slice};
    expect(byName['Food & Drinks']!.amount, 235000);
    expect(byName['Transport']!.amount, 132000);
    expect(byName['Shopping']!.amount, 103000);
    expect(byName['Utilities']!.amount, 74000);
    expect(byName['Entertainment']!.amount, 59000);
    expect(byName['Other']!.amount, 132000);
    expect(byName['Food & Drinks']!.percent, 32);
    expect(byName['Transport']!.percent, 18);
    expect(slices.fold<int>(0, (sum, slice) => sum + slice.percent), 100);
  });

  test('an Other expense uses the written name in the transaction list', () {
    final category = data.categories.firstWhere((item) => item.id == 'other');
    final named = MoneyTx(
      id: 'tx-other',
      type: TransactionType.expense,
      amount: 2500,
      categoryId: 'other',
      accountId: 'cash',
      date: DateTime(2026, 12, 18),
      note: 'Wedding contribution',
      sequence: 1,
      sample: false,
    );
    expect(transactionTitle(named, category), 'Wedding contribution');
    expect(transactionTitle(named.copyWith(note: '  '), category), 'Other');
    final income = named.copyWith(
      type: TransactionType.income,
      categoryId: 'other_income',
      note: 'Side work',
    );
    final otherIncome = data.categories.firstWhere((item) => item.id == 'other_income');
    expect(transactionTitle(income, otherIncome), 'Side work');
    expect(data.categories.where((item) => item.kind == CategoryKind.expense).length, greaterThan(20));
    expect(data.categories.where((item) => item.kind == CategoryKind.income).length, greaterThan(15));
  });

  test('today spending, goals, and upcoming bills are ready to show', () {
    final today = data.transactions.where(
      (tx) => tx.type == TransactionType.expense && tx.date == DateTime(2026, 12, 17),
    );
    expect(today.fold<int>(0, (sum, tx) => sum + tx.amount), 125000);
    expect(data.goals.map((goal) => goal.percent), [50, 38, 25, 20]);
    expect(data.bills.every((bill) => !bill.isOverdue(now)), isTrue);
    expect(data.bills.firstWhere((bill) => bill.name == 'Rent').dueDate, DateTime(2026, 12, 28));
  });

  test('allocate and excel backup round trip keep the books', () {
    expect(allocate(10, [1, 1, 1]).fold<int>(0, (sum, value) => sum + value), 10);
    final tweaked = data.copyWith(
      transactions: [
        data.transactions.first.copyWith(note: 'Tea, "special"'),
        ...data.transactions.skip(1),
      ],
      settings: data.settings.copyWith(currencyCode: 'USD', pinEnabled: true, pinHash: 'secret'),
    );
    final restored = decodeBackup(encodeBackup(tweaked));
    expect(totalBalance(restored), kExpectedBalance);
    expect(restored.profile.name, 'Amina Juma');
    expect(restored.profile.email, 'amina@example.com');
    expect(restored.session.page, AppPage.none);
    expect(restored.settings.currencyCode, 'USD');
    expect(restored.settings.pinEnabled, isFalse);
    expect(restored.settings.pinHash, isNull);
    expect(restored.transactions.first.note, 'Tea, "special"');
    expect(restored.transactions.length, data.transactions.length);
    expect(restored.goals.length, data.goals.length);
    expect(restored.bills.length, data.bills.length);
    expect(restored.accounts.length, data.accounts.length);
  });

  test('excel report follows the selected six-month and one-year span', () {
    for (final months in [6, 12]) {
      final book = Excel.decodeBytes(encodeReport(data, now: now, months: months));
      final summary = _sheetMap(book, 'Summary');
      final period = trailingMonths(now, months);
      final income = sumTransactions(data.transactions, type: TransactionType.income, range: period);
      final expenses = sumTransactions(data.transactions, type: TransactionType.expense, range: period);
      expect(summary['period'], months == 12 ? '1 year' : '6 months');
      expect(summary['currency'], 'TZS');
      expect(int.parse(summary['totalIncome']!), income);
      expect(int.parse(summary['totalExpenses']!), expenses);
      expect(int.parse(summary['netSavings']!), income - expenses);
      expect(_dataRows(book, 'Months'), months);
      final categoryAmounts = _column(book, 'Categories', 'amount');
      final slices = spendSlices(data, period);
      expect(categoryAmounts.fold<int>(0, (sum, value) => sum + int.parse(value)), expenses);
      expect(categoryAmounts.length, slices.length);
      final noted = data.transactions.where((tx) => period.contains(tx.date) && tx.note.contains('"')).length;
      final notes = _column(book, 'Transactions', 'note');
      expect(notes.where((note) => note.contains('"')).length, noted);
    }
  });
}

Map<String, String> _sheetMap(Excel book, String name) {
  final map = <String, String>{};
  for (final row in book[name].rows) {
    if (row.isEmpty) continue;
    final key = row.first?.value?.toString().trim() ?? '';
    if (key.isEmpty || key == 'key') continue;
    map[key] = row.length > 1 ? (row[1]?.value?.toString() ?? '') : '';
  }
  return map;
}

int _dataRows(Excel book, String name) {
  final rows = book[name].rows.where((row) => row.any((cell) => (cell?.value?.toString() ?? '').trim().isNotEmpty));
  return rows.length - 1;
}

List<String> _column(Excel book, String name, String header) {
  Map<String, int>? headers;
  final values = <String>[];
  for (final row in book[name].rows) {
    if (row.every((cell) => (cell?.value?.toString() ?? '').trim().isEmpty)) continue;
    if (headers == null) {
      headers = {
        for (var i = 0; i < row.length; i++)
          if ((row[i]?.value?.toString() ?? '').trim().isNotEmpty) row[i]!.value.toString().trim(): i,
      };
      continue;
    }
    final index = headers[header];
    values.add(index == null || index >= row.length ? '' : (row[index]?.value?.toString() ?? ''));
  }
  return values;
}
