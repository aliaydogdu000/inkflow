import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:inkflow/l10n/app_localizations.dart';

import '../../../core/theme/app_theme.dart';
import '../../customers/views/customers_screen.dart';
import '../../appointments/views/calendar_screen.dart';
import '../../inbox/views/inbox_screen.dart';
import '../../inventory/views/inventory_screen.dart';
import '../../finance/views/finance_screen.dart';
import '../../settings/views/settings_screen.dart';
import '../../staff/bloc/staff_bloc.dart';
import '../../staff/views/staff_screen.dart';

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
    final staffState = context.watch<StaffBloc>().state;
    final isOwner = staffState is StaffLoaded && staffState.isOwner;

    // Define the destinations with labels and icons. Finance is owner-only
    // (revenue visibility); Staff stays visible to everyone (working-hours
    // list is useful to all), with owner-only actions gated inside the
    // screen itself rather than hiding the whole tab.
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
        label: l10n.navStaff,
        icon: Icons.badge_outlined,
        selectedIcon: Icons.badge_rounded,
      ),
      if (isOwner)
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
      const StaffScreen(),
      if (isOwner) const FinanceScreen(),
      const SettingsScreen(),
    ];

    final selectedIndex = _selectedIndex >= destinations.length
        ? destinations.length - 1
        : _selectedIndex;

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWideScreen = constraints.maxWidth >= 600;

          if (isWideScreen) {
            return Row(
              children: [
                NavigationRail(
                  backgroundColor: colors.surfaceContainerHighest,
                  selectedIndex: selectedIndex,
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
                    index: selectedIndex,
                    children: pages,
                  ),
                ),
              ],
            );
          } else {
            return IndexedStack(
              index: selectedIndex,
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
            selectedIndex: selectedIndex,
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
