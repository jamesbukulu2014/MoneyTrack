import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/app_controller.dart';
import '../widgets/ui.dart';
import 'main_shell.dart';
import 'welcome_screen.dart';

class RootPage extends StatefulWidget {
  const RootPage({super.key});

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<AppController>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final overlay = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: switch (app) {
        _ when !app.ready => const _Splash(),
        _ when app.loadError != null && !app.data.profile.onboarded => _LoadError(message: app.loadError!),
        _ when !app.data.profile.onboarded || app.data.session.loggedOut => const WelcomeScreen(),
        _ => const MainShell(),
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            WalletLogo(size: 84),
            SizedBox(height: 16),
            Text('MoneyTrack', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const WalletLogo(size: 72),
              const SizedBox(height: 16),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              PrimaryButton(
                label: 'Start fresh',
                onPressed: () => context.read<AppController>().deleteEverything(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
