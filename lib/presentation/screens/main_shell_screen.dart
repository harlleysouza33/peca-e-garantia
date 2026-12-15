import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_localizations.dart';
import '../providers/app_state_provider.dart';
import 'client_history_screen.dart';
import 'home_search_screen.dart';
import 'new_order_screen.dart';
import 'settings_screen.dart';
import 'wallet_screen.dart';

class MainShellScreen extends StatelessWidget {
  const MainShellScreen({super.key});

  Future<void> _handleSystemBack(BuildContext context) async {
    final wentBack = context.read<AppStateProvider>().goBack();
    if (wentBack) {
      return;
    }

    final l10n = context.l10n;
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.exitDialogTitle),
          content: Text(l10n.exitDialogMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.exit),
            ),
          ],
        );
      },
    );

    if (shouldExit == true) {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final currentIndex = context.select<AppStateProvider, int>(
      (state) => state.currentTabIndex,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _handleSystemBack(context);
      },
      child: Scaffold(
        body: IndexedStack(
          index: currentIndex,
          children: const <Widget>[
            HomeSearchScreen(),
            NewOrderScreen(),
            ClientHistoryScreen(),
            WalletScreen(),
            SettingsScreen(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: currentIndex,
          onDestinationSelected: (index) {
            context.read<AppStateProvider>().setTabIndex(index);
          },
          destinations: <NavigationDestination>[
            NavigationDestination(
              icon: const Icon(Icons.search_outlined),
              selectedIcon: const Icon(Icons.search_rounded),
              label: l10n.tabSearch,
            ),
            NavigationDestination(
              icon: const Icon(Icons.add_circle_outline),
              selectedIcon: const Icon(Icons.add_circle_rounded),
              label: l10n.tabNewOrder,
            ),
            NavigationDestination(
              icon: const Icon(Icons.history_outlined),
              selectedIcon: const Icon(Icons.history_rounded),
              label: l10n.tabHistory,
            ),
            NavigationDestination(
              icon: const Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: const Icon(Icons.account_balance_wallet_rounded),
              label: l10n.tabWallet,
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings_rounded),
              label: l10n.tabSettings,
            ),
          ],
        ),
      ),
    );
  }
}
