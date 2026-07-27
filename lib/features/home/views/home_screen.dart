import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:inkflow/l10n/app_localizations.dart';

import '../../../core/theme/app_theme.dart';
import '../../customers/bloc/customer_bloc.dart';
import '../../customers/views/customers_screen.dart';
import '../../appointments/views/calendar_screen.dart';
import '../../finance/bloc/payment_bloc.dart';
import '../../finance/bloc/reports_bloc.dart';
import '../../inbox/bloc/inbox_bloc.dart';
import '../../inbox/bloc/inbox_event.dart';
import '../../inbox/views/inbox_screen.dart';
import '../../inventory/bloc/inventory_bloc.dart';
import '../../inventory/views/inventory_screen.dart';
import '../../finance/views/finance_screen.dart';
import '../../settings/views/settings_screen.dart';
import '../../staff/bloc/staff_bloc.dart';
import '../../staff/views/staff_screen.dart';
import 'home_dashboard_screen.dart';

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

    // Screens live inside an IndexedStack, so their initState fires only
    // once per session — without these dispatches every tab shows a
    // forever-stale cache (real full-test-run finding: new booking requests
    // never appeared in Inbox, payments never reached the reports overview,
    // cross-device working-hours edits never showed up). Refresh the target
    // tab's data on entry. Calendar (now index 1) is skipped: it manages its
    // own month-scoped reloads, and forcing "now" here would clobber
    // whichever month the user was browsing.
    final staffState = context.read<StaffBloc>().state;
    final isOwner = staffState is StaffLoaded && staffState.isOwner;
    switch (index) {
      case 0:
        context.read<InboxBloc>().add(const LoadRequests());
      case 2:
        context.read<CustomerBloc>().add(const LoadCustomers());
      case 3:
        context.read<InboxBloc>().add(const LoadRequests());
      case 4:
        context.read<InventoryBloc>().add(const LoadInventory());
      case 5:
        context.read<StaffBloc>().add(const LoadArtists());
      case 6:
        if (isOwner) {
          final now = DateTime.now();
          context.read<ReportsBloc>().add(const LoadReports());
          context.read<PaymentBloc>().add(LoadPayments(
                DateTime(now.year, now.month, 1),
                DateTime(now.year, now.month + 1, 0, 23, 59, 59),
              ));
        }
    }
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
        label: l10n.homeTitle,
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard_rounded,
      ),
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
      const HomeDashboardScreen(),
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

          // Phones get at most 5 bottom tabs (7 truncated the labels — real
          // test-run finding): the first 4 destinations stay, the rest move
          // behind a "More" sheet. The wide-screen NavigationRail keeps all
          // destinations.
          final mainTabs = destinations.take(_kPhoneMainTabs).toList();

          return NavigationBar(
            backgroundColor: colors.surfaceContainerHighest,
            indicatorColor: colors.primary.withValues(alpha: 0.2),
            selectedIndex:
                selectedIndex < _kPhoneMainTabs ? selectedIndex : _kPhoneMainTabs,
            onDestinationSelected: (barIndex) {
              if (barIndex < _kPhoneMainTabs) {
                _onDestinationSelected(barIndex);
              } else {
                _showMoreSheet(destinations, selectedIndex);
              }
            },
            destinations: [
              for (final dest in mainTabs)
                NavigationDestination(
                  icon: Icon(dest.icon, color: colors.onSurfaceAt(0.7)),
                  selectedIcon: Icon(dest.selectedIcon, color: colors.primary),
                  label: dest.label,
                ),
              NavigationDestination(
                icon: Icon(Icons.more_horiz_rounded, color: colors.onSurfaceAt(0.7)),
                selectedIcon: Icon(Icons.more_horiz_rounded, color: colors.primary),
                label: l10n.navMore,
              ),
            ],
          );
        },
      ),
    );
  }

  static const _kPhoneMainTabs = 4;

  void _showMoreSheet(
    List<_NavigationDestinationData> destinations,
    int selectedIndex,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final sheetColors = Theme.of(sheetContext).colorScheme;
        return Container(
          decoration: BoxDecoration(
            color: sheetColors.surfaceContainerHighest,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12),
          // Material(transparency) so the ListTiles' ink splashes paint
          // above the decorated Container (guideline checklist item 9).
          child: Material(
            type: MaterialType.transparency,
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = _kPhoneMainTabs; i < destinations.length; i++)
                    ListTile(
                      leading: Icon(
                        i == selectedIndex
                            ? destinations[i].selectedIcon
                            : destinations[i].icon,
                        color: i == selectedIndex
                            ? sheetColors.primary
                            : sheetColors.onSurfaceAt(0.7),
                      ),
                      title: Text(
                        destinations[i].label,
                        style: TextStyle(
                          color: i == selectedIndex
                              ? sheetColors.primary
                              : sheetColors.onSurface,
                          fontWeight: i == selectedIndex
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        _onDestinationSelected(i);
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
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
