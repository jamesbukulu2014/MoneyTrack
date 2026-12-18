import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../logic/finance.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key, required this.onMenu, required this.onAdd});

  final VoidCallback onMenu;
  final VoidCallback onAdd;

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _search = TextEditingController();
  TransactionType? _type;
  String? _categoryId;
  String? _accountId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final data = app.data;
    final palette = context.palette;
    final query = _search.text.trim().toLowerCase();
    final filtered = data.transactions.where((tx) {
      if (_type != null && tx.type != _type) return false;
      if (_categoryId != null && tx.categoryId != _categoryId) return false;
      if (_accountId != null && tx.accountId != _accountId) return false;
      if (query.isEmpty) return true;
      final category = data.categoryById(tx.categoryId)?.name.toLowerCase() ?? '';
      final account = data.accountById(tx.accountId)?.name.toLowerCase() ?? '';
      return category.contains(query) ||
          account.contains(query) ||
          tx.note.toLowerCase().contains(query) ||
          tx.amount.toString().contains(query);
    }).toList();
    final sorted = sortedTransactions(filtered);
    final groups = <String, List<MoneyTx>>{};
    for (final tx in sorted) {
      final key = '${tx.date.year}-${tx.date.month}';
      groups.putIfAbsent(key, () => []).add(tx);
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
          child: Row(
            children: [
              const WalletLogo(size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Transactions',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              AddButton(onTap: widget.onAdd, tooltip: 'Add transaction'),
              AvatarButton(name: data.profile.name, onTap: widget.onMenu),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search transactions...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: palette.field,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: palette.fieldLine, width: 1.4),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(16)),
                      borderSide: BorderSide(color: AppColors.primary, width: 1.8),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: palette.fieldLine, width: 1.4),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Material(
                color: palette.card,
                borderRadius: BorderRadius.circular(14),
                child: IconButton(
                  tooltip: 'Filter',
                  onPressed: () => _openFilters(data),
                  icon: Icon(
                    Icons.tune_rounded,
                    color: _type != null || _categoryId != null || _accountId != null
                        ? AppColors.primary
                        : palette.text,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: sorted.isEmpty
              ? const EmptyState(
                  icon: Icons.receipt_long_rounded,
                  title: 'No transactions',
                  message: 'Add income or an expense, or clear the current search.',
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: [
                    for (final entry in groups.entries) ...[
                      _MonthHeader(transactions: entry.value, month: entry.value.first.date),
                      for (final tx in entry.value)
                        Dismissible(
                          key: ValueKey(tx.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            color: AppColors.expense,
                            child: const Icon(Icons.delete_outline, color: Colors.white),
                          ),
                          confirmDismiss: (_) => confirmAction(
                            context,
                            title: 'Delete transaction?',
                            message: 'You can undo this from the message that appears.',
                            confirmLabel: 'Delete',
                            destructive: true,
                          ),
                          onDismissed: (_) async {
                            final removed = await app.deleteTransaction(tx.id);
                            if (!context.mounted || removed == null) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text('Transaction deleted'),
                                action: SnackBarAction(
                                  label: 'Undo',
                                  onPressed: () => app.restoreTransaction(removed),
                                ),
                              ),
                            );
                          },
                          child: _TxTile(
                            tx: tx,
                            category: data.categoryById(tx.categoryId),
                            onTap: () => app.beginEdit(tx),
                          ),
                        ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  void _setFilterType(
    TransactionType? type,
    void Function(void Function()) setSheet,
    AppData data,
  ) {
    setSheet(() {
      _type = type;
      if (_categoryId == null || type == null) return;
      final category = data.categoryById(_categoryId!);
      final kind = type == TransactionType.income ? CategoryKind.income : CategoryKind.expense;
      if (category?.kind != kind) _categoryId = null;
    });
  }

  List<Category> _filterCategories(AppData data) {
    if (_type == TransactionType.income) return categoriesFor(data, CategoryKind.income);
    if (_type == TransactionType.expense) return categoriesFor(data, CategoryKind.expense);
    return [
      ...categoriesFor(data, CategoryKind.income),
      ...categoriesFor(data, CategoryKind.expense),
    ];
  }

  Future<void> _openFilters(AppData data) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheet) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Filter',
                      style: TextStyle(
                        color: context.palette.text,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        _chip('All', _type == null, () => _setFilterType(null, setSheet, data)),
                        _chip('Income', _type == TransactionType.income, () {
                          _setFilterType(TransactionType.income, setSheet, data);
                        }),
                        _chip('Expense', _type == TransactionType.expense, () {
                          _setFilterType(TransactionType.expense, setSheet, data);
                        }),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String?>(
                      value: _categoryId,
                      menuMaxHeight: 320,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('All categories')),
                        for (final category in _filterCategories(data))
                          DropdownMenuItem(
                            value: category.id,
                            child: Text(
                              _type == null
                                  ? '${category.kind == CategoryKind.income ? 'Income' : 'Expense'} · ${category.name}'
                                  : category.name,
                            ),
                          ),
                      ],
                      onChanged: (value) => setSheet(() => _categoryId = value),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String?>(
                      value: _accountId,
                      decoration: const InputDecoration(labelText: 'Account'),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('All accounts')),
                        for (final account in data.accounts)
                          DropdownMenuItem(value: account.id, child: Text(account.name)),
                      ],
                      onChanged: (value) => setSheet(() => _accountId = value),
                    ),
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: 'Apply',
                      onPressed: () {
                        setState(() {});
                        Navigator.pop(context);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    setState(() {});
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return FilterChip(label: Text(label), selected: selected, onSelected: (_) => onTap());
  }
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({required this.transactions, required this.month});

  final List<MoneyTx> transactions;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final income = sumTransactions(transactions, type: TransactionType.income);
    final expense = sumTransactions(transactions, type: TransactionType.expense);
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            formatMonth(month),
            style: TextStyle(color: palette.text, fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 14,
            children: [
              Text.rich(
                TextSpan(
                  text: 'Income ',
                  style: TextStyle(color: palette.muted),
                  children: [
                    TextSpan(
                      text: context.money(income),
                      style: const TextStyle(color: AppColors.income, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              Text.rich(
                TextSpan(
                  text: 'Expenses ',
                  style: TextStyle(color: palette.muted),
                  children: [
                    TextSpan(
                      text: context.money(expense),
                      style: const TextStyle(color: AppColors.expense, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TxTile extends StatelessWidget {
  const _TxTile({required this.tx, required this.category, required this.onTap});

  final MoneyTx tx;
  final Category? category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final income = tx.type == TransactionType.income;
    final color = income ? AppColors.income : AppColors.expense;
    final named = categoryTakesName(tx.categoryId) && tx.note.trim().isNotEmpty;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: IconBubble(iconKey: category?.iconKey ?? 'other', color: category?.color ?? 0xFF94A3B8),
      title: Text(
        transactionTitle(tx, category),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: palette.text, fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        named
            ? '${category?.name ?? 'Other'} · ${formatDay(tx.date)}'
            : '${income ? 'Income' : 'Expense'} · ${formatDay(tx.date)}',
        style: TextStyle(color: income ? AppColors.income : AppColors.expense),
      ),
      trailing: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 140),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Text(
            context.signedMoney(tx.amount, income: income),
            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }
}
