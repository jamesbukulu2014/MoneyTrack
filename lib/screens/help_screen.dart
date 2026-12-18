import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/publisher.dart';
import '../state/app_controller.dart';
import '../widgets/ui.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        PageHeader(title: 'Help & Support', onBack: app.closePage),
        const _Faq(
          question: 'Where is my data stored?',
          answer:
              'On this phone only. MoneyTrack does not send your balances or transactions to a server.',
        ),
        const _Faq(
          question: 'How do I move to a new phone?',
          answer:
              'Open Settings, Data & Backup, and tap Export backup. That saves an Excel workbook. Move the .xlsx file to the new phone and tap Import backup on the welcome screen or in Data & Backup.',
        ),
        const _Faq(
          question: 'Why are the screens empty?',
          answer:
              'A new account starts with no transactions, goals, or reminders. Add your own from the plus button. Older example books, if this phone still has them, can be removed in Settings.',
        ),
        const _Faq(
          question: 'What if my category is not in the list?',
          answer:
              'Choose Other for an expense, or Other income for money coming in, then write the name. That name is what you see on the transaction. The other everyday categories are already there for salary, business, food, transport, bills, and the rest.',
        ),
        const _Faq(
          question: 'Which currency does MoneyTrack use?',
          answer:
              'Tanzanian shillings to start. Change it in Settings. The symbol updates everywhere, and the numbers stay as you entered them.',
        ),
        const _Faq(
          question: 'Is MoneyTrack free?',
          answer: 'Yes. There are no ads, no subscriptions, and no locked features.',
        ),
        const _Faq(
          question: 'How do bill reminders work?',
          answer:
              'Turn on Notifications in Settings. MoneyTrack schedules a reminder for 9:00 on the due date. Marking a monthly bill paid records an expense and moves the next due date forward.',
        ),
        const SizedBox(height: 12),
        const Text('Privacy', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text(_privacy),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: () => showLicensePage(
            context: context,
            applicationName: 'MoneyTrack',
            applicationVersion: kAppVersion,
          ),
          child: const Text('Open-source licenses'),
        ),
      ],
    );
  }
}

class _Faq extends StatelessWidget {
  const _Faq({required this.question, required this.answer});

  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(question, style: const TextStyle(fontWeight: FontWeight.w700)),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(answer, style: const TextStyle(height: 1.4)),
          ),
        ),
      ],
    );
  }
}

const _privacy = '''
MoneyTrack is published by $kPublisherName.

What stays on your phone
Your name, email, accounts, transactions, budgets, goals, reminders, and settings are stored locally. MoneyTrack does not operate an account server and does not include advertising or analytics.

Backup and reports
Automatic Android backup of this app is turned off. An Excel workbook (.xlsx) is created only when you tap Export backup or Export Excel report. You choose where that file goes. Import backup reads a backup workbook back. MoneyTrack does not upload these files. Treat them as private financial information.

Notifications
If you allow notifications, reminders are scheduled on the device. MoneyTrack does not use them to collect data.

Your choices
You can edit or delete transactions, log out, or delete all data from Settings.
''';
