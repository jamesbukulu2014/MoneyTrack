import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../logic/finance.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

class BudgetsScreen extends StatefulWidget {
  const BudgetsScreen({super.key, required this.onMenu});

  final VoidCallback onMenu;

  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  static const _spans = [1, 3, 6, 12];
  var _spanIndex = 0;

  int get _months => _spans[_spanIndex];

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final data = app.data;
    final palette = context.palette;
    final now = DateTime.now();
    final range = _months == 1 ? monthRange(now) : trailingMonths(now, _months);
    final slices = spendSlices(data, range);
    final spent = slices.fold<int>(0, (sum, slice) => sum + slice.amount);
    final budget = data.settings.monthlyBudget * _months;
    final percent = budgetUsedPercent(spent, budget);
    final progress = budget <= 0 ? 0.0 : (spent / budget).clamp(0, 1).toDouble();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Row(
          children: [
            const WalletLogo(size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Budgets & Reports',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: palette.text, fontSize: 24, fontWeight: FontWeight.w700),
              ),
            ),
            AvatarButton(name: data.profile.name, onTap: widget.onMenu),
          ],
        ),
        const SizedBox(height: 16),
        PeriodChips(
          labels: const ['This month', '3 months', '6 months', '1 year'],
          index: _spanIndex,
          onChanged: (index) => setState(() => _spanIndex = index),
        ),
        const SizedBox(height: 20),
        Text(
          'Spending by Category',
          style: TextStyle(color: palette.text, fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 230,
          child: slices.isEmpty
              ? Center(child: Text('No expenses in this period.', style: TextStyle(color: palette.muted)))
              : Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        sectionsSpace: 3,
                        centerSpaceRadius: 68,
                        startDegreeOffset: -90,
                        sections: [
                          for (final slice in slices)
                            PieChartSectionData(
                              value: slice.amount.toDouble(),
                              color: Color(slice.color),
                              radius: 22,
                              showTitle: false,
                            ),
                        ],
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          context.money(spent),
                          style: TextStyle(
                            color: palette.text,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          'Total Expenses',
                          style: TextStyle(color: palette.muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
        for (final slice in slices)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: Color(slice.color), shape: BoxShape.circle),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(slice.name, style: TextStyle(color: palette.text, fontWeight: FontWeight.w600)),
                ),
                Text('${slice.percent}%', style: TextStyle(color: palette.muted)),
                const SizedBox(width: 12),
                Text(context.money(slice.amount), style: TextStyle(color: palette.text, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: palette.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _months == 1
                          ? 'Monthly Budget'
                          : _months == 12
                          ? 'Budget for the year'
                          : 'Budget for $_months months',
                      style: TextStyle(color: palette.text, fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit budget',
                    onPressed: () => _editBudget(app),
                    icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
                  ),
                ],
              ),
              Text(
                '${context.money(spent)} / ${context.money(budget)}',
                style: TextStyle(color: palette.muted),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 10,
                  backgroundColor: palette.field,
                  color: percent > 100 ? AppColors.expense : AppColors.income,
                ),
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '$percent%',
                  style: const TextStyle(color: AppColors.income, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _editBudget(AppController app) async {
    final controller = TextEditingController(text: formatMoney(app.data.settings.monthlyBudget));
    final saved = await showDialog<int>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Monthly budget'),
          content: AmountField(controller: controller, onChanged: (_) {}, autofocus: true),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            TextButton(
              onPressed: () => Navigator.pop(context, digitsToAmount(controller.text)),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (saved == null || saved <= 0 || !mounted) return;
    await app.setBudget(saved);
  }
}
