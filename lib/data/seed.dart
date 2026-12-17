import '../core/format.dart';
import '../logic/finance.dart';
import '../models/models.dart';
import 'catalog.dart';

const kMonthlyBudget = 1000000;
const kCurrentIncome = 980000;
const kCurrentExpense = 735000;
const kPreviousIncome = 875000;
const kPreviousExpense = 656250;
const kExpectedBalance = 1245000;

AppData buildSeed({
  required String name,
  required String email,
  required DateTime now,
}) {
  final today = dateOnly(now);
  final transactions = <MoneyTx>[
    ..._olderMonths(today),
    ..._previousMonth(today),
    ..._currentMonth(today),
  ];
  final goals = _goals(today);
  final bills = _bills(today);
  return AppData(
    schema: 1,
    profile: Profile(name: name, email: email, onboarded: true),
    settings: Settings.defaults,
    session: Session.fresh,
    accounts: defaultAccounts,
    categories: defaultCategories,
    transactions: transactions,
    goals: goals,
    bills: bills,
  );
}

List<MoneyTx> _currentMonth(DateTime today) {
  MoneyTx expense(String id, int amount, String category, int daysAgo, int sequence) {
    return MoneyTx(
      id: id,
      type: TransactionType.expense,
      amount: amount,
      categoryId: category,
      accountId: 'mpesa',
      date: _withinMonth(today, daysAgo),
      note: '',
      sequence: sequence,
      sample: true,
    );
  }

  return [
    MoneyTx(
      id: 'seed-salary-current',
      type: TransactionType.income,
      amount: kCurrentIncome,
      categoryId: 'salary',
      accountId: 'mpesa',
      date: today,
      note: 'Salary',
      sequence: 100,
      sample: true,
    ),
    expense('seed-food-today', 45000, 'food', 0, 101),
    expense('seed-transport-today', 20000, 'transport', 0, 102),
    expense('seed-shopping-today', 60000, 'shopping', 0, 103),
    expense('seed-groceries', 120000, 'food', 3, 104),
    expense('seed-dinner', 70000, 'food', 6, 105),
    expense('seed-bus', 112000, 'transport', 4, 106),
    expense('seed-market', 43000, 'shopping', 8, 107),
    expense('seed-electricity', 35000, 'electricity', 5, 108),
    expense('seed-internet', 25000, 'internet', 7, 109),
    expense('seed-water', 14000, 'utilities', 9, 110),
    expense('seed-fun', 59000, 'entertainment', 10, 111),
    expense('seed-household', 132000, 'other', 11, 112),
  ];
}

List<MoneyTx> _previousMonth(DateTime today) {
  final month = DateTime(today.year, today.month - 1, 15);
  final expenses = <(String, String, int)>[
    ('food', 'food', 200000),
    ('transport', 'transport', 110000),
    ('shopping', 'shopping', 90000),
    ('utilities', 'utilities', 66250),
    ('entertainment', 'entertainment', 50000),
    ('other', 'other', 140000),
  ];
  return [
    MoneyTx(
      id: 'seed-salary-prev',
      type: TransactionType.income,
      amount: kPreviousIncome,
      categoryId: 'salary',
      accountId: 'mpesa',
      date: month,
      note: 'Salary',
      sequence: 80,
      sample: true,
    ),
    for (var i = 0; i < expenses.length; i++)
      MoneyTx(
        id: 'seed-prev-${expenses[i].$1}',
        type: TransactionType.expense,
        amount: expenses[i].$3,
        categoryId: expenses[i].$2,
        accountId: 'mpesa',
        date: month,
        note: '',
        sequence: 81 + i,
        sample: true,
      ),
  ];
}

List<MoneyTx> _olderMonths(DateTime today) {
  const months = <(int, int, int)>[
    (-5, 600000, 400000),
    (-4, 700000, 500000),
    (-3, 650000, 450000),
    (-2, 900000, 718750),
  ];
  final transactions = <MoneyTx>[];
  var sequence = 1;
  for (final month in months) {
    final date = DateTime(today.year, today.month + month.$1, 10);
    transactions.add(
      MoneyTx(
        id: 'seed-salary-${month.$1}',
        type: TransactionType.income,
        amount: month.$2,
        categoryId: 'salary',
        accountId: 'mpesa',
        date: date,
        note: 'Salary',
        sequence: sequence,
        sample: true,
      ),
    );
    sequence += 1;
    final parts = allocate(month.$3, expenseSplitWeights);
    for (var i = 0; i < parts.length; i++) {
      if (parts[i] == 0) continue;
      transactions.add(
        MoneyTx(
          id: 'seed-exp-${month.$1}-$i',
          type: TransactionType.expense,
          amount: parts[i],
          categoryId: expenseSplitCategories[i],
          accountId: 'mpesa',
          date: date,
          note: '',
          sequence: sequence,
          sample: true,
        ),
      );
      sequence += 1;
    }
  }
  return transactions;
}

List<SavingsGoal> _goals(DateTime today) {
  DateTime future(int year, int month, int day) {
    var date = DateTime(year, month, day);
    final start = dateOnly(today);
    while (date.isBefore(start)) {
      date = DateTime(date.year + 1, date.month, date.day);
    }
    return date;
  }

  final year = today.year;
  return [
    SavingsGoal(
      id: 'seed-emergency',
      name: 'Emergency Fund',
      targetAmount: 1000000,
      savedAmount: 500000,
      targetDate: future(year, 12, 31),
      iconKey: 'piggy',
      color: 0xFFF43F5E,
      sample: true,
    ),
    SavingsGoal(
      id: 'seed-school',
      name: 'School Fees',
      targetAmount: 800000,
      savedAmount: 300000,
      targetDate: future(year + (today.month > 1 ? 1 : 0), 1, 31),
      iconKey: 'education',
      color: 0xFF2563EB,
      sample: true,
    ),
    SavingsGoal(
      id: 'seed-phone',
      name: 'New Phone',
      targetAmount: 600000,
      savedAmount: 150000,
      targetDate: future(year, 6, 30),
      iconKey: 'phone',
      color: 0xFF0EA5E9,
      sample: true,
    ),
    SavingsGoal(
      id: 'seed-travel',
      name: 'Travel',
      targetAmount: 1000000,
      savedAmount: 200000,
      targetDate: future(year + 1, 12, 31),
      iconKey: 'travel',
      color: 0xFF7C3AED,
      sample: true,
    ),
  ];
}

List<BillReminder> _bills(DateTime today) {
  return [
    BillReminder(
      id: 'seed-rent',
      name: 'Rent',
      amount: 150000,
      dueDate: nextMonthlyDate(DateTime(today.year, today.month, 28), today),
      categoryId: 'rent',
      accountId: 'mpesa',
      iconKey: 'rent',
      color: 0xFFF43F5E,
      recurringMonthly: true,
      sample: true,
    ),
    BillReminder(
      id: 'seed-loan',
      name: 'M-Pesa Loan',
      amount: 100000,
      dueDate: nextMonthlyDate(DateTime(today.year, today.month, 5), today),
      categoryId: 'other',
      accountId: 'mpesa',
      iconKey: 'loan',
      color: 0xFF7C3AED,
      recurringMonthly: true,
      sample: true,
    ),
    BillReminder(
      id: 'seed-dstv',
      name: 'DSTV Subscription',
      amount: 45000,
      dueDate: nextMonthlyDate(DateTime(today.year, today.month, 10), today),
      categoryId: 'entertainment',
      accountId: 'mpesa',
      iconKey: 'tv',
      color: 0xFF2563EB,
      recurringMonthly: true,
      sample: true,
    ),
    BillReminder(
      id: 'seed-bill-internet',
      name: 'Internet',
      amount: 25000,
      dueDate: nextMonthlyDate(DateTime(today.year, today.month, 15), today),
      categoryId: 'internet',
      accountId: 'mpesa',
      iconKey: 'internet',
      color: 0xFFF59E0B,
      recurringMonthly: true,
      sample: true,
    ),
    BillReminder(
      id: 'seed-bill-power',
      name: 'Electricity',
      amount: 35000,
      dueDate: nextMonthlyDate(DateTime(today.year, today.month, 20), today),
      categoryId: 'electricity',
      accountId: 'mpesa',
      iconKey: 'electricity',
      color: 0xFF06B6D4,
      recurringMonthly: true,
      sample: true,
    ),
  ];
}

DateTime _withinMonth(DateTime today, int daysAgo) {
  final monthStart = DateTime(today.year, today.month);
  final candidate = today.subtract(Duration(days: daysAgo));
  if (candidate.isBefore(monthStart)) return today;
  return dateOnly(candidate);
}
