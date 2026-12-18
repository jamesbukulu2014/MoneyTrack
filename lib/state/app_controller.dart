import 'package:flutter/foundation.dart' hide Category;

import '../core/currency.dart';
import '../core/format.dart';
import '../core/ids.dart';
import '../data/repository.dart';
import '../data/catalog.dart';
import '../models/models.dart';
import '../services/backup_service.dart';
import '../services/bill_notifier.dart';

class AppController extends ChangeNotifier {
  AppController({
    required AppRepository repository,
    BillNotifier? notifier,
  }) : _repository = repository,
       _notifier = notifier ?? NoopBillNotifier();

  final AppRepository _repository;
  final BillNotifier _notifier;

  AppData data = AppData.empty();
  bool ready = false;
  String? loadError;
  bool _openBillsAfterLoad = false;

  Future<void> load() async {
    var persist = false;
    try {
      final stored = await _repository.load();
      data = stored ?? AppData.empty();
      final stripped = _withCatalog(_renameMobileMoney(_withoutSample(_stripSecurity(data))));
      if (!identical(stripped, data)) {
        data = stripped;
        persist = true;
      }
      loadError = null;
    } catch (error) {
      data = AppData.empty();
      loadError = 'Saved data could not be read. $error';
    }
    if (_openBillsAfterLoad && data.profile.onboarded) {
      data = data.copyWith(session: data.session.copyWith(page: AppPage.bills));
      persist = true;
    }
    _openBillsAfterLoad = false;
    ready = true;
    notifyListeners();
    if (persist) await _repository.save(data);
    await _notifier.sync(data);
  }

  void queueNotification(String? payload) {
    if (payload != 'bills') return;
    if (!ready) {
      _openBillsAfterLoad = true;
      return;
    }
    openBillsFromNotification();
  }

  Future<void> saveSetupDraft(String name, String email) async {
    await _commit(
      data.copyWith(
        profile: data.profile.copyWith(
          name: name,
          email: email,
          onboarded: false,
        ),
      ),
    );
  }

  Future<void> createAccount({
    required String name,
    required String email,
  }) async {
    await _commit(
      AppData(
        schema: 1,
        profile: Profile(
          name: name.trim(),
          email: email.trim(),
          onboarded: true,
        ),
        settings: Settings.defaults.copyWith(monthlyBudget: 0),
        session: Session.fresh,
        accounts: defaultAccounts,
        categories: defaultCategories,
        transactions: const [],
        goals: const [],
        bills: const [],
      ),
    );
  }

  Future<void> enterExisting() async {
    if (!data.profile.onboarded) return;
    await _commit(data.copyWith(session: data.session.copyWith(loggedOut: false)));
  }

  Future<void> logout() async {
    await _commit(data.copyWith(session: data.session.copyWith(loggedOut: true)));
  }

  Future<void> deleteEverything() async {
    await _repository.clear();
    data = AppData.empty();
    notifyListeners();
    await _notifier.sync(data);
  }

  Future<void> removeSampleData() async {
    await _commit(
      data.copyWith(
        transactions: data.transactions.where((tx) => _keepEntry(tx.id, tx.sample)).toList(),
        goals: data.goals.where((goal) => _keepEntry(goal.id, goal.sample)).toList(),
        bills: data.bills.where((bill) => _keepEntry(bill.id, bill.sample)).toList(),
        settings: data.settings.copyWith(sampleBannerDismissed: true),
      ),
    );
  }

  Future<void> dismissSampleBanner() async {
    await _commit(
      data.copyWith(
        settings: data.settings.copyWith(sampleBannerDismissed: true),
      ),
    );
  }

  Future<void> selectTab(ShellTab tab) async {
    await _commit(
      data.copyWith(
        session: data.session.copyWith(tab: tab, page: AppPage.none),
      ),
    );
  }

  Future<void> openPage(AppPage page) async {
    await _commit(data.copyWith(session: data.session.copyWith(page: page)));
  }

  Future<void> closePage() async {
    await _commit(
      data.copyWith(session: data.session.copyWith(page: AppPage.none)),
    );
  }

  Future<void> beginAdd() async {
    final draft = data.session.draft;
    final editingMissing =
        draft?.editingId != null &&
        data.transactions.every((tx) => tx.id != draft!.editingId);
    await _commit(
      data.copyWith(
        session: data.session.copyWith(
          page: AppPage.add,
          draft: editingMissing ? null : draft,
          updateDraft: editingMissing,
        ),
      ),
    );
  }

  Future<void> beginEdit(MoneyTx tx) async {
    final draft = TxDraft(
      editingId: tx.id,
      type: tx.type,
      amountDigits: tx.amount.toString(),
      categoryId: tx.categoryId,
      accountId: tx.accountId,
      date: tx.date,
      note: tx.note,
    );
    await _commit(
      data.copyWith(
        session: data.session.copyWith(
          page: AppPage.add,
          draft: draft,
          updateDraft: true,
        ),
      ),
    );
  }

  Future<void> saveDraft(TxDraft draft) async {
    data = data.copyWith(
      session: data.session.copyWith(draft: draft, updateDraft: true),
    );
    await _repository.save(data);
  }

  Future<void> clearDraft() async {
    await _commit(
      data.copyWith(
        session: data.session.copyWith(draft: null, updateDraft: true),
      ),
    );
  }

  int _nextSequence() {
    var maxSequence = 0;
    for (final tx in data.transactions) {
      if (tx.sequence > maxSequence) maxSequence = tx.sequence;
    }
    return maxSequence + 1;
  }

  Future<void> saveTransaction({
    String? id,
    required TransactionType type,
    required int amount,
    required String categoryId,
    required String accountId,
    required DateTime date,
    required String note,
  }) async {
    final existing = id == null
        ? null
        : data.transactions.cast<MoneyTx?>().firstWhere(
            (tx) => tx!.id == id,
            orElse: () => null,
          );
    final tx = MoneyTx(
      id: existing?.id ?? newId('tx'),
      type: type,
      amount: amount,
      categoryId: categoryId,
      accountId: accountId,
      date: dateOnly(date),
      note: note.trim(),
      sequence: existing?.sequence ?? _nextSequence(),
      sample: false,
    );
    final list = [...data.transactions];
    final index = list.indexWhere((item) => item.id == tx.id);
    if (index >= 0) {
      list[index] = tx;
    } else {
      list.add(tx);
    }
    await _commit(
      data.copyWith(
        transactions: list,
        session: data.session.copyWith(
          page: AppPage.none,
          draft: null,
          updateDraft: true,
        ),
      ),
    );
  }

  Future<MoneyTx?> deleteTransaction(String id) async {
    MoneyTx? removed;
    final list = <MoneyTx>[];
    for (final tx in data.transactions) {
      if (tx.id == id) {
        removed = tx;
      } else {
        list.add(tx);
      }
    }
    if (removed == null) return null;
    await _commit(data.copyWith(transactions: list));
    return removed;
  }

  Future<void> restoreTransaction(MoneyTx tx) async {
    if (data.transactions.any((item) => item.id == tx.id)) return;
    await _commit(data.copyWith(transactions: [...data.transactions, tx]));
  }

  Future<void> saveGoal(SavingsGoal goal) async {
    final list = [...data.goals];
    final index = list.indexWhere((item) => item.id == goal.id);
    final stored = goal.copyWith(sample: false);
    if (index >= 0) {
      list[index] = stored;
    } else {
      list.add(stored);
    }
    await _commit(data.copyWith(goals: list));
  }

  Future<void> contributeToGoal(String id, int amount) async {
    final list = [
      for (final goal in data.goals)
        if (goal.id == id)
          goal.copyWith(savedAmount: goal.savedAmount + amount, sample: false)
        else
          goal,
    ];
    await _commit(data.copyWith(goals: list));
  }

  Future<void> deleteGoal(String id) async {
    await _commit(
      data.copyWith(goals: data.goals.where((goal) => goal.id != id).toList()),
    );
  }

  Future<void> saveBill(BillReminder bill) async {
    final list = [...data.bills];
    final index = list.indexWhere((item) => item.id == bill.id);
    final stored = bill.copyWith(sample: false);
    if (index >= 0) {
      list[index] = stored;
    } else {
      list.add(stored);
    }
    await _commit(data.copyWith(bills: list));
  }

  Future<void> deleteBill(String id) async {
    await _commit(
      data.copyWith(bills: data.bills.where((bill) => bill.id != id).toList()),
    );
  }

  Future<void> markBillPaid(BillReminder bill) async {
    final accountId = data.accountById(bill.accountId) != null
        ? bill.accountId
        : data.accounts.first.id;
    final categoryId = data.categoryById(bill.categoryId) != null
        ? bill.categoryId
        : 'other';
    final payment = MoneyTx(
      id: newId('tx'),
      type: TransactionType.expense,
      amount: bill.amount,
      categoryId: categoryId,
      accountId: accountId,
      date: dateOnly(DateTime.now()),
      note: bill.name,
      sequence: _nextSequence(),
      sample: false,
    );
    var due = bill.dueDate;
    if (bill.recurringMonthly) {
      final today = dateOnly(DateTime.now());
      due = addMonths(due, 1);
      var guard = 0;
      while (!due.isAfter(today) && guard < 36) {
        due = addMonths(due, 1);
        guard += 1;
      }
    }
    final bills = [
      for (final item in data.bills)
        if (item.id == bill.id)
          item.copyWith(dueDate: due, sample: false)
        else
          item,
    ];
    final nextBills = bill.recurringMonthly
        ? bills
        : bills.where((item) => item.id != bill.id).toList();
    await _commit(
      data.copyWith(
        transactions: [...data.transactions, payment],
        bills: nextBills,
      ),
    );
  }

  Future<void> addCategory({
    required String name,
    required CategoryKind kind,
  }) async {
    final id = newId('cat');
    final category = Category(
      id: id,
      name: name.trim(),
      iconKey: kind == CategoryKind.income ? 'salary' : 'other',
      color: kind == CategoryKind.income ? 0xFF16A34A : 0xFF64748B,
      group: name.trim(),
      groupColor: kind == CategoryKind.income ? 0xFF16A34A : 0xFF64748B,
      kind: kind,
    );
    await _commit(data.copyWith(categories: [...data.categories, category]));
  }

  Future<void> setObscureBalance(bool value) async {
    await _commit(
      data.copyWith(settings: data.settings.copyWith(obscureBalance: value)),
    );
  }

  Future<void> setTheme(ThemeChoice theme) async {
    await _commit(data.copyWith(settings: data.settings.copyWith(theme: theme)));
  }

  String money(int amount) => formatAmount(data.settings.currencyCode, amount);

  String signedMoney(int amount, {required bool income}) {
    return formatSignedAmount(data.settings.currencyCode, amount, income: income);
  }

  String get hiddenMoney => hiddenAmount(data.settings.currencyCode);

  Future<void> setCurrency(String code) async {
    final next = currencyFor(code.toUpperCase());
    if (next.code != code.toUpperCase()) return;
    if (next.code == data.settings.currencyCode) return;
    await _commit(
      data.copyWith(settings: data.settings.copyWith(currencyCode: next.code)),
    );
  }

  Future<void> setBudget(int amount) async {
    await _commit(
      data.copyWith(settings: data.settings.copyWith(monthlyBudget: amount)),
    );
  }

  Future<bool> setNotifications(bool enabled) async {
    if (enabled) {
      final granted = await _notifier.requestPermission();
      if (!granted) return false;
    }
    await _commit(
      data.copyWith(
        settings: data.settings.copyWith(notificationsEnabled: enabled),
      ),
    );
    return true;
  }

  Future<void> updateProfile({required String name, required String email}) async {
    await _commit(
      data.copyWith(
        profile: data.profile.copyWith(name: name.trim(), email: email.trim()),
      ),
    );
  }

  Future<Uint8List> exportBackup() => Future.value(encodeBackup(data));

  Future<void> importBackup(List<int> bytes) async {
    final imported = _withCatalog(_renameMobileMoney(decodeBackup(bytes))).copyWith(
      session: Session.fresh,
    );
    await _commit(imported);
  }

  Future<void> openBillsFromNotification() async {
    if (!data.profile.onboarded || data.session.loggedOut) return;
    await openPage(AppPage.bills);
  }

  AppData _withoutSample(AppData source) {
    final transactions = source.transactions.where((tx) => _keepEntry(tx.id, tx.sample)).toList();
    final goals = source.goals.where((goal) => _keepEntry(goal.id, goal.sample)).toList();
    final bills = source.bills.where((bill) => _keepEntry(bill.id, bill.sample)).toList();
    final changed = transactions.length != source.transactions.length ||
        goals.length != source.goals.length ||
        bills.length != source.bills.length;
    if (!changed) return source;
    var settings = source.settings.copyWith(sampleBannerDismissed: true);
    if (transactions.isEmpty && settings.monthlyBudget == 1000000) {
      settings = settings.copyWith(monthlyBudget: 0);
    }
    return source.copyWith(
      transactions: transactions,
      goals: goals,
      bills: bills,
      settings: settings,
    );
  }

  bool _keepEntry(String id, bool sample) => !sample && !id.startsWith('seed-');

  AppData _renameMobileMoney(AppData source) {
    final index = source.accounts.indexWhere((account) => account.id == 'mpesa');
    if (index < 0) return source;
    final account = source.accounts[index];
    if (!account.name.contains('M-Pesa')) return source;
    final accounts = [...source.accounts];
    accounts[index] = account.copyWith(name: 'Mobile Money');
    return source.copyWith(accounts: accounts);
  }

  AppData _withCatalog(AppData source) {
    if (source.categories.isEmpty) return source;
    final byId = {for (final category in source.categories) category.id: category};
    final known = {for (final category in defaultCategories) category.id: true};
    final merged = [
      for (final category in defaultCategories) byId[category.id] ?? category,
      for (final category in source.categories)
        if (!known.containsKey(category.id)) category,
    ];
    if (merged.length == source.categories.length) {
      var same = true;
      for (var i = 0; i < merged.length; i++) {
        if (merged[i].id != source.categories[i].id) {
          same = false;
          break;
        }
      }
      if (same) return source;
    }
    return source.copyWith(categories: merged);
  }

  AppData _stripSecurity(AppData source) {
    final settings = source.settings;
    if (!settings.pinEnabled &&
        settings.pinHash == null &&
        settings.pinSalt == null &&
        !settings.biometricEnabled &&
        settings.pinFailures == 0 &&
        settings.pinLockoutUntil == null) {
      return source;
    }
    return source.copyWith(
      settings: settings.copyWith(
        pinEnabled: false,
        pinHash: null,
        pinSalt: null,
        biometricEnabled: false,
        pinFailures: 0,
        pinLockoutUntil: null,
      ),
    );
  }

  Future<void> _commit(AppData next) async {
    data = next;
    await _repository.save(data);
    notifyListeners();
    await _notifier.sync(data);
  }
}

List<Category> categoriesFor(AppData data, CategoryKind kind) {
  final otherId = kind == CategoryKind.income ? 'other_income' : 'other';
  final items = data.categories.where((category) => category.kind == kind);
  return [
    for (final category in items)
      if (category.id != otherId) category,
    for (final category in items)
      if (category.id == otherId) category,
  ];
}
