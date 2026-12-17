import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/format.dart';
import '../logic/finance.dart';
import '../models/models.dart';
import '../services/backup_service.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';
import 'backup_file.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key, required this.onMenu});

  final VoidCallback onMenu;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  var _trends = false;
  var _year = false;

  int get _months => _year ? 12 : 6;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final data = app.data;
    final palette = context.palette;
    final now = DateTime.now();
    final months = recentMonths(data, now, _months);
    final periodIncome = months.fold<int>(0, (sum, month) => sum + month.income);
    final periodExpense = months.fold<int>(0, (sum, month) => sum + month.expense);
    final periodNet = periodIncome - periodExpense;
    final period = trailingMonths(now, _months);
    final prior = DateRange(
      DateTime(period.start.year, period.start.month - _months),
      period.start,
    );
    final priorNet = sumTransactions(data.transactions, type: TransactionType.income, range: prior) -
        sumTransactions(data.transactions, type: TransactionType.expense, range: prior);
    final netChange = percentChange(periodNet, priorNet);
    final maxY = months.fold<int>(1, (max, month) {
      final higher = month.income > month.expense ? month.income : month.expense;
      return higher > max ? higher : max;
    }).toDouble();
    final slices = spendSlices(data, period);
    final top = slices.isEmpty ? null : (slices.toList()..sort((a, b) => b.amount.compareTo(a.amount))).first;
    final savingsRate = periodIncome == 0 ? 0 : (periodNet * 100 / periodIncome).round();
    final spanLabel = _year ? 'the last year' : 'the last 6 months';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Row(
          children: [
            const WalletLogo(size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Financial Reports',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: palette.text, fontSize: 24, fontWeight: FontWeight.w700),
              ),
            ),
            AvatarButton(name: data.profile.name, onTap: widget.onMenu),
          ],
        ),
        const SizedBox(height: 16),
        SegmentedControl(
          labels: const ['Overview', 'Trends'],
          index: _trends ? 1 : 0,
          onChanged: (index) => setState(() => _trends = index == 1),
        ),
        const SizedBox(height: 12),
        PeriodChips(
          labels: const ['6 months', '1 year'],
          index: _year ? 1 : 0,
          onChanged: (index) => setState(() => _year = index == 1),
        ),
        const SizedBox(height: 18),
        if (!_trends) ...[
          Text('Monthly Summary', style: TextStyle(color: palette.text, fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          SizedBox(
            height: 220,
            child: BarChart(
              BarChartData(
                maxY: maxY * 1.2,
                groupsSpace: _year ? 8 : 14,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => palette.text,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      return BarTooltipItem(
                        formatMoney(rod.toY.round()),
                        const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= months.length) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            formatMonthShort(months[index].month),
                            style: TextStyle(color: palette.muted, fontSize: _year ? 9 : 11),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < months.length; i++)
                    BarChartGroupData(
                      x: i,
                      barsSpace: _year ? 2 : 4,
                      barRods: [
                        BarChartRodData(
                          toY: months[i].income.toDouble(),
                          color: AppColors.income,
                          width: _year ? 5 : 10,
                          borderRadius: BorderRadius.circular(3),
                        ),
                        BarChartRodData(
                          toY: months[i].expense.toDouble(),
                          color: AppColors.primary,
                          width: _year ? 5 : 10,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: const [
              _LegendDot(color: AppColors.income, label: 'Income'),
              SizedBox(width: 16),
              _LegendDot(color: AppColors.primary, label: 'Expenses'),
            ],
          ),
          const SizedBox(height: 16),
          _summaryRow('Total Income', context.money(periodIncome), AppColors.income),
          _summaryRow('Total Expenses', context.money(periodExpense), AppColors.expense),
          const Divider(height: 28),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Net Savings', style: TextStyle(color: palette.muted)),
                    Text(
                      context.money(periodNet),
                      style: TextStyle(color: palette.text, fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              if (netChange != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: (netChange >= 0 ? AppColors.income : AppColors.expense).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${formatPercent(netChange)} vs prior ${_year ? 'year' : '6 months'}',
                    style: TextStyle(
                      color: netChange >= 0 ? AppColors.income : AppColors.expense,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
        ] else ...[
          _insight(
            'Savings rate',
            periodIncome == 0
                ? 'No income recorded for $spanLabel.'
                : 'You kept $savingsRate% of income over $spanLabel.',
          ),
          _insight(
            'Top category',
            top == null
                ? 'No expenses for $spanLabel.'
                : '${top.name} is the largest expense at ${context.money(top.amount)}.',
          ),
          _insight(
            _year ? 'Year net' : 'Six-month net',
            'Across $spanLabel your net is ${context.money(periodNet)}.',
          ),
          const SizedBox(height: 8),
          for (final month in months)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(formatMonth(month.month)),
              subtitle: Text('In ${context.money(month.income)} · Out ${context.money(month.expense)}'),
              trailing: Text(
                context.money(month.net),
                style: TextStyle(
                  color: month.net >= 0 ? AppColors.income : AppColors.expense,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
        const SizedBox(height: 20),
        PrimaryButton(
          label: 'Export Excel report',
          onPressed: () => _export(context),
        ),
      ],
    );
  }

  Widget _summaryRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: TextStyle(color: context.palette.muted))),
          Text(value, style: TextStyle(color: color, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _insight(String title, String body) {
    final palette = context.palette;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: palette.text, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(body, style: TextStyle(color: palette.muted, height: 1.35)),
        ],
      ),
    );
  }

  Future<void> _export(BuildContext context) async {
    final app = context.read<AppController>();
    try {
      final bytes = encodeReport(app.data, now: DateTime.now(), months: _months);
      final file = await backupFile(bytes, name: reportFileName);
      await SharePlus.instance.share(
        ShareParams(
          files: [file],
          subject: 'MoneyTrack report',
          title: 'MoneyTrack report',
        ),
      );
      if (context.mounted) showMessage(context, 'Excel report ready.');
    } catch (error) {
      if (context.mounted) showMessage(context, 'Could not export the report. $error');
    }
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(color: context.palette.muted, fontSize: 12)),
      ],
    );
  }
}
