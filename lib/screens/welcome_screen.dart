import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';
import 'backup_actions.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  var _setup = false;
  var _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final profile = context.read<AppController>().data.profile;
    _name.text = profile.name;
    _email.text = profile.email;
    _setup = profile.name.trim().isNotEmpty && !profile.onboarded;
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: _setup ? _form(palette) : _intro(palette),
          ),
        ),
      ),
    );
  }

  Widget _intro(AppPalette palette) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(28, 36, 28, 24),
      children: [
        const SizedBox(height: 24),
        const Center(child: WalletLogo(size: 88)),
        const SizedBox(height: 28),
        Text(
          'MoneyTrack',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: palette.text,
            fontSize: 34,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Track your money. Control your future.',
          textAlign: TextAlign.center,
          style: TextStyle(color: palette.muted, fontSize: 16),
        ),
        const SizedBox(height: 36),
        _feature(Icons.sync_alt_rounded, 'Track income & expenses'),
        _feature(Icons.flag_rounded, 'Set budgets & goals'),
        _feature(Icons.pie_chart_rounded, 'Get simple reports'),
        _feature(Icons.shield_rounded, 'Secure & offline first'),
        const SizedBox(height: 28),
        PrimaryButton(
          key: const Key('get-started'),
          label: 'Get Started',
          onPressed: () => setState(() => _setup = true),
        ),
        const SizedBox(height: 8),
        TextButton(
          key: const Key('already-have-account'),
          onPressed: _enterExisting,
          child: const Text(
            'I already have an account',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _feature(IconData icon, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: context.palette.text,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _form(AppPalette palette) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => setState(() => _setup = false),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create your account',
            style: TextStyle(
              color: palette.text,
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your books stay on this phone. Sample transactions are added so you can explore, and you can remove them in Settings.',
            style: TextStyle(color: palette.muted, height: 1.4),
          ),
          const SizedBox(height: 24),
          TextFormField(
            key: const Key('name-field'),
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Full name',
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.trim().length < 2) {
                return 'Enter your name';
              }
              return null;
            },
            onChanged: (_) => _rememberDraft(),
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('email-field'),
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email (optional)',
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              final email = value?.trim() ?? '';
              if (email.isEmpty) return null;
              final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
              return ok ? null : 'Enter a valid email';
            },
            onChanged: (_) => _rememberDraft(),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: AppColors.expense)),
          ],
          const SizedBox(height: 24),
          PrimaryButton(
            key: const Key('create-account'),
            label: _saving ? 'Creating…' : 'Create my account',
            onPressed: _saving ? null : _create,
          ),
        ],
      ),
    );
  }

  Future<void> _rememberDraft() async {
    await context.read<AppController>().saveSetupDraft(_name.text, _email.text);
  }

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<AppController>().createAccount(
        name: _name.text,
        email: _email.text,
      );
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not save your account. $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _enterExisting() async {
    final app = context.read<AppController>();
    if (!app.data.profile.onboarded) {
      final import = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('No account on this phone'),
          content: const Text(
            'Create an account, or import a MoneyTrack Excel backup (.xlsx) you exported earlier.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Create account')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Import backup')),
          ],
        ),
      );
      if (!mounted) return;
      if (import == true) {
        await importBackupFile(context, app);
        return;
      }
      setState(() => _setup = true);
      return;
    }
    await app.enterExisting();
  }
}
