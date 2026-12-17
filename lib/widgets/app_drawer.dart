import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import 'ui.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final palette = context.palette;
    final page = app.data.session.page;
    final tab = app.data.session.tab;
    return Material(
      color: palette.card,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.navy,
            padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 22, 20, 22),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WalletLogo(size: 52, dark: true),
                SizedBox(height: 14),
                Text(
                  'MoneyTrack',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Track your money. Control your future.',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
              children: [
                _item(
                  context,
                  icon: Icons.home_rounded,
                  label: 'Home',
                  selected: page == AppPage.none && tab == ShellTab.home,
                  onTap: () => _goTab(context, ShellTab.home),
                ),
                _item(
                  context,
                  icon: Icons.receipt_long_rounded,
                  label: 'Transactions',
                  selected: page == AppPage.none && tab == ShellTab.transactions,
                  onTap: () => _goTab(context, ShellTab.transactions),
                ),
                _item(
                  context,
                  icon: Icons.pie_chart_rounded,
                  label: 'Budgets',
                  selected: page == AppPage.none && tab == ShellTab.budgets,
                  onTap: () => _goTab(context, ShellTab.budgets),
                ),
                _item(
                  context,
                  icon: Icons.flag_rounded,
                  label: 'Goals',
                  selected: page == AppPage.none && tab == ShellTab.goals,
                  onTap: () => _goTab(context, ShellTab.goals),
                ),
                _item(
                  context,
                  icon: Icons.bar_chart_rounded,
                  label: 'Reports',
                  selected: page == AppPage.reports,
                  onTap: () => _goPage(context, AppPage.reports),
                ),
                _item(
                  context,
                  icon: Icons.notifications_rounded,
                  label: 'Reminders',
                  selected: page == AppPage.bills,
                  onTap: () => _goPage(context, AppPage.bills),
                ),
                _item(
                  context,
                  icon: Icons.settings_rounded,
                  label: 'Settings',
                  selected: page == AppPage.settings,
                  onTap: () => _goPage(context, AppPage.settings),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.paddingOf(context).bottom + 16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.goldSoft,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.workspace_premium_rounded, color: Color(0xFFE0A106)),
                      SizedBox(width: 8),
                      Text(
                        'MoneyTrack is free',
                        style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF7A4E00)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Every feature is included. No ads and no subscription.',
                    style: TextStyle(color: Color(0xFF8A5A10), height: 1.35, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: 'See what\'s included',
                    color: AppColors.gold,
                    textColor: const Color(0xFF3F2A00),
                    onPressed: () => _goPage(context, AppPage.premium),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _goTab(BuildContext context, ShellTab tab) {
    Navigator.pop(context);
    context.read<AppController>().selectTab(tab);
  }

  void _goPage(BuildContext context, AppPage page) {
    Navigator.pop(context);
    context.read<AppController>().openPage(page);
  }

  Widget _item(
    BuildContext context, {
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final color = selected ? AppColors.primary : context.palette.text;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        selected: selected,
        selectedTileColor: AppColors.primary.withValues(alpha: 0.1),
        leading: Icon(icon, color: color),
        title: Text(
          label,
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
        onTap: onTap,
      ),
    );
  }
}
