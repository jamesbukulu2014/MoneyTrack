import 'package:flutter_test/flutter_test.dart';
import 'package:moneytrack/core/currency.dart';
import 'package:moneytrack/data/repository.dart';
import 'package:moneytrack/logic/finance.dart';
import 'package:moneytrack/models/models.dart';
import 'package:moneytrack/services/bill_notifier.dart';
import 'package:moneytrack/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('closing and reopening restores the screen and the books', () async {
    final first = AppController(
      repository: AppRepository(),
      notifier: NoopBillNotifier(),
    );
    await first.load();
    await first.createAccount(name: 'Amina Juma', email: 'amina@example.com');
    await first.openPage(AppPage.reports);
    await first.saveTransaction(
      type: TransactionType.expense,
      amount: 5000,
      categoryId: 'food',
      accountId: 'mpesa',
      date: DateTime.now(),
      note: 'Tea',
    );
    await first.openPage(AppPage.bills);

    final second = AppController(
      repository: AppRepository(),
      notifier: NoopBillNotifier(),
    );
    await second.load();

    expect(second.data.profile.name, 'Amina Juma');
    expect(second.data.session.page, AppPage.bills);
    expect(second.data.transactions.any((tx) => tx.note == 'Tea'), isTrue);
    expect(totalBalance(second.data), -5000);
  });

  test('an old pin is cleared and the books stay open', () async {
    final repository = AppRepository();
    final first = AppController(
      repository: repository,
      notifier: NoopBillNotifier(),
    );
    await first.load();
    await first.createAccount(name: 'Amina Juma', email: '');
    await first.selectTab(ShellTab.goals);
    await repository.save(
      first.data.copyWith(
        settings: first.data.settings.copyWith(
          pinEnabled: true,
          pinHash: 'abc',
          pinSalt: 'salt',
          biometricEnabled: true,
        ),
      ),
    );

    final second = AppController(
      repository: repository,
      notifier: NoopBillNotifier(),
    );
    await second.load();
    expect(second.data.settings.pinEnabled, isFalse);
    expect(second.data.settings.pinHash, isNull);
    expect(second.data.settings.biometricEnabled, isFalse);
    expect(second.data.session.tab, ShellTab.goals);
    expect(totalBalance(second.data), 0);
  });

  test('excel export and import restore the books', () async {
    final first = AppController(
      repository: AppRepository(),
      notifier: NoopBillNotifier(),
    );
    await first.load();
    await first.createAccount(name: 'Amina Juma', email: 'amina@example.com');
    await first.setCurrency('USD');
    await first.saveTransaction(
      type: TransactionType.expense,
      amount: 5000,
      categoryId: 'food',
      accountId: 'mpesa',
      date: DateTime.now(),
      note: 'Tea, "special"',
    );
    final bytes = await first.exportBackup();

    final second = AppController(
      repository: AppRepository(),
      notifier: NoopBillNotifier(),
    );
    await second.load();
    await second.importBackup(bytes);
    expect(second.data.profile.name, 'Amina Juma');
    expect(second.data.profile.email, 'amina@example.com');
    expect(second.data.settings.currencyCode, 'USD');
    expect(second.data.settings.pinEnabled, isFalse);
    expect(second.data.transactions.any((tx) => tx.note == 'Tea, "special"'), isTrue);
    expect(totalBalance(second.data), -5000);
    expect(second.data.goals, isEmpty);
    expect(second.data.bills, isEmpty);
  });

  test('logout keeps data and the next sign-in returns to it', () async {
    final controller = AppController(
      repository: AppRepository(),
      notifier: NoopBillNotifier(),
    );
    await controller.load();
    await controller.createAccount(name: 'Amina Juma', email: '');
    await controller.selectTab(ShellTab.budgets);
    await controller.logout();
    expect(controller.data.session.loggedOut, isTrue);

    final returned = AppController(
      repository: AppRepository(),
      notifier: NoopBillNotifier(),
    );
    await returned.load();
    expect(returned.data.profile.onboarded, isTrue);
    expect(returned.data.session.loggedOut, isTrue);
    await returned.enterExisting();
    expect(returned.data.session.loggedOut, isFalse);
    expect(returned.data.session.tab, ShellTab.budgets);
    expect(totalBalance(returned.data), 0);
  });

  test('removing sample data keeps the profile and user entries', () async {
    final controller = AppController(
      repository: AppRepository(),
      notifier: NoopBillNotifier(),
    );
    await controller.load();
    await controller.createAccount(name: 'Amina Juma', email: '');
    await controller.saveTransaction(
      type: TransactionType.income,
      amount: 10000,
      categoryId: 'salary',
      accountId: 'cash',
      date: DateTime.now(),
      note: 'Side work',
    );
    await controller.removeSampleData();
    expect(controller.data.profile.onboarded, isTrue);
    expect(controller.data.transactions, hasLength(1));
    expect(controller.data.transactions.single.note, 'Side work');
    expect(controller.data.goals, isEmpty);
    expect(totalBalance(controller.data), 10000);
  });

  test('the chosen currency is still selected after a restart', () async {
    final first = AppController(
      repository: AppRepository(),
      notifier: NoopBillNotifier(),
    );
    await first.load();
    await first.createAccount(name: 'Amina Juma', email: '');
    await first.setCurrency('USD');
    expect(first.money(1245000), '\$1,245,000');

    final second = AppController(
      repository: AppRepository(),
      notifier: NoopBillNotifier(),
    );
    await second.load();
    expect(second.data.settings.currencyCode, 'USD');
    expect(second.money(1000), '\$1,000');
    expect(currencyFor('nope').code, 'TZS');
  });

  test('an older mobile money account drops the M-Pesa label', () async {
    final repository = AppRepository();
    final first = AppController(
      repository: repository,
      notifier: NoopBillNotifier(),
    );
    await first.load();
    await first.createAccount(name: 'Amina Juma', email: '');
    expect(first.data.accountById('mpesa')?.name, 'Mobile Money');
    final accounts = [
      for (final account in first.data.accounts)
        if (account.id == 'mpesa') account.copyWith(name: 'Mobile Money (M-Pesa)') else account,
    ];
    await repository.save(first.data.copyWith(accounts: accounts));

    final second = AppController(
      repository: repository,
      notifier: NoopBillNotifier(),
    );
    await second.load();
    expect(second.data.accountById('mpesa')?.name, 'Mobile Money');
    expect(second.data.accounts.map((account) => account.name).join(' '), isNot(contains('M-Pesa')));
  });
}
