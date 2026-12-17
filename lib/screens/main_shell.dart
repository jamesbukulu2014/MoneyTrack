import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_nav.dart';
import 'add_transaction_screen.dart';
import 'backup_screen.dart';
import 'bills_screen.dart';
import 'budgets_screen.dart';
import 'goals_screen.dart';
import 'help_screen.dart';
import 'home_screen.dart';
import 'premium_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import 'transactions_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  var _drawerOpen = false;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final page = app.data.session.page;
    final tab = app.data.session.tab;
    final showNav = page != AppPage.add;
    void openMenu() => _scaffoldKey.currentState?.openEndDrawer();
    return PopScope(
      canPop: page == AppPage.none && tab == ShellTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (page != AppPage.none) {
          app.closePage();
        } else if (tab != ShellTab.home) {
          app.selectTab(ShellTab.home);
        }
      },
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: context.palette.background,
        endDrawer: Drawer(
          width: (MediaQuery.sizeOf(context).width * 0.86).clamp(280.0, 360.0).toDouble(),
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          child: const AppDrawer(),
        ),
        onEndDrawerChanged: (open) => setState(() => _drawerOpen = open),
        body: Column(
          children: [
            Expanded(
              child: SafeArea(
                bottom: false,
                child: _page(tab, page, openMenu, app.beginAdd),
              ),
            ),
            if (showNav)
              BottomNav(
                tab: tab,
                moreSelected: _drawerOpen || _morePage(page),
                onTab: app.selectTab,
                onMore: openMenu,
              ),
          ],
        ),
      ),
    );
  }

  bool _morePage(AppPage page) {
    return page == AppPage.bills ||
        page == AppPage.reports ||
        page == AppPage.settings ||
        page == AppPage.backup ||
        page == AppPage.help ||
        page == AppPage.premium;
  }

  Widget _page(ShellTab tab, AppPage page, VoidCallback onMenu, VoidCallback onAdd) {
    if (page == AppPage.add) return const AddTransactionScreen(key: ValueKey('add'));
    if (page == AppPage.bills) return BillsScreen(onMenu: onMenu);
    if (page == AppPage.reports) return ReportsScreen(onMenu: onMenu);
    if (page == AppPage.settings) return SettingsScreen(onMenu: onMenu);
    if (page == AppPage.backup) return const BackupScreen();
    if (page == AppPage.help) return const HelpScreen();
    if (page == AppPage.premium) return const PremiumScreen();
    return switch (tab) {
      ShellTab.home => HomeScreen(onMenu: onMenu, onAdd: onAdd),
      ShellTab.transactions => TransactionsScreen(onMenu: onMenu, onAdd: onAdd),
      ShellTab.budgets => BudgetsScreen(onMenu: onMenu),
      ShellTab.goals => GoalsScreen(onMenu: onMenu),
    };
  }
}
