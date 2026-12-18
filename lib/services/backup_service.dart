import 'dart:typed_data';

import 'package:excel/excel.dart';

import '../core/currency.dart';
import '../core/format.dart';
import '../logic/finance.dart';
import '../models/models.dart';

const backupSchema = 2;
const backupFileName = 'moneytrack-backup.xlsx';
const reportFileName = 'moneytrack-report.xlsx';
const backupMimeType =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

Uint8List encodeBackup(AppData data) {
  final book = Excel.createExcel();
  book.rename('Sheet1', 'Info');
  final info = book['Info'];
  info.appendRow([TextCellValue('key'), TextCellValue('value')]);
  _info(info, 'app', TextCellValue('MoneyTrack'));
  _info(info, 'schema', IntCellValue(backupSchema));
  _info(info, 'exportedAt', TextCellValue(DateTime.now().toIso8601String()));
  _info(info, 'name', TextCellValue(data.profile.name));
  _info(info, 'email', TextCellValue(data.profile.email));
  _info(info, 'onboarded', BoolCellValue(data.profile.onboarded));
  _info(info, 'currency', TextCellValue(data.settings.currencyCode));
  _info(info, 'theme', TextCellValue(data.settings.theme.name));
  _info(info, 'notifications', BoolCellValue(data.settings.notificationsEnabled));
  _info(info, 'monthlyBudget', IntCellValue(data.settings.monthlyBudget));
  _info(info, 'obscureBalance', BoolCellValue(data.settings.obscureBalance));
  _info(
    info,
    'sampleBannerDismissed',
    BoolCellValue(data.settings.sampleBannerDismissed),
  );

  _table(book, 'Accounts', const [
    'id',
    'name',
    'openingBalance',
    'iconKey',
    'color',
  ], [
    for (final account in data.accounts)
      [
        TextCellValue(account.id),
        TextCellValue(account.name),
        IntCellValue(account.openingBalance),
        TextCellValue(account.iconKey),
        IntCellValue(account.color),
      ],
  ]);
  _table(book, 'Categories', const [
    'id',
    'name',
    'iconKey',
    'color',
    'group',
    'groupColor',
    'kind',
  ], [
    for (final category in data.categories)
      [
        TextCellValue(category.id),
        TextCellValue(category.name),
        TextCellValue(category.iconKey),
        IntCellValue(category.color),
        TextCellValue(category.group),
        IntCellValue(category.groupColor),
        TextCellValue(category.kind.name),
      ],
  ]);
  _table(book, 'Transactions', const [
    'id',
    'type',
    'amount',
    'categoryId',
    'accountId',
    'date',
    'note',
    'sequence',
    'sample',
  ], [
    for (final tx in data.transactions)
      [
        TextCellValue(tx.id),
        TextCellValue(tx.type.name),
        IntCellValue(tx.amount),
        TextCellValue(tx.categoryId),
        TextCellValue(tx.accountId),
        TextCellValue(dateToJson(tx.date)),
        TextCellValue(tx.note),
        IntCellValue(tx.sequence),
        BoolCellValue(tx.sample),
      ],
  ]);
  _table(book, 'Goals', const [
    'id',
    'name',
    'targetAmount',
    'savedAmount',
    'targetDate',
    'iconKey',
    'color',
    'sample',
  ], [
    for (final goal in data.goals)
      [
        TextCellValue(goal.id),
        TextCellValue(goal.name),
        IntCellValue(goal.targetAmount),
        IntCellValue(goal.savedAmount),
        TextCellValue(dateToJson(goal.targetDate)),
        TextCellValue(goal.iconKey),
        IntCellValue(goal.color),
        BoolCellValue(goal.sample),
      ],
  ]);
  _table(book, 'Bills', const [
    'id',
    'name',
    'amount',
    'dueDate',
    'categoryId',
    'accountId',
    'iconKey',
    'color',
    'recurringMonthly',
    'sample',
  ], [
    for (final bill in data.bills)
      [
        TextCellValue(bill.id),
        TextCellValue(bill.name),
        IntCellValue(bill.amount),
        TextCellValue(dateToJson(bill.dueDate)),
        TextCellValue(bill.categoryId),
        TextCellValue(bill.accountId),
        TextCellValue(bill.iconKey),
        IntCellValue(bill.color),
        BoolCellValue(bill.recurringMonthly),
        BoolCellValue(bill.sample),
      ],
  ]);

  final bytes = book.encode();
  if (bytes == null) {
    throw const FormatException('Could not create the Excel backup.');
  }
  return Uint8List.fromList(bytes);
}

AppData decodeBackup(List<int> bytes) {
  final Excel book;
  try {
    book = Excel.decodeBytes(bytes);
  } catch (_) {
    throw const FormatException('Choose a MoneyTrack Excel backup (.xlsx).');
  }
  final info = _infoMap(_requireSheet(book, 'Info'));
  if (_textOf(info['app']).trim() != 'MoneyTrack' || _intOf(info['schema']) != backupSchema) {
    throw const FormatException('This file is not a MoneyTrack backup.');
  }
  final name = _textOf(info['name']).trim();
  if (name.isEmpty || !_boolOf(info['onboarded'], true)) {
    throw const FormatException('This backup does not contain an account.');
  }
  final themeName = _textOf(info['theme']).trim();
  final settings = Settings(
    obscureBalance: _boolOf(info['obscureBalance']),
    theme: ThemeChoice.values.firstWhere(
      (theme) => theme.name == themeName,
      orElse: () => ThemeChoice.light,
    ),
    notificationsEnabled: _boolOf(info['notifications']),
    pinEnabled: false,
    pinHash: null,
    pinSalt: null,
    biometricEnabled: false,
    monthlyBudget: _intOf(info['monthlyBudget'], 1000000),
    sampleBannerDismissed: _boolOf(info['sampleBannerDismissed']),
    pinFailures: 0,
    pinLockoutUntil: null,
    currencyCode: currencyFor(_textOf(info['currency']).trim().toUpperCase()).code,
  );
  final accounts = _rows(_requireSheet(book, 'Accounts'), (row) {
    return LedgerAccount(
      id: _need(row, 'id', 'account'),
      name: _text(row, 'name', 'Account'),
      openingBalance: _int(row, 'openingBalance'),
      iconKey: _text(row, 'iconKey', 'wallet'),
      color: _int(row, 'color', 0xFF2F6FED),
    );
  });
  if (accounts.isEmpty) {
    throw const FormatException('This backup has no accounts.');
  }
  return AppData(
    schema: 1,
    profile: Profile(
      name: name,
      email: _textOf(info['email']).trim(),
      onboarded: true,
    ),
    settings: settings,
    session: Session.fresh,
    accounts: accounts,
    categories: _rows(_requireSheet(book, 'Categories'), (row) {
      final kindName = _text(row, 'kind', 'expense');
      return Category(
        id: _need(row, 'id', 'category'),
        name: _text(row, 'name', 'Category'),
        iconKey: _text(row, 'iconKey', 'other'),
        color: _int(row, 'color', 0xFF94A3B8),
        group: _text(row, 'group', _text(row, 'name', 'Other')),
        groupColor: _int(row, 'groupColor', _int(row, 'color', 0xFF94A3B8)),
        kind: CategoryKind.values.firstWhere(
          (kind) => kind.name == kindName,
          orElse: () => CategoryKind.expense,
        ),
      );
    }),
    transactions: _rows(_requireSheet(book, 'Transactions'), (row) {
      final typeName = _text(row, 'type', 'expense');
      return MoneyTx(
        id: _need(row, 'id', 'tx'),
        type: TransactionType.values.firstWhere(
          (type) => type.name == typeName,
          orElse: () => TransactionType.expense,
        ),
        amount: _int(row, 'amount'),
        categoryId: _text(row, 'categoryId', 'other'),
        accountId: _text(row, 'accountId', 'mpesa'),
        date: _date(row, 'date', '2026-01-01'),
        note: _text(row, 'note'),
        sequence: _int(row, 'sequence'),
        sample: _bool(row, 'sample'),
      );
    }),
    goals: _rows(_requireSheet(book, 'Goals'), (row) {
      return SavingsGoal(
        id: _need(row, 'id', 'goal'),
        name: _text(row, 'name', 'Goal'),
        targetAmount: _int(row, 'targetAmount'),
        savedAmount: _int(row, 'savedAmount'),
        targetDate: _date(row, 'targetDate', '2026-12-31'),
        iconKey: _text(row, 'iconKey', 'piggy'),
        color: _int(row, 'color', 0xFF2F6FED),
        sample: _bool(row, 'sample'),
      );
    }),
    bills: _rows(_requireSheet(book, 'Bills'), (row) {
      return BillReminder(
        id: _need(row, 'id', 'bill'),
        name: _text(row, 'name', 'Bill'),
        amount: _int(row, 'amount'),
        dueDate: _date(row, 'dueDate', '2026-12-28'),
        categoryId: _text(row, 'categoryId', 'other'),
        accountId: _text(row, 'accountId', 'mpesa'),
        iconKey: _text(row, 'iconKey', 'rent'),
        color: _int(row, 'color', 0xFFF43F5E),
        recurringMonthly: _bool(row, 'recurringMonthly', true),
        sample: _bool(row, 'sample'),
      );
    }),
  );
}

Uint8List encodeReport(AppData data, {required DateTime now, required int months}) {
  final count = months < 1 ? 1 : months;
  final period = trailingMonths(now, count);
  final monthRows = recentMonths(data, now, count);
  final income = monthRows.fold<int>(0, (sum, month) => sum + month.income);
  final expenses = monthRows.fold<int>(0, (sum, month) => sum + month.expense);
  final net = income - expenses;
  final prior = DateRange(
    DateTime(period.start.year, period.start.month - count),
    period.start,
  );
  final priorNet = sumTransactions(data.transactions, type: TransactionType.income, range: prior) -
      sumTransactions(data.transactions, type: TransactionType.expense, range: prior);
  final change = percentChange(net, priorNet);
  final slices = spendSlices(data, period);
  final ranked = slices.toList()..sort((a, b) => b.amount.compareTo(a.amount));
  final top = ranked.isEmpty ? null : ranked.first;
  final savingsRate = income == 0 ? null : (net * 100 / income).round();
  final periodLabel = count == 12 ? '1 year' : '$count months';
  final comparedWith = count == 12 ? 'prior year' : 'prior $count months';
  final lastDay = period.end.subtract(const Duration(days: 1));
  final transactions = sortedTransactions(
    data.transactions.where((tx) => period.contains(tx.date)),
  );

  final book = Excel.createExcel();
  book.rename('Sheet1', 'Summary');
  final summary = book['Summary'];
  summary.appendRow([TextCellValue('key'), TextCellValue('value')]);
  _info(summary, 'report', TextCellValue('MoneyTrack financial report'));
  _info(summary, 'period', TextCellValue(periodLabel));
  _info(summary, 'from', TextCellValue(dateToJson(period.start)));
  _info(summary, 'to', TextCellValue(dateToJson(lastDay)));
  _info(summary, 'currency', TextCellValue(data.settings.currencyCode));
  _info(summary, 'totalIncome', IntCellValue(income));
  _info(summary, 'totalExpenses', IntCellValue(expenses));
  _info(summary, 'netSavings', IntCellValue(net));
  _info(summary, 'savingsRate', TextCellValue(savingsRate == null ? '' : '$savingsRate%'));
  _info(summary, 'comparedWith', TextCellValue(comparedWith));
  _info(summary, 'change', TextCellValue(change == null ? '' : formatPercent(change)));
  _info(summary, 'topCategory', TextCellValue(top?.name ?? ''));
  _info(summary, 'topCategoryAmount', IntCellValue(top?.amount ?? 0));

  _table(book, 'Months', const ['month', 'income', 'expenses', 'net'], [
    for (final month in monthRows)
      [
        TextCellValue(formatMonth(month.month)),
        IntCellValue(month.income),
        IntCellValue(month.expense),
        IntCellValue(month.net),
      ],
  ]);
  _table(book, 'Categories', const ['category', 'amount', 'percent'], [
    for (final slice in slices)
      [
        TextCellValue(slice.name),
        IntCellValue(slice.amount),
        IntCellValue(slice.percent),
      ],
  ]);
  _table(
    book,
    'Transactions',
    const ['date', 'type', 'category', 'group', 'account', 'amount', 'currency', 'note'],
    [
      for (final tx in transactions)
        [
          TextCellValue(dateToJson(tx.date)),
          TextCellValue(tx.type.name),
          TextCellValue(transactionTitle(tx, data.categoryById(tx.categoryId))),
          TextCellValue(data.categoryById(tx.categoryId)?.group ?? 'Other'),
          TextCellValue(data.accountById(tx.accountId)?.name ?? 'Unknown'),
          IntCellValue(tx.amount),
          TextCellValue(data.settings.currencyCode),
          TextCellValue(tx.note),
        ],
    ],
  );

  final bytes = book.encode();
  if (bytes == null) {
    throw const FormatException('Could not create the Excel report.');
  }
  return Uint8List.fromList(bytes);
}

void _info(Sheet sheet, String key, CellValue value) {
  sheet.appendRow([TextCellValue(key), value]);
}

void _table(
  Excel book,
  String name,
  List<String> headers,
  List<List<CellValue>> rows,
) {
  final sheet = book[name];
  sheet.appendRow([for (final header in headers) TextCellValue(header)]);
  for (final row in rows) {
    sheet.appendRow(row);
  }
}

Sheet _requireSheet(Excel book, String name) {
  for (final entry in book.tables.entries) {
    if (entry.key.trim().toLowerCase() == name.toLowerCase()) return entry.value;
  }
  throw FormatException('This backup is missing the $name sheet.');
}

Map<String, Data?> _infoMap(Sheet sheet) {
  final map = <String, Data?>{};
  for (final row in sheet.rows) {
    final key = _textOf(row.isEmpty ? null : row.first).trim();
    if (key.isEmpty || key.toLowerCase() == 'key') continue;
    map[key] = row.length > 1 ? row[1] : null;
  }
  return map;
}

List<T> _rows<T>(Sheet sheet, T Function(_Row row) decode) {
  Map<String, int>? header;
  final items = <T>[];
  for (final raw in sheet.rows) {
    if (raw.every((cell) => _textOf(cell).trim().isEmpty)) continue;
    if (header == null) {
      header = {
        for (var i = 0; i < raw.length; i++)
          if (_textOf(raw[i]).trim().isNotEmpty) _textOf(raw[i]).trim().toLowerCase(): i,
      };
      continue;
    }
    items.add(decode(_Row(header, raw)));
  }
  return items;
}

class _Row {
  const _Row(this.header, this.cells);

  final Map<String, int> header;
  final List<Data?> cells;

  Data? operator [](String name) {
    final index = header[name.toLowerCase()];
    if (index == null || index >= cells.length) return null;
    return cells[index];
  }
}

String _need(_Row row, String name, String prefix) {
  final value = _textOf(row[name]).trim();
  if (value.isNotEmpty) return value;
  return newFallbackId(prefix);
}

String _text(_Row row, String name, [String fallback = '']) {
  final value = _textOf(row[name]).trim();
  return value.isEmpty ? fallback : value;
}

int _int(_Row row, String name, [int fallback = 0]) => _intOf(row[name], fallback);

bool _bool(_Row row, String name, [bool fallback = false]) => _boolOf(row[name], fallback);

DateTime _date(_Row row, String name, String fallback) => _dateOf(row[name], fallback);

String _textOf(Data? data) {
  final value = data?.value;
  if (value == null) return '';
  return switch (value) {
    TextCellValue() => value.toString(),
    IntCellValue(:final value) => '$value',
    DoubleCellValue(:final value) =>
      value == value.roundToDouble() ? '${value.round()}' : '$value',
    BoolCellValue(:final value) => value ? 'true' : 'false',
    DateCellValue() => dateToJson(value.asDateTimeLocal()),
    DateTimeCellValue() => dateToJson(DateTime(value.year, value.month, value.day)),
    _ => value.toString(),
  };
}

int _intOf(Data? data, [int fallback = 0]) {
  final value = data?.value;
  if (value is IntCellValue) return value.value;
  if (value is DoubleCellValue) return value.value.round();
  final text = _textOf(data).trim().replaceAll(',', '');
  if (text.isEmpty) return fallback;
  final hex = text.replaceFirst(RegExp(r'^(0x|#)'), '');
  if (hex != text) return int.tryParse(hex, radix: 16) ?? fallback;
  return int.tryParse(text) ?? double.tryParse(text)?.round() ?? fallback;
}

bool _boolOf(Data? data, [bool fallback = false]) {
  final value = data?.value;
  if (value is BoolCellValue) return value.value;
  if (value is IntCellValue) return value.value != 0;
  if (value is DoubleCellValue) return value.value != 0;
  final text = _textOf(data).trim().toLowerCase();
  if (text.isEmpty) return fallback;
  if (text == 'true' || text == 'yes' || text == '1') return true;
  if (text == 'false' || text == 'no' || text == '0') return false;
  return fallback;
}

DateTime _dateOf(Data? data, String fallback) {
  final value = data?.value;
  if (value is DateCellValue) return DateTime(value.year, value.month, value.day);
  if (value is DateTimeCellValue) return DateTime(value.year, value.month, value.day);
  if (value is IntCellValue || value is DoubleCellValue) {
    final serial = value is IntCellValue ? value.value.toDouble() : (value as DoubleCellValue).value;
    final date = DateTime(1899, 12, 30).add(Duration(days: serial.floor()));
    return DateTime(date.year, date.month, date.day);
  }
  final text = _textOf(data).trim();
  if (RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(text)) return dateFromJson(text.substring(0, 10));
  return dateFromJson(fallback);
}
