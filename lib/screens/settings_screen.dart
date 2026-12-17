import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/currency.dart';
import '../core/publisher.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.onMenu});

  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final data = app.data;
    final palette = context.palette;
    final currency = currencyFor(data.settings.currencyCode);
    final themeLabel = switch (data.settings.theme) {
      ThemeChoice.system => 'System',
      ThemeChoice.light => 'Light Mode',
      ThemeChoice.dark => 'Dark Mode',
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      children: [
        PageHeader(title: 'Settings', trailing: AvatarButton(name: data.profile.name, onTap: onMenu)),
        ListTile(
          leading: CircleAvatar(
            backgroundColor: AppColors.primary,
            child: Text(data.profile.name.isEmpty ? 'M' : data.profile.name[0].toUpperCase(), style: const TextStyle(color: Colors.white)),
          ),
          title: Text(data.profile.name, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(data.profile.email.isEmpty ? 'Add an email' : data.profile.email),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => _editProfile(context, app),
        ),
        const Divider(),
        _tile(
          context,
          icon: Icons.payments_outlined,
          title: 'Currency',
          subtitle: '${currency.name} · ${currency.code}',
          onTap: () => _pickCurrency(context, app),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.notifications_none_rounded, color: AppColors.primary),
          title: const Text('Notifications'),
          subtitle: const Text('Reminders, Alerts'),
          value: data.settings.notificationsEnabled,
          onChanged: (value) async {
            final ok = await app.setNotifications(value);
            if (!ok && context.mounted) {
              showMessage(context, 'Notification permission was not granted.');
            }
          },
        ),
        _tile(
          context,
          icon: Icons.dark_mode_outlined,
          title: 'Appearance',
          subtitle: themeLabel,
          onTap: () => _pickTheme(context, app),
        ),
        _tile(
          context,
          icon: Icons.cloud_outlined,
          title: 'Data & Backup',
          subtitle: 'Excel workbook (.xlsx)',
          onTap: () => app.openPage(AppPage.backup),
        ),
        _tile(
          context,
          icon: Icons.help_outline_rounded,
          title: 'Help & Support',
          subtitle: 'FAQs, privacy',
          onTap: () => app.openPage(AppPage.help),
        ),
        if (data.hasSample)
          _tile(
            context,
            icon: Icons.delete_sweep_outlined,
            title: 'Remove sample data',
            subtitle: 'Keeps anything you added or edited',
            onTap: () async {
              final ok = await confirmAction(
                context,
                title: 'Remove sample data?',
                message: 'Sample transactions, goals, and reminders are deleted. Your own entries stay.',
                confirmLabel: 'Remove',
                destructive: true,
              );
              if (ok) await app.removeSampleData();
            },
          ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: OutlinedButton.icon(
            onPressed: () async {
              final ok = await confirmAction(
                context,
                title: 'Log out?',
                message: 'Your data stays on this phone. Sign back in from the welcome screen.',
                confirmLabel: 'Log out',
                destructive: true,
              );
              if (ok) await app.logout();
            },
            icon: const Icon(Icons.logout_rounded, color: AppColors.expense),
            label: const Text('Log Out', style: TextStyle(color: AppColors.expense, fontWeight: FontWeight.w800)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.expense),
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text('MoneyTrack $kAppVersion', style: TextStyle(color: palette.muted, fontSize: 12)),
        ),
      ],
    );
  }

  Widget _tile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }

  Future<void> _editProfile(BuildContext context, AppController app) async {
    final name = TextEditingController(text: app.data.profile.name);
    final email = TextEditingController(text: app.data.profile.email);
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
            TextField(controller: email, decoration: const InputDecoration(labelText: 'Email')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (saved == true && name.text.trim().length >= 2) {
      await app.updateProfile(name: name.text, email: email.text);
    } else if (saved == true && context.mounted) {
      showMessage(context, 'Enter your name.');
    }
    name.dispose();
    email.dispose();
  }

  Future<void> _pickCurrency(BuildContext context, AppController app) async {
    final current = app.data.settings.currencyCode;
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        final palette = context.palette;
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.72,
            child: Column(
              children: [
                Text(
                  'Currency',
                  style: TextStyle(color: palette.text, fontSize: 18, fontWeight: FontWeight.w800),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 6, 24, 8),
                  child: Text(
                    'This changes the symbol. Amounts stay as you typed them.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: palette.muted, height: 1.35),
                  ),
                ),
                Expanded(
                  child: ListView(
                    children: [
                      for (final currency in kCurrencies)
                        ListTile(
                          title: Text(currency.name),
                          subtitle: Text('${currency.code} · ${formatAmount(currency.code, 1000)}'),
                          trailing: currency.code == current
                              ? const Icon(Icons.check_rounded, color: AppColors.primary)
                              : null,
                          onTap: () => Navigator.pop(context, currency.code),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (selected != null) await app.setCurrency(selected);
  }

  Future<void> _pickTheme(BuildContext context, AppController app) async {
    final choice = await showModalBottomSheet<ThemeChoice>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: const Text('System'), onTap: () => Navigator.pop(context, ThemeChoice.system)),
            ListTile(title: const Text('Light Mode'), onTap: () => Navigator.pop(context, ThemeChoice.light)),
            ListTile(title: const Text('Dark Mode'), onTap: () => Navigator.pop(context, ThemeChoice.dark)),
          ],
        ),
      ),
    );
    if (choice != null) await app.setTheme(choice);
  }
}
