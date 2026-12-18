import '../models/models.dart';

class DateRange {
  const DateRange(this.start, this.end);

  final DateTime start;
  final DateTime end;

  bool contains(DateTime date) => !date.isBefore(start) && date.isBefore(end);
}

class SpendSlice {
  const SpendSlice({
    required this.name,
    required this.amount,
    required this.color,
    required this.percent,
  });

  final String name;
  final int amount;
  final int color;
  final int percent;
}

class MonthTotals {
  const MonthTotals({
    required this.month,
    required this.income,
    required this.expense,
  });

  final DateTime month;
  final int income;
  final int expense;

  int get net => income - expense;
}

DateRange monthRange(DateTime day) {
  final start = DateTime(day.year, day.month);
  return DateRange(start, DateTime(start.year, start.month + 1));
}

DateRange trailingMonths(DateTime day, int count) {
  final end = DateTime(day.year, day.month + 1);
  final start = DateTime(day.year, day.month - (count - 1));
  return DateRange(start, end);
}

int sumTransactions(
  Iterable<MoneyTx> transactions, {
  TransactionType? type,
  DateRange? range,
  String? categoryId,
  String? accountId,
}) {
  var total = 0;
  for (final tx in transactions) {
    if (type != null && tx.type != type) continue;
    if (range != null && !range.contains(tx.date)) continue;
    if (categoryId != null && tx.categoryId != categoryId) continue;
    if (accountId != null && tx.accountId != accountId) continue;
    total += tx.amount;
  }
  return total;
}

int accountBalance(LedgerAccount account, List<MoneyTx> transactions) {
  var total = account.openingBalance;
  for (final tx in transactions) {
    if (tx.accountId != account.id) continue;
    total += tx.type == TransactionType.income ? tx.amount : -tx.amount;
  }
  return total;
}

int totalBalance(AppData data) {
  var total = 0;
  for (final account in data.accounts) {
    total += accountBalance(account, data.transactions);
  }
  return total;
}

int? percentChange(int current, int previous) {
  if (previous == 0) return null;
  return ((current - previous) / previous * 100).round();
}

int budgetUsedPercent(int spent, int budget) {
  if (budget <= 0) return 0;
  return (spent * 100 / budget).round();
}

List<int> allocate(int total, List<int> weights) {
  if (weights.isEmpty) return [];
  if (total == 0) return List.filled(weights.length, 0);
  final safe = weights.map((weight) => weight < 0 ? 0 : weight).toList();
  final weightSum = safe.fold<int>(0, (sum, weight) => sum + weight);
  if (weightSum == 0) return List.filled(weights.length, 0);
  final floors = <int>[];
  final remainders = <double>[];
  var used = 0;
  for (final weight in safe) {
    final exact = total * weight / weightSum;
    final floorValue = exact.floor();
    floors.add(floorValue);
    remainders.add(exact - floorValue);
    used += floorValue;
  }
  var left = total - used;
  final order = List.generate(safe.length, (index) => index)
    ..sort((a, b) => remainders[b].compareTo(remainders[a]));
  var index = 0;
  while (left > 0) {
    floors[order[index % order.length]] += 1;
    left -= 1;
    index += 1;
  }
  return floors;
}

List<int> roundedPercents(List<int> values) {
  final total = values.fold<int>(0, (sum, value) => sum + value);
  if (values.isEmpty) return [];
  if (total <= 0) return List.filled(values.length, 0);
  final raw = values.map((value) => value * 100 / total).toList();
  final floors = raw.map((value) => value.floor()).toList();
  var left = 100 - floors.fold<int>(0, (sum, value) => sum + value);
  final order = List.generate(values.length, (index) => index)
    ..sort(
      (a, b) => (raw[b] - floors[b]).compareTo(raw[a] - floors[a]),
    );
  var index = 0;
  while (left > 0) {
    floors[order[index % order.length]] += 1;
    left -= 1;
    index += 1;
  }
  return floors;
}

const spendGroupOrder = [
  'Food & Drinks',
  'Transport',
  'Phone',
  'Shopping',
  'Utilities',
  'Home',
  'Entertainment',
  'Rent',
  'Health',
  'Education',
  'Family',
  'Travel',
  'Finance',
  'Other',
];

List<SpendSlice> spendSlices(AppData data, DateRange range) {
  final grouped = <String, _Group>{};
  for (final tx in data.transactions) {
    if (tx.type != TransactionType.expense) continue;
    if (!range.contains(tx.date)) continue;
    final category = data.categoryById(tx.categoryId);
    final name = category?.group ?? 'Other';
    final color = category?.groupColor ?? 0xFF94A3B8;
    final group = grouped.putIfAbsent(name, () => _Group(name, color));
    group.amount += tx.amount;
  }
  final entries = grouped.values.toList()
    ..sort((a, b) {
      final aIndex = spendGroupOrder.indexOf(a.name);
      final bIndex = spendGroupOrder.indexOf(b.name);
      final aOrder = aIndex == -1 ? 99 : aIndex;
      final bOrder = bIndex == -1 ? 99 : bIndex;
      if (aOrder != bOrder) return aOrder.compareTo(bOrder);
      return b.amount.compareTo(a.amount);
    });
  final percents = roundedPercents(entries.map((entry) => entry.amount).toList());
  return [
    for (var i = 0; i < entries.length; i++)
      SpendSlice(
        name: entries[i].name,
        amount: entries[i].amount,
        color: entries[i].color,
        percent: percents[i],
      ),
  ];
}

List<MonthTotals> recentMonths(AppData data, DateTime now, int count) {
  return [
    for (var offset = count - 1; offset >= 0; offset--)
      () {
        final month = DateTime(now.year, now.month - offset);
        final range = monthRange(month);
        return MonthTotals(
          month: month,
          income: sumTransactions(
            data.transactions,
            type: TransactionType.income,
            range: range,
          ),
          expense: sumTransactions(
            data.transactions,
            type: TransactionType.expense,
            range: range,
          ),
        );
      }(),
  ];
}

List<MoneyTx> sortedTransactions(Iterable<MoneyTx> transactions) {
  final list = transactions.toList()
    ..sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      if (byDate != 0) return byDate;
      if (a.type != b.type) {
        return a.type == TransactionType.income ? -1 : 1;
      }
      return a.sequence.compareTo(b.sequence);
    });
  return list;
}

class _Group {
  _Group(this.name, this.color);

  final String name;
  final int color;
  int amount = 0;
}
