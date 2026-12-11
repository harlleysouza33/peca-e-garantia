import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/app_state_provider.dart';
import 'client_history_screen.dart';
import 'home_search_screen.dart';
import 'new_order_screen.dart';
import 'settings_screen.dart';

class MainShellScreen extends StatelessWidget {
  const MainShellScreen({super.key});

  Future<void> _handleSystemBack(BuildContext context) async {
    final wentBack = context.read<AppStateProvider>().goBack();
    if (wentBack) {
      return;
    }

    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Sair do aplicativo?'),
          content: const Text('Deseja sair do Peça & Garantia?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Sair'),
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
            SettingsScreen(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: currentIndex,
          onDestinationSelected: (index) {
            context.read<AppStateProvider>().setTabIndex(index);
          },
          destinations: const <NavigationDestination>[
            NavigationDestination(
              icon: Icon(Icons.search_outlined),
              selectedIcon: Icon(Icons.search_rounded),
              label: 'Buscar',
            ),
            NavigationDestination(
              icon: Icon(Icons.add_circle_outline),
              selectedIcon: Icon(Icons.add_circle_rounded),
              label: 'Nova OS',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history_rounded),
              label: 'Histórico',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded),
              label: 'Config',
            ),
          ],
        ),
      ),
    );
  }
}
