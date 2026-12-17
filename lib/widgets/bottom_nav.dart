import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';
import '../theme/app_theme.dart';

class BottomNav extends StatelessWidget {
  const BottomNav({
    super.key,
    required this.tab,
    required this.moreSelected,
    required this.onTab,
    required this.onMore,
  });

  final ShellTab tab;
  final bool moreSelected;
  final ValueChanged<ShellTab> onTab;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.nav,
        border: Border(top: BorderSide(color: palette.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              _item(context, ShellTab.home, Icons.home_outlined, Icons.home_rounded, 'Home'),
              _item(
                context,
                ShellTab.transactions,
                Icons.receipt_long_outlined,
                Icons.receipt_long_rounded,
                'Transactions',
              ),
              _item(
                context,
                ShellTab.budgets,
                Icons.pie_chart_outline_rounded,
                Icons.pie_chart_rounded,
                'Budgets',
              ),
              _item(
                context,
                ShellTab.goals,
                Icons.flag_outlined,
                Icons.flag_rounded,
                'Goals',
              ),
              _more(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(
    BuildContext context,
    ShellTab value,
    IconData idle,
    IconData active,
    String label,
  ) {
    final selected = !moreSelected && tab == value;
    return Expanded(
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTab(value);
        },
        child: _NavLabel(icon: selected ? active : idle, label: label, selected: selected),
      ),
    );
  }

  Widget _more(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onMore();
        },
        child: _NavLabel(
          icon: Icons.menu_rounded,
          label: 'More',
          selected: moreSelected,
        ),
      ),
    );
  }
}

class _NavLabel extends StatelessWidget {
  const _NavLabel({required this.icon, required this.label, required this.selected});

  final IconData icon;
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : context.palette.muted;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 4),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
