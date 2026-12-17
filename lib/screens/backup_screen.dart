import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_controller.dart';
import '../widgets/ui.dart';
import 'backup_actions.dart';

class BackupScreen extends StatelessWidget {
  const BackupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        PageHeader(title: 'Data & Backup', onBack: app.closePage),
        const Text(
          'MoneyTrack keeps your books on this phone. Export backup saves an Excel workbook (.xlsx) you can keep in Google Drive, Files, or another app. Import backup reads that same workbook back. Keep the file private.',
        ),
        const SizedBox(height: 20),
        PrimaryButton(
          label: 'Export backup',
          onPressed: () => shareBackup(context, app),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => importBackupFile(context, app),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
          child: const Text('Import backup'),
        ),
        const SizedBox(height: 28),
        const Text(
          'Delete everything',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        const SizedBox(height: 6),
        const Text('This removes the account, transactions, goals, and reminders from this phone.'),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () async {
            final ok = await confirmAction(
              context,
              title: 'Delete all data?',
              message: 'This cannot be undone unless you already exported a backup.',
              confirmLabel: 'Delete all data',
              destructive: true,
            );
            if (!ok || !context.mounted) return;
            final again = await confirmAction(
              context,
              title: 'Delete all data permanently?',
              message: 'MoneyTrack will return to the welcome screen.',
              confirmLabel: 'Delete',
              destructive: true,
            );
            if (again) await app.deleteEverything();
          },
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          child: const Text('Delete all data'),
        ),
      ],
    );
  }
}
