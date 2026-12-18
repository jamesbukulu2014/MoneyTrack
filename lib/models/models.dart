import '../core/currency.dart';
import '../core/format.dart';

enum TransactionType { income, expense }

enum CategoryKind { income, expense }

enum ShellTab { home, transactions, budgets, goals }

enum AppPage {
  none,
  bills,
  reports,
  settings,
  add,
  backup,
  help,
  premium,
}

enum ThemeChoice { system, light, dark }

const _unset = Object();

class LedgerAccount {
  const LedgerAccount({
    required this.id,
    required this.name,
    required this.openingBalance,
    required this.iconKey,
    required this.color,
  });

  final String id;
  final String name;
  final int openingBalance;
  final String iconKey;
  final int color;

  LedgerAccount copyWith({
    String? name,
    int? openingBalance,
    String? iconKey,
    int? color,
  }) {
    return LedgerAccount(
      id: id,
      name: name ?? this.name,
      openingBalance: openingBalance ?? this.openingBalance,
      iconKey: iconKey ?? this.iconKey,
      color: color ?? this.color,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'openingBalance': openingBalance,
    'iconKey': iconKey,
    'color': color,
  };

  factory LedgerAccount.fromJson(Map<String, dynamic> json) {
    return LedgerAccount(
      id: asString(json['id'], newFallbackId('account')),
      name: asString(json['name'], 'Account'),
      openingBalance: asInt(json['openingBalance']),
      iconKey: asString(json['iconKey'], 'wallet'),
      color: asInt(json['color'], 0xFF2F6FED),
    );
  }
}

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.color,
    required this.group,
    required this.groupColor,
    required this.kind,
  });

  final String id;
  final String name;
  final String iconKey;
  final int color;
  final String group;
  final int groupColor;
  final CategoryKind kind;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'iconKey': iconKey,
    'color': color,
    'group': group,
    'groupColor': groupColor,
    'kind': kind.name,
  };

  factory Category.fromJson(Map<String, dynamic> json) {
    final kindName = asString(json['kind'], 'expense');
    return Category(
      id: asString(json['id'], newFallbackId('category')),
      name: asString(json['name'], 'Category'),
      iconKey: asString(json['iconKey'], 'other'),
      color: asInt(json['color'], 0xFF94A3B8),
      group: asString(json['group'], asString(json['name'], 'Other')),
      groupColor: asInt(json['groupColor'], asInt(json['color'], 0xFF94A3B8)),
      kind: CategoryKind.values.firstWhere(
        (kind) => kind.name == kindName,
        orElse: () => CategoryKind.expense,
      ),
    );
  }
}

class MoneyTx {
  const MoneyTx({
    required this.id,
    required this.type,
    required this.amount,
    required this.categoryId,
    required this.accountId,
    required this.date,
    required this.note,
    required this.sequence,
    required this.sample,
  });

  final String id;
  final TransactionType type;
  final int amount;
  final String categoryId;
  final String accountId;
  final DateTime date;
  final String note;
  final int sequence;
  final bool sample;

  MoneyTx copyWith({
    TransactionType? type,
    int? amount,
    String? categoryId,
    String? accountId,
    DateTime? date,
    String? note,
    bool? sample,
  }) {
    return MoneyTx(
      id: id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      accountId: accountId ?? this.accountId,
      date: date ?? this.date,
      note: note ?? this.note,
      sequence: sequence,
      sample: sample ?? this.sample,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'amount': amount,
    'categoryId': categoryId,
    'accountId': accountId,
    'date': dateToJson(date),
    'note': note,
    'sequence': sequence,
    'sample': sample,
  };

  factory MoneyTx.fromJson(Map<String, dynamic> json) {
    final typeName = asString(json['type'], 'expense');
    return MoneyTx(
      id: asString(json['id'], newFallbackId('tx')),
      type: TransactionType.values.firstWhere(
        (type) => type.name == typeName,
        orElse: () => TransactionType.expense,
      ),
      amount: asInt(json['amount']),
      categoryId: asString(json['categoryId'], 'other'),
      accountId: asString(json['accountId'], 'mpesa'),
      date: dateFromJson(asString(json['date'], '2026-01-01')),
      note: asString(json['note']),
      sequence: asInt(json['sequence']),
      sample: asBool(json['sample']),
    );
  }
}

bool categoryTakesName(String id) => id == 'other' || id == 'other_income';

String transactionTitle(MoneyTx tx, Category? category) {
  final written = tx.note.trim();
  if (categoryTakesName(category?.id ?? tx.categoryId) && written.isNotEmpty) {
    return written;
  }
  if (category != null) return category.name;
  return tx.type == TransactionType.income ? 'Income' : 'Expense';
}

class SavingsGoal {
  const SavingsGoal({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.savedAmount,
    required this.targetDate,
    required this.iconKey,
    required this.color,
    required this.sample,
  });

  final String id;
  final String name;
  final int targetAmount;
  final int savedAmount;
  final DateTime targetDate;
  final String iconKey;
  final int color;
  final bool sample;

  int get percent {
    if (targetAmount <= 0) return 0;
    final value = (savedAmount * 100 / targetAmount).round();
    if (value < 0) return 0;
    if (value > 100) return 100;
    return value;
  }

  SavingsGoal copyWith({
    String? name,
    int? targetAmount,
    int? savedAmount,
    DateTime? targetDate,
    String? iconKey,
    int? color,
    bool? sample,
  }) {
    return SavingsGoal(
      id: id,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      savedAmount: savedAmount ?? this.savedAmount,
      targetDate: targetDate ?? this.targetDate,
      iconKey: iconKey ?? this.iconKey,
      color: color ?? this.color,
      sample: sample ?? this.sample,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'targetAmount': targetAmount,
    'savedAmount': savedAmount,
    'targetDate': dateToJson(targetDate),
    'iconKey': iconKey,
    'color': color,
    'sample': sample,
  };

  factory SavingsGoal.fromJson(Map<String, dynamic> json) {
    return SavingsGoal(
      id: asString(json['id'], newFallbackId('goal')),
      name: asString(json['name'], 'Goal'),
      targetAmount: asInt(json['targetAmount']),
      savedAmount: asInt(json['savedAmount']),
      targetDate: dateFromJson(asString(json['targetDate'], '2026-12-31')),
      iconKey: asString(json['iconKey'], 'piggy'),
      color: asInt(json['color'], 0xFF2F6FED),
      sample: asBool(json['sample']),
    );
  }
}

class BillReminder {
  const BillReminder({
    required this.id,
    required this.name,
    required this.amount,
    required this.dueDate,
    required this.categoryId,
    required this.accountId,
    required this.iconKey,
    required this.color,
    required this.recurringMonthly,
    required this.sample,
  });

  final String id;
  final String name;
  final int amount;
  final DateTime dueDate;
  final String categoryId;
  final String accountId;
  final String iconKey;
  final int color;
  final bool recurringMonthly;
  final bool sample;

  bool isOverdue(DateTime today) => dateOnly(dueDate).isBefore(dateOnly(today));

  BillReminder copyWith({
    String? name,
    int? amount,
    DateTime? dueDate,
    String? categoryId,
    String? accountId,
    String? iconKey,
    int? color,
    bool? recurringMonthly,
    bool? sample,
  }) {
    return BillReminder(
      id: id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      dueDate: dueDate ?? this.dueDate,
      categoryId: categoryId ?? this.categoryId,
      accountId: accountId ?? this.accountId,
      iconKey: iconKey ?? this.iconKey,
      color: color ?? this.color,
      recurringMonthly: recurringMonthly ?? this.recurringMonthly,
      sample: sample ?? this.sample,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'amount': amount,
    'dueDate': dateToJson(dueDate),
    'categoryId': categoryId,
    'accountId': accountId,
    'iconKey': iconKey,
    'color': color,
    'recurringMonthly': recurringMonthly,
    'sample': sample,
  };

  factory BillReminder.fromJson(Map<String, dynamic> json) {
    return BillReminder(
      id: asString(json['id'], newFallbackId('bill')),
      name: asString(json['name'], 'Bill'),
      amount: asInt(json['amount']),
      dueDate: dateFromJson(asString(json['dueDate'], '2026-12-28')),
      categoryId: asString(json['categoryId'], 'other'),
      accountId: asString(json['accountId'], 'mpesa'),
      iconKey: asString(json['iconKey'], 'rent'),
      color: asInt(json['color'], 0xFFF43F5E),
      recurringMonthly: asBool(json['recurringMonthly'], true),
      sample: asBool(json['sample']),
    );
  }
}

class TxDraft {
  const TxDraft({
    this.editingId,
    this.type = TransactionType.expense,
    this.amountDigits = '',
    this.categoryId,
    this.accountId,
    required this.date,
    this.note = '',
  });

  final String? editingId;
  final TransactionType type;
  final String amountDigits;
  final String? categoryId;
  final String? accountId;
  final DateTime date;
  final String note;

  bool get hasContent =>
      editingId != null || amountDigits.isNotEmpty || note.trim().isNotEmpty;

  Map<String, dynamic> toJson() => {
    'editingId': editingId,
    'type': type.name,
    'amountDigits': amountDigits,
    'categoryId': categoryId,
    'accountId': accountId,
    'date': dateToJson(date),
    'note': note,
  };

  factory TxDraft.fromJson(Map<String, dynamic> json) {
    final typeName = asString(json['type'], 'expense');
    return TxDraft(
      editingId: json['editingId'] is String ? json['editingId'] as String : null,
      type: TransactionType.values.firstWhere(
        (type) => type.name == typeName,
        orElse: () => TransactionType.expense,
      ),
      amountDigits: asString(json['amountDigits']),
      categoryId: json['categoryId'] is String ? json['categoryId'] as String : null,
      accountId: json['accountId'] is String ? json['accountId'] as String : null,
      date: dateFromJson(asString(json['date'], dateToJson(DateTime.now()))),
      note: asString(json['note']),
    );
  }
}

class Profile {
  const Profile({
    required this.name,
    required this.email,
    required this.onboarded,
  });

  final String name;
  final String email;
  final bool onboarded;

  Profile copyWith({String? name, String? email, bool? onboarded}) {
    return Profile(
      name: name ?? this.name,
      email: email ?? this.email,
      onboarded: onboarded ?? this.onboarded,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    'onboarded': onboarded,
  };

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      name: asString(json['name']),
      email: asString(json['email']),
      onboarded: asBool(json['onboarded']),
    );
  }

  static const empty = Profile(name: '', email: '', onboarded: false);
}

class Settings {
  const Settings({
    required this.obscureBalance,
    required this.theme,
    required this.notificationsEnabled,
    required this.pinEnabled,
    required this.pinHash,
    required this.pinSalt,
    required this.biometricEnabled,
    required this.monthlyBudget,
    required this.sampleBannerDismissed,
    required this.pinFailures,
    required this.pinLockoutUntil,
    required this.currencyCode,
  });

  final bool obscureBalance;
  final ThemeChoice theme;
  final bool notificationsEnabled;
  final bool pinEnabled;
  final String? pinHash;
  final String? pinSalt;
  final bool biometricEnabled;
  final int monthlyBudget;
  final bool sampleBannerDismissed;
  final int pinFailures;
  final String? pinLockoutUntil;
  final String currencyCode;

  Settings copyWith({
    bool? obscureBalance,
    ThemeChoice? theme,
    bool? notificationsEnabled,
    bool? pinEnabled,
    Object? pinHash = _unset,
    Object? pinSalt = _unset,
    bool? biometricEnabled,
    int? monthlyBudget,
    bool? sampleBannerDismissed,
    int? pinFailures,
    Object? pinLockoutUntil = _unset,
    String? currencyCode,
  }) {
    return Settings(
      obscureBalance: obscureBalance ?? this.obscureBalance,
      theme: theme ?? this.theme,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      pinEnabled: pinEnabled ?? this.pinEnabled,
      pinHash: pinHash == _unset ? this.pinHash : pinHash as String?,
      pinSalt: pinSalt == _unset ? this.pinSalt : pinSalt as String?,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      sampleBannerDismissed:
          sampleBannerDismissed ?? this.sampleBannerDismissed,
      pinFailures: pinFailures ?? this.pinFailures,
      pinLockoutUntil: pinLockoutUntil == _unset
          ? this.pinLockoutUntil
          : pinLockoutUntil as String?,
      currencyCode: currencyCode ?? this.currencyCode,
    );
  }

  Map<String, dynamic> toJson() => {
    'obscureBalance': obscureBalance,
    'theme': theme.name,
    'notificationsEnabled': notificationsEnabled,
    'pinEnabled': pinEnabled,
    'pinHash': pinHash,
    'pinSalt': pinSalt,
    'biometricEnabled': biometricEnabled,
    'monthlyBudget': monthlyBudget,
    'sampleBannerDismissed': sampleBannerDismissed,
    'pinFailures': pinFailures,
    'pinLockoutUntil': pinLockoutUntil,
    'currencyCode': currencyCode,
  };

  factory Settings.fromJson(Map<String, dynamic> json) {
    final themeName = asString(json['theme'], 'light');
    return Settings(
      obscureBalance: asBool(json['obscureBalance']),
      theme: ThemeChoice.values.firstWhere(
        (theme) => theme.name == themeName,
        orElse: () => ThemeChoice.light,
      ),
      notificationsEnabled: asBool(json['notificationsEnabled']),
      pinEnabled: asBool(json['pinEnabled']),
      pinHash: json['pinHash'] is String ? json['pinHash'] as String : null,
      pinSalt: json['pinSalt'] is String ? json['pinSalt'] as String : null,
      biometricEnabled: asBool(json['biometricEnabled']),
      monthlyBudget: asInt(json['monthlyBudget'], 1000000),
      sampleBannerDismissed: asBool(json['sampleBannerDismissed']),
      pinFailures: asInt(json['pinFailures']),
      pinLockoutUntil: json['pinLockoutUntil'] is String
          ? json['pinLockoutUntil'] as String
          : null,
      currencyCode: currencyFor(asString(json['currencyCode'], 'TZS').toUpperCase()).code,
    );
  }

  static const defaults = Settings(
    obscureBalance: false,
    theme: ThemeChoice.light,
    notificationsEnabled: false,
    pinEnabled: false,
    pinHash: null,
    pinSalt: null,
    biometricEnabled: false,
    monthlyBudget: 1000000,
    sampleBannerDismissed: false,
    pinFailures: 0,
    pinLockoutUntil: null,
    currencyCode: 'TZS',
  );
}

class Session {
  const Session({
    required this.tab,
    required this.page,
    required this.draft,
    required this.loggedOut,
  });

  final ShellTab tab;
  final AppPage page;
  final TxDraft? draft;
  final bool loggedOut;

  Session copyWith({
    ShellTab? tab,
    AppPage? page,
    bool? loggedOut,
    TxDraft? draft,
    bool updateDraft = false,
  }) {
    return Session(
      tab: tab ?? this.tab,
      page: page ?? this.page,
      loggedOut: loggedOut ?? this.loggedOut,
      draft: updateDraft ? draft : this.draft,
    );
  }

  Map<String, dynamic> toJson() => {
    'tab': tab.name,
    'page': page.name,
    'draft': draft?.toJson(),
    'loggedOut': loggedOut,
  };

  factory Session.fromJson(Map<String, dynamic> json) {
    final tabName = asString(json['tab'], 'home');
    final pageName = asString(json['page'], 'none');
    return Session(
      tab: ShellTab.values.firstWhere(
        (tab) => tab.name == tabName,
        orElse: () => ShellTab.home,
      ),
      page: AppPage.values.firstWhere(
        (page) => page.name == pageName,
        orElse: () => AppPage.none,
      ),
      draft: json['draft'] is Map<String, dynamic>
          ? TxDraft.fromJson(json['draft'] as Map<String, dynamic>)
          : json['draft'] is Map
          ? TxDraft.fromJson(Map<String, dynamic>.from(json['draft'] as Map))
          : null,
      loggedOut: asBool(json['loggedOut']),
    );
  }

  static const fresh = Session(
    tab: ShellTab.home,
    page: AppPage.none,
    draft: null,
    loggedOut: false,
  );
}

class AppData {
  const AppData({
    required this.schema,
    required this.profile,
    required this.settings,
    required this.session,
    required this.accounts,
    required this.categories,
    required this.transactions,
    required this.goals,
    required this.bills,
  });

  final int schema;
  final Profile profile;
  final Settings settings;
  final Session session;
  final List<LedgerAccount> accounts;
  final List<Category> categories;
  final List<MoneyTx> transactions;
  final List<SavingsGoal> goals;
  final List<BillReminder> bills;

  bool get hasSample =>
      transactions.any((tx) => tx.sample) ||
      goals.any((goal) => goal.sample) ||
      bills.any((bill) => bill.sample);

  Category? categoryById(String id) {
    for (final category in categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  LedgerAccount? accountById(String id) {
    for (final account in accounts) {
      if (account.id == id) return account;
    }
    return null;
  }

  AppData copyWith({
    Profile? profile,
    Settings? settings,
    Session? session,
    List<LedgerAccount>? accounts,
    List<Category>? categories,
    List<MoneyTx>? transactions,
    List<SavingsGoal>? goals,
    List<BillReminder>? bills,
  }) {
    return AppData(
      schema: schema,
      profile: profile ?? this.profile,
      settings: settings ?? this.settings,
      session: session ?? this.session,
      accounts: accounts ?? this.accounts,
      categories: categories ?? this.categories,
      transactions: transactions ?? this.transactions,
      goals: goals ?? this.goals,
      bills: bills ?? this.bills,
    );
  }

  Map<String, dynamic> toJson() => {
    'schema': schema,
    'profile': profile.toJson(),
    'settings': settings.toJson(),
    'session': session.toJson(),
    'accounts': accounts.map((item) => item.toJson()).toList(),
    'categories': categories.map((item) => item.toJson()).toList(),
    'transactions': transactions.map((item) => item.toJson()).toList(),
    'goals': goals.map((item) => item.toJson()).toList(),
    'bills': bills.map((item) => item.toJson()).toList(),
  };

  factory AppData.fromJson(Map<String, dynamic> json) {
    return AppData(
      schema: asInt(json['schema'], 1),
      profile: json['profile'] is Map
          ? Profile.fromJson(Map<String, dynamic>.from(json['profile'] as Map))
          : Profile.empty,
      settings: json['settings'] is Map
          ? Settings.fromJson(Map<String, dynamic>.from(json['settings'] as Map))
          : Settings.defaults,
      session: json['session'] is Map
          ? Session.fromJson(Map<String, dynamic>.from(json['session'] as Map))
          : Session.fresh,
      accounts: _list(json['accounts'], LedgerAccount.fromJson),
      categories: _list(json['categories'], Category.fromJson),
      transactions: _list(json['transactions'], MoneyTx.fromJson),
      goals: _list(json['goals'], SavingsGoal.fromJson),
      bills: _list(json['bills'], BillReminder.fromJson),
    );
  }

  static AppData empty() {
    return const AppData(
      schema: 1,
      profile: Profile.empty,
      settings: Settings.defaults,
      session: Session.fresh,
      accounts: [],
      categories: [],
      transactions: [],
      goals: [],
      bills: [],
    );
  }
}

List<T> _list<T>(dynamic raw, T Function(Map<String, dynamic>) decode) {
  if (raw is! List) return [];
  return raw
      .whereType<Map>()
      .map((item) => decode(Map<String, dynamic>.from(item)))
      .toList();
}

String newFallbackId(String prefix) =>
    '$prefix-${DateTime.now().microsecondsSinceEpoch}';
