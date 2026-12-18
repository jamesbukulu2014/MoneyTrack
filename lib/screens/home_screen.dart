import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../logic/finance.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onMenu, required this.onAdd});

  final VoidCallback onMenu;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final data = app.data;
    final palette = context.palette;
    final now = DateTime.now();
    final month = monthRange(now);
    final previous = monthRange(DateTime(now.year, now.month - 1));
    final income = sumTransactions(data.transactions, type: TransactionType.income, range: month);
    final expenses = sumTransactions(
      data.transactions,
      type: TransactionType.expense,
      range: month,
    );
    final previousIncome = sumTransactions(
      data.transactions,
      type: TransactionType.income,
      range: previous,
    );
    final change = percentChange(income, previousIncome);
    final balance = totalBalance(data);
    final remaining = data.settings.monthlyBudget - expenses;
    final todayItems = sortedTransactions(
      data.transactions.where(
        (tx) => tx.type == TransactionType.expense && isSameDay(tx.date, now),
      ),
    );
    final todayTotal = todayItems.fold<int>(0, (sum, tx) => sum + tx.amount);
    final showBanner = data.hasSample && !data.settings.sampleBannerDismissed;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Row(
          children: [
            const WalletLogo(size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'MoneyTrack',
                style: TextStyle(
                  color: palette.text,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            AddButton(onTap: onAdd, tooltip: 'Add transaction'),
            AvatarButton(name: data.profile.name, onTap: onMenu),
          ],
        ),
        if (showBanner) ...[
          const SizedBox(height: 12),
          _SampleBanner(onDismiss: app.dismissSampleBanner),
        ],
        const SizedBox(height: 16),
        _BalanceCard(
          balance: balance,
          change: change,
          obscured: data.settings.obscureBalance,
          onToggle: () => app.setObscureBalance(!data.settings.obscureBalance),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Income',
                amount: income,
                color: AppColors.income,
                background: AppColors.incomeSoft,
                icon: Icons.south_west_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                label: 'Expenses',
                amount: expenses,
                color: AppColors.expense,
                background: AppColors.expenseSoft,
                icon: Icons.north_east_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _RemainingCard(remaining: remaining, budget: data.settings.monthlyBudget, spent: expenses),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: Text(
                "Today's Spending",
                style: TextStyle(
                  color: palette.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              context.money(todayTotal),
              style: TextStyle(color: palette.text, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (todayItems.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Text(
              'No spending yet today.',
              style: TextStyle(color: palette.muted),
            ),
          )
        else
          for (final tx in todayItems)
            _TodayRow(tx: tx, category: data.categoryById(tx.categoryId)),
      ],
    );
  }
}

class _SampleBanner extends StatelessWidget {
  const _SampleBanner({required this.onDismiss});

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: AppColors.primary),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Sample books are on this phone so you can explore. Remove them anytime in Settings.',
              style: TextStyle(height: 1.3, fontSize: 13),
            ),
          ),
          IconButton(
            tooltip: 'Dismiss',
            onPressed: onDismiss,
            icon: const Icon(Icons.close_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.balance,
    required this.change,
    required this.obscured,
    required this.onToggle,
  });

  final int balance;
  final int? change;
  final bool obscured;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4C84FF), Color(0xFF2F6FED)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total Balance',
                  style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
                ),
              ),
              IconButton(
                tooltip: obscured ? 'Show balance' : 'Hide balance',
                onPressed: onToggle,
                icon: Icon(
                  obscured ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              obscured ? context.hiddenMoney : context.money(balance),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
          ),
          if (change != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${formatPercent(change)} vs last month',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.amount,
    required this.color,
    required this.background,
    required this.icon,
  });

  final String label;
  final int amount;
  final Color color;
  final Color background;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: dark ? color.withValues(alpha: 0.15) : background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: color, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              context.money(amount),
              style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _RemainingCard extends StatelessWidget {
  const _RemainingCard({
    required this.remaining,
    required this.budget,
    required this.spent,
  });

  final int remaining;
  final int budget;
  final int spent;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final over = remaining < 0;
    final percent = budgetUsedPercent(spent, budget);
    final progress = budget <= 0 ? 0.0 : (spent / budget).clamp(0, 1).toDouble();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.soft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const IconBubble(iconKey: 'mpesa', color: 0xFF2F6FED, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Remaining Budget',
                  style: TextStyle(color: palette.muted, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  over ? '${context.money(remaining.abs())} over' : context.money(remaining),
                  style: TextStyle(
                    color: over ? AppColors.expense : palette.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: Colors.white,
                    color: over ? AppColors.expense : AppColors.income,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  budget <= 0
                      ? 'Set a monthly budget when you are ready.'
                      : '$percent% of ${context.money(budget)} used',
                  style: TextStyle(color: palette.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TodayRow extends StatelessWidget {
  const _TodayRow({required this.tx, required this.category});

  final MoneyTx tx;
  final Category? category;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          IconBubble(
            iconKey: category?.iconKey ?? 'other',
            color: category?.color ?? 0xFF94A3B8,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              transactionTitle(tx, category),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: palette.text, fontWeight: FontWeight.w700),
            ),
          ),
          Flexible(
            child: Text(
              context.money(tx.amount),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: TextStyle(color: palette.text, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
