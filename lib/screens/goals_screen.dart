import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/ids.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key, required this.onMenu});

  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final palette = context.palette;
    final goals = app.data.goals;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 24),
      children: [
        Row(
          children: [
            const WalletLogo(size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Savings Goals',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: palette.text, fontSize: 26, fontWeight: FontWeight.w700),
              ),
            ),
            AddButton(
              tooltip: 'Add goal',
              onTap: () => _editGoal(context, null),
            ),
            AvatarButton(name: app.data.profile.name, onTap: onMenu),
            const SizedBox(width: 8),
          ],
        ),
        if (goals.isEmpty)
          const EmptyState(
            icon: Icons.flag_rounded,
            title: 'No savings goals',
            message: 'Set a target for an emergency fund, school fees, or anything else.',
          )
        else
          for (final goal in goals)
            Padding(
              padding: const EdgeInsets.only(top: 12, right: 8),
              child: _GoalCard(goal: goal, onTap: () => _editGoal(context, goal)),
            ),
      ],
    );
  }

  Future<void> _editGoal(BuildContext context, SavingsGoal? existing) async {
    final app = context.read<AppController>();
    final name = TextEditingController(text: existing?.name ?? '');
    final target = TextEditingController(
      text: existing == null ? '' : formatMoney(existing.targetAmount),
    );
    final saved = TextEditingController(
      text: existing == null ? '' : formatMoney(existing.savedAmount),
    );
    var date = existing?.targetDate ?? DateTime(DateTime.now().year, 12, 31);
    var icon = existing?.iconKey ?? 'piggy';
    var color = existing?.color ?? 0xFF2F6FED;
    const choices = [
      ('piggy', 0xFFF43F5E),
      ('education', 0xFF2563EB),
      ('phone', 0xFF0EA5E9),
      ('travel', 0xFF7C3AED),
      ('rent', 0xFF16A34A),
      ('health', 0xFFEF4444),
    ];
    final savedForm = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheet) {
            final palette = context.palette;
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      existing == null ? 'New goal' : existing.name,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: palette.text),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: name,
                      decoration: const InputDecoration(labelText: 'Name'),
                    ),
                    const SizedBox(height: 12),
                    AmountField(controller: target, onChanged: (_) {}),
                    const SizedBox(height: 8),
                    Text('Already saved', style: TextStyle(color: palette.muted)),
                    const SizedBox(height: 8),
                    AmountField(controller: saved, onChanged: (_) {}),
                    const SizedBox(height: 8),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Target date'),
                      subtitle: Text(formatDay(date)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: date,
                          firstDate: DateTime.now(),
                          lastDate: DateTime(DateTime.now().year + 20),
                        );
                        if (picked != null) setSheet(() => date = dateOnly(picked));
                      },
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final choice in choices)
                          ChoiceChip(
                            label: Icon(iconForKey(choice.$1), color: Color(choice.$2)),
                            selected: icon == choice.$1,
                            onSelected: (_) => setSheet(() {
                              icon = choice.$1;
                              color = choice.$2;
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: 'Save goal',
                      onPressed: () => Navigator.pop(context, true),
                    ),
                    if (existing != null) ...[
                      TextButton(
                        onPressed: () async {
                          final amountText = await askText(
                            context,
                            title: 'Add to ${existing.name}',
                            label: 'Amount',
                            keyboard: TextInputType.number,
                          );
                          if (amountText == null || !context.mounted) return;
                          final amount = digitsToAmount(amountText);
                          if (amount <= 0) return;
                          await app.contributeToGoal(existing.id, amount);
                          if (context.mounted) Navigator.pop(context, false);
                        },
                        child: const Text('Add contribution'),
                      ),
                      TextButton(
                        onPressed: () async {
                          final ok = await confirmAction(
                            context,
                            title: 'Delete goal?',
                            message: 'This does not change your account balance.',
                            confirmLabel: 'Delete',
                            destructive: true,
                          );
                          if (!ok || !context.mounted) return;
                          await app.deleteGoal(existing.id);
                          if (context.mounted) Navigator.pop(context, false);
                        },
                        child: const Text('Delete goal', style: TextStyle(color: AppColors.expense)),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (savedForm == true) {
      final targetAmount = digitsToAmount(target.text);
      if (name.text.trim().length < 2 || targetAmount <= 0) {
        if (context.mounted) showMessage(context, 'Enter a name and a target amount.');
      } else {
        await app.saveGoal(
          SavingsGoal(
            id: existing?.id ?? newId('goal'),
            name: name.text.trim(),
            targetAmount: targetAmount,
            savedAmount: digitsToAmount(saved.text),
            targetDate: date,
            iconKey: icon,
            color: color,
            sample: false,
          ),
        );
      }
    }
    name.dispose();
    target.dispose();
    saved.dispose();
  }
}

IconData iconForKey(String key) {
  switch (key) {
    case 'education':
      return Icons.school_rounded;
    case 'phone':
      return Icons.smartphone_rounded;
    case 'travel':
      return Icons.flight_rounded;
    case 'rent':
      return Icons.home_rounded;
    case 'health':
      return Icons.favorite_rounded;
    default:
      return Icons.savings_rounded;
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.goal, required this.onTap});

  final SavingsGoal goal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final progress = goal.targetAmount <= 0
        ? 0.0
        : (goal.savedAmount / goal.targetAmount).clamp(0, 1).toDouble();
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
          child: Column(
            children: [
              Row(
                children: [
                  IconBubble(iconKey: goal.iconKey, color: goal.color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          goal.name,
                          style: TextStyle(color: palette.text, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '${context.money(goal.savedAmount)} / ${context.money(goal.targetAmount)}',
                          style: TextStyle(color: palette.muted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${goal.percent}%',
                    style: TextStyle(color: Color(goal.color), fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: palette.field,
                  color: Color(goal.color),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Target date: ${formatDay(goal.targetDate)}',
                  style: TextStyle(color: palette.muted, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
