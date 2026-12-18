import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({super.key});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late TransactionType _type;
  String? _categoryId;
  String? _accountId;
  late DateTime _date;
  String? _editingId;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    final app = context.read<AppController>();
    final draft = app.data.session.draft;
    final expenseCategories = categoriesFor(app.data, CategoryKind.expense);
    final accounts = app.data.accounts;
    _editingId = draft?.editingId;
    _type = draft?.type ?? TransactionType.expense;
    _categoryId = draft?.categoryId ?? (expenseCategories.isEmpty ? null : expenseCategories.first.id);
    _accountId = draft?.accountId ?? (accounts.isEmpty ? null : accounts.first.id);
    _date = draft?.date ?? dateOnly(DateTime.now());
    _amount = TextEditingController(
      text: draft == null || draft.amountDigits.isEmpty ? '' : formatMoney(int.parse(draft.amountDigits)),
    );
    _note = TextEditingController(text: draft?.note ?? '');
    _amount.addListener(_persistDraft);
    _note.addListener(_persistDraft);
  }

  @override
  void dispose() {
    _amount.removeListener(_persistDraft);
    _note.removeListener(_persistDraft);
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final palette = context.palette;
    final categories = categoriesFor(
      app.data,
      _type == TransactionType.income ? CategoryKind.income : CategoryKind.expense,
    );
    final category = app.data.categoryById(_categoryId ?? '');
    final account = app.data.accountById(_accountId ?? '');
    final naming = categoryTakesName(_categoryId ?? '');
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        PageHeader(
          title: _editingId == null ? 'Add Transaction' : 'Edit Transaction',
          onBack: app.closePage,
        ),
        SegmentedControl(
          labels: const ['Expense', 'Income'],
          index: _type == TransactionType.expense ? 0 : 1,
          selectedColors: const [AppColors.expense, AppColors.income],
          onChanged: (index) {
            setState(() {
              _type = index == 0 ? TransactionType.expense : TransactionType.income;
              final next = categoriesFor(
                app.data,
                _type == TransactionType.income ? CategoryKind.income : CategoryKind.expense,
              );
              if (!next.any((item) => item.id == _categoryId)) {
                _categoryId = next.isEmpty ? null : next.first.id;
              }
            });
            _persistDraft();
          },
        ),
        const SizedBox(height: 22),
        Text('Amount', style: TextStyle(color: palette.muted, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        AmountField(controller: _amount, onChanged: (_) => _persistDraft()),
        const SizedBox(height: 18),
        _pickerRow(
          icon: category?.iconKey ?? 'other',
          color: category?.color ?? 0xFF94A3B8,
          label: 'Category',
          value: category?.name ?? 'Choose',
          onTap: () => _pickCategory(categories),
        ),
        _pickerRow(
          icon: 'other',
          color: 0xFF64748B,
          label: 'Date',
          value: formatDay(_date),
          onTap: _pickDate,
        ),
        _pickerRow(
          icon: account?.iconKey ?? 'mpesa',
          color: account?.color ?? 0xFF2F6FED,
          label: 'Account',
          value: account?.name ?? 'Choose',
          onTap: () => _pickAccount(app.data.accounts),
        ),
        const SizedBox(height: 8),
        Text(
          naming
              ? (_type == TransactionType.income ? 'Name this income' : 'Name this expense')
              : 'Note (optional)',
          style: TextStyle(color: palette.muted, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _note,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: naming
                ? (_type == TransactionType.income ? 'e.g. Side work' : 'e.g. Wedding contribution')
                : 'e.g. Lunch with friends',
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
        const SizedBox(height: 24),
        PrimaryButton(
          label: _saving ? 'Saving…' : 'Save Transaction',
          onPressed: _saving ? null : _save,
        ),
        if (_editingId != null) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: _delete,
            child: const Text('Delete transaction', style: TextStyle(color: AppColors.expense)),
          ),
        ],
        if (app.data.session.draft?.hasContent ?? false)
          TextButton(onPressed: _clear, child: const Text('Clear draft')),
      ],
    );
  }

  Widget _pickerRow({
    required String icon,
    required int color,
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    final palette = context.palette;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: IconBubble(iconKey: icon, color: color, size: 42),
      title: Text(label, style: TextStyle(color: palette.muted, fontSize: 12)),
      subtitle: Text(
        value,
        style: TextStyle(color: palette.text, fontWeight: FontWeight.w700, fontSize: 16),
      ),
      trailing: Icon(Icons.chevron_right_rounded, color: palette.muted),
    );
  }

  Future<void> _pickCategory(List<Category> categories) async {
    final app = context.read<AppController>();
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        var query = '';
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final q = query.trim().toLowerCase();
            final visible = q.isEmpty
                ? categories
                : categories.where((category) => category.name.toLowerCase().contains(q)).toList();
            final palette = context.palette;
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
              child: SafeArea(
                child: SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.72,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                        child: TextField(
                          decoration: const InputDecoration(hintText: 'Search categories'),
                          onChanged: (value) => setSheetState(() => query = value),
                        ),
                      ),
                      Expanded(
                        child: ListView(
                          children: [
                            for (final category in visible)
                              ListTile(
                                leading: IconBubble(
                                  iconKey: category.iconKey,
                                  color: category.color,
                                  size: 40,
                                ),
                                title: Text(category.name),
                                subtitle: categoryTakesName(category.id)
                                    ? Text(
                                        category.id == 'other_income'
                                            ? 'Write your own name. It shows on the income.'
                                            : 'Write your own name. It shows on the expense.',
                                        style: TextStyle(color: palette.muted, fontSize: 12),
                                      )
                                    : null,
                                onTap: () => Navigator.pop(context, category.id),
                              ),
                            if (q.isEmpty)
                              ListTile(
                                leading: const Icon(Icons.add_rounded),
                                title: const Text('Add category'),
                                onTap: () async {
                                  final name = await askText(context, title: 'New category', label: 'Name');
                                  if (name == null || name.trim().isEmpty || !context.mounted) return;
                                  await app.addCategory(
                                    name: name,
                                    kind: _type == TransactionType.income
                                        ? CategoryKind.income
                                        : CategoryKind.expense,
                                  );
                                  if (context.mounted) Navigator.pop(context);
                                },
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
    if (selected == null) return;
    setState(() => _categoryId = selected);
    _persistDraft();
  }

  Future<void> _pickAccount(List<LedgerAccount> accounts) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final account in accounts)
                ListTile(
                  leading: IconBubble(iconKey: account.iconKey, color: account.color, size: 40),
                  title: Text(account.name),
                  onTap: () => Navigator.pop(context, account.id),
                ),
            ],
          ),
        );
      },
    );
    if (selected == null) return;
    setState(() => _accountId = selected);
    _persistDraft();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() => _date = dateOnly(picked));
    _persistDraft();
  }

  void _persistDraft() {
    final digits = _amount.text.replaceAll(RegExp(r'[^0-9]'), '');
    context.read<AppController>().saveDraft(
      TxDraft(
        editingId: _editingId,
        type: _type,
        amountDigits: digits,
        categoryId: _categoryId,
        accountId: _accountId,
        date: _date,
        note: _note.text,
      ),
    );
  }

  Future<void> _save() async {
    final amount = digitsToAmount(_amount.text);
    if (amount <= 0) {
      showMessage(context, 'Enter an amount greater than zero.');
      return;
    }
    if (_categoryId == null || _accountId == null) {
      showMessage(context, 'Choose a category and an account.');
      return;
    }
    if (categoryTakesName(_categoryId!) && _note.text.trim().isEmpty) {
      showMessage(
        context,
        _type == TransactionType.income
            ? 'Write what this income was, so it shows in your transactions.'
            : 'Write what this expense was, so it shows in your transactions.',
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await context.read<AppController>().saveTransaction(
        id: _editingId,
        type: _type,
        amount: amount,
        categoryId: _categoryId!,
        accountId: _accountId!,
        date: _date,
        note: _note.text,
      );
    } catch (error) {
      if (mounted) showMessage(context, 'Could not save. $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final id = _editingId;
    if (id == null) return;
    final ok = await confirmAction(
      context,
      title: 'Delete transaction?',
      message: 'This removes it from your balance and reports.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;
    await context.read<AppController>().deleteTransaction(id);
    if (mounted) await context.read<AppController>().clearDraft();
    if (mounted) await context.read<AppController>().closePage();
  }

  Future<void> _clear() async {
    _amount.clear();
    _note.clear();
    setState(() => _editingId = null);
    await context.read<AppController>().clearDraft();
  }
}
