import 'package:flutter/material.dart';
import 'package:inkflow/l10n/app_localizations.dart';

import '../../../core/theme/app_theme.dart';
import '../../customers/views/customers_screen.dart';
import '../../appointments/views/calendar_screen.dart';
import '../../inbox/views/inbox_screen.dart';
import '../../inventory/views/inventory_screen.dart';
import '../../finance/views/finance_screen.dart';
import '../../settings/views/settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  void _onDestinationSelected(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    // Define the destinations with labels and icons
    final destinations = [
      _NavigationDestinationData(
        label: l10n.navCalendar,
        icon: Icons.calendar_month_outlined,
        selectedIcon: Icons.calendar_month_rounded,
      ),
      _NavigationDestinationData(
        label: l10n.navCustomers,
        icon: Icons.people_outline,
        selectedIcon: Icons.people_rounded,
      ),
      _NavigationDestinationData(
        label: l10n.navInbox,
        icon: Icons.inbox_outlined,
        selectedIcon: Icons.inbox_rounded,
      ),
      _NavigationDestinationData(
        label: l10n.navInventory,
        icon: Icons.inventory_2_outlined,
        selectedIcon: Icons.inventory_2_rounded,
      ),
      _NavigationDestinationData(
        label: l10n.navFinance,
        icon: Icons.account_balance_wallet_outlined,
        selectedIcon: Icons.account_balance_wallet_rounded,
      ),
      _NavigationDestinationData(
        label: l10n.navSettings,
        icon: Icons.settings_outlined,
        selectedIcon: Icons.settings_rounded,
      ),
    ];

    final pages = [
      const CalendarScreen(),
      const CustomersScreen(),
      const InboxScreen(),
      const InventoryScreen(),
      const FinanceScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWideScreen = constraints.maxWidth >= 600;

          if (isWideScreen) {
            return Row(
              children: [
                NavigationRail(
                  backgroundColor: colors.surfaceContainerHighest,
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _onDestinationSelected,
                  labelType: NavigationRailLabelType.all,
                  indicatorColor: colors.primary.withValues(alpha: 0.2),
                  selectedIconTheme: IconThemeData(color: colors.primary),
                  unselectedIconTheme:
                      IconThemeData(color: colors.onSurfaceAt(0.7)),
                  selectedLabelTextStyle:
                      TextStyle(color: colors.primary, fontWeight: FontWeight.bold),
                  unselectedLabelTextStyle:
                      TextStyle(color: colors.onSurfaceAt(0.7)),
                  destinations: destinations.map((dest) {
                    return NavigationRailDestination(
                      icon: Icon(dest.icon),
                      selectedIcon: Icon(dest.selectedIcon),
                      label: Text(dest.label),
                    );
                  }).toList(),
                ),
                // Divider
                Container(width: 1, color: colors.onSurfaceAt(0.1)),
                // Main content
                Expanded(
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: pages,
                  ),
                ),
              ],
            );
          } else {
            return IndexedStack(
              index: _selectedIndex,
              children: pages,
            );
          }
        },
      ),
      bottomNavigationBar: LayoutBuilder(
        builder: (context, constraints) {
          final isWideScreen = constraints.maxWidth >= 600;
          if (isWideScreen) {
            return const SizedBox.shrink();
          }

          return NavigationBar(
            backgroundColor: colors.surfaceContainerHighest,
            indicatorColor: colors.primary.withValues(alpha: 0.2),
            selectedIndex: _selectedIndex,
            onDestinationSelected: _onDestinationSelected,
            destinations: destinations.map((dest) {
              return NavigationDestination(
                icon: Icon(dest.icon, color: colors.onSurfaceAt(0.7)),
                selectedIcon: Icon(dest.selectedIcon, color: colors.primary),
                label: dest.label,
              );
            }).toList(),
          );
        },
      ),
    );
  }
}

class _NavigationDestinationData {
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  _NavigationDestinationData({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });
}
