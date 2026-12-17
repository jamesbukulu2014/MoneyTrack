import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

class PremiumScreen extends StatelessWidget {
  const PremiumScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final palette = context.palette;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        PageHeader(title: 'MoneyTrack', onBack: app.closePage),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.goldSoft,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.workspace_premium_rounded, color: Color(0xFFE0A106), size: 36),
              SizedBox(height: 10),
              Text(
                'This app is free',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xFF3F2A00)),
              ),
              SizedBox(height: 8),
              Text(
                'Tracking, budgets, goals, reports, reminders, and Excel backup are all included. There is nothing to buy.',
                style: TextStyle(color: Color(0xFF7A4E00), height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final item in const [
          'Income and expenses',
          'Budgets and category reports',
          'Savings goals',
          'Bill reminders',
          'Excel export and import',
        ])
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.check_circle_rounded, color: AppColors.income),
            title: Text(item, style: TextStyle(color: palette.text, fontWeight: FontWeight.w600)),
          ),
      ],
    );
  }
}
