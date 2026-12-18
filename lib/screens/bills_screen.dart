import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/ids.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

class BillsScreen extends StatefulWidget {
  const BillsScreen({super.key, required this.onMenu});

  final VoidCallback onMenu;

  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends State<BillsScreen> {
  var _upcomingOnly = true;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final palette = context.palette;
    final today = dateOnly(DateTime.now());
    final bills = [...app.data.bills]..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    final visible = _upcomingOnly ? bills.where((bill) => !bill.dueDate.isBefore(today)).toList() : bills;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 24),
      children: [
        Row(
          children: [
            const WalletLogo(size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Bill Reminders',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: palette.text, fontSize: 26, fontWeight: FontWeight.w700),
              ),
            ),
            AddButton(tooltip: 'Add reminder', onTap: () => _edit(context, null)),
            AvatarButton(name: app.data.profile.name, onTap: widget.onMenu),
            const SizedBox(width: 8),
          ],
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: SegmentedControl(
            labels: const ['Upcoming', 'All'],
            index: _upcomingOnly ? 0 : 1,
            onChanged: (index) => setState(() => _upcomingOnly = index == 0),
          ),
        ),
        if (!app.data.settings.notificationsEnabled)
          Padding(
            padding: const EdgeInsets.only(top: 12, right: 8),
            child: Text(
              'Turn on notifications in Settings to get a reminder on the due date.',
              style: TextStyle(color: palette.muted, fontSize: 13),
            ),
          ),
        if (visible.isEmpty)
          const EmptyState(
            icon: Icons.notifications_none_rounded,
            title: 'No reminders',
            message: 'Add rent, loans, and subscriptions so they show up before they are due.',
          )
        else
          for (final bill in visible)
            Padding(
              padding: const EdgeInsets.only(top: 12, right: 8),
              child: _BillCard(
                bill: bill,
                overdue: bill.isOverdue(today),
                onTap: () => _edit(context, bill),
                onPaid: () async {
                  await app.markBillPaid(bill);
                  if (context.mounted) {
                    showMessage(context, '${bill.name} marked paid. Expense added.');
                  }
                },
              ),
            ),
      ],
    );
  }

  Future<void> _edit(BuildContext context, BillReminder? existing) async {
    final app = context.read<AppController>();
    final name = TextEditingController(text: existing?.name ?? '');
    final amount = TextEditingController(
      text: existing == null ? '' : formatMoney(existing.amount),
    );
    var date = existing?.dueDate ?? nextMonthlyDate(DateTime(DateTime.now().year, DateTime.now().month, 28), DateTime.now());
    var categoryId = existing?.categoryId ?? 'rent';
    var accountId = existing?.accountId ?? (app.data.accounts.isEmpty ? 'mpesa' : app.data.accounts.first.id);
    var recurring = existing?.recurringMonthly ?? true;
    var icon = existing?.iconKey ?? 'rent';
    var color = existing?.color ?? 0xFFF43F5E;
    const icons = ['rent', 'loan', 'tv', 'internet', 'electricity', 'other'];
    final save = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheet) {
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      existing == null ? 'New reminder' : existing.name,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 12),
                    TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
                    const SizedBox(height: 12),
                    AmountField(controller: amount, onChanged: (_) {}),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Due date'),
                      subtitle: Text(formatDay(date)),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: date,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(DateTime.now().year + 10),
                        );
                        if (picked != null) setSheet(() => date = dateOnly(picked));
                      },
                    ),
                    DropdownButtonFormField<String>(
                      value: app.data.categoryById(categoryId) == null ? null : categoryId,
                      menuMaxHeight: 320,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: [
                        for (final category in categoriesFor(app.data, CategoryKind.expense))
                          DropdownMenuItem(value: category.id, child: Text(category.name)),
                      ],
                      onChanged: (value) {
                        if (value != null) setSheet(() => categoryId = value);
                      },
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: app.data.accountById(accountId) == null ? null : accountId,
                      decoration: const InputDecoration(labelText: 'Pay from'),
                      items: [
                        for (final account in app.data.accounts)
                          DropdownMenuItem(value: account.id, child: Text(account.name)),
                      ],
                      onChanged: (value) {
                        if (value != null) setSheet(() => accountId = value);
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Repeat every month'),
                      value: recurring,
                      onChanged: (value) => setSheet(() => recurring = value),
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final key in icons)
                          ChoiceChip(
                            label: Text(key),
                            selected: icon == key,
                            onSelected: (_) => setSheet(() {
                              icon = key;
                              color = app.data.categoryById(categoryId)?.color ?? color;
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    PrimaryButton(label: 'Save reminder', onPressed: () => Navigator.pop(context, true)),
                    if (existing != null)
                      TextButton(
                        onPressed: () async {
                          final ok = await confirmAction(
                            context,
                            title: 'Delete reminder?',
                            message: 'Past payments already recorded stay in Transactions.',
                            confirmLabel: 'Delete',
                            destructive: true,
                          );
                          if (!ok || !context.mounted) return;
                          await app.deleteBill(existing.id);
                          if (context.mounted) Navigator.pop(context, false);
                        },
                        child: const Text('Delete reminder', style: TextStyle(color: AppColors.expense)),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (save == true && name.text.trim().length >= 2 && digitsToAmount(amount.text) > 0) {
      await app.saveBill(
        BillReminder(
          id: existing?.id ?? newId('bill'),
          name: name.text.trim(),
          amount: digitsToAmount(amount.text),
          dueDate: date,
          categoryId: categoryId,
          accountId: accountId,
          iconKey: icon,
          color: color,
          recurringMonthly: recurring,
          sample: false,
        ),
      );
    } else if (save == true && context.mounted) {
      showMessage(context, 'Enter a name and an amount.');
    }
    name.dispose();
    amount.dispose();
  }
}

class _BillCard extends StatelessWidget {
  const _BillCard({
    required this.bill,
    required this.overdue,
    required this.onTap,
    required this.onPaid,
  });

  final BillReminder bill;
  final bool overdue;
  final VoidCallback onTap;
  final VoidCallback onPaid;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.line),
          ),
          child: Row(
            children: [
              IconBubble(iconKey: bill.iconKey, color: bill.color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(bill.name, style: TextStyle(color: palette.text, fontWeight: FontWeight.w800)),
                    Text(formatDay(bill.dueDate), style: TextStyle(color: palette.muted, fontSize: 13)),
                    Text(context.money(bill.amount), style: TextStyle(color: palette.text, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: overdue ? AppColors.expenseSoft : AppColors.incomeSoft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      overdue ? 'Overdue' : 'Upcoming',
                      style: TextStyle(
                        color: overdue ? AppColors.expense : AppColors.income,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  TextButton(onPressed: onPaid, child: const Text('Mark paid')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
