import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:inkflow/l10n/app_localizations.dart';

import '../../../core/theme/app_theme.dart';
import '../../customers/bloc/customer_bloc.dart';
import '../../customers/views/customers_screen.dart';
import '../../appointments/views/calendar_screen.dart';
import '../../finance/bloc/payment_bloc.dart';
import '../../appointments/bloc/change_request_bloc.dart';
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
        context.read<ChangeRequestBloc>().add(const LoadChangeRequests());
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
                  selectedIndex: selectedIndex,
                  onDestinationSelected: _onDestinationSelected,
                  labelType: NavigationRailLabelType.all,
                  destinations: destinations.map((dest) {
                    return NavigationRailDestination(
                      icon: Icon(dest.icon),
                      selectedIcon: Icon(dest.selectedIcon),
                      label: Text(dest.label),
                    );
                  }).toList(),
                ),
                // Divider
                Container(width: 1, color: AppColors.of(context).line),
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

          return _FloatingNavBar(
            selectedIndex:
                selectedIndex < _kPhoneMainTabs ? selectedIndex : _kPhoneMainTabs,
            onSelected: (barIndex) {
              if (barIndex < _kPhoneMainTabs) {
                _onDestinationSelected(barIndex);
              } else {
                _showMoreSheet(destinations, selectedIndex);
              }
            },
            items: [
              for (final dest in mainTabs) dest,
              _NavigationDestinationData(
                label: l10n.navMore,
                icon: Icons.more_horiz_rounded,
                selectedIcon: Icons.more_horiz_rounded,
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
      builder: (sheetContext) {
        final sheetColors = Theme.of(sheetContext).colorScheme;
        final textTheme = Theme.of(sheetContext).textTheme;
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = _kPhoneMainTabs; i < destinations.length; i++)
                  ListTile(
                    selected: i == selectedIndex,
                    selectedColor: sheetColors.onPrimary,
                    selectedTileColor: sheetColors.primary,
                    leading: Icon(
                      i == selectedIndex
                          ? destinations[i].selectedIcon
                          : destinations[i].icon,
                    ),
                    title: Text(
                      destinations[i].label,
                      style: textTheme.titleSmall?.copyWith(
                        color: i == selectedIndex ? sheetColors.onPrimary : null,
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
        );
      },
    );
  }
}

/// Phone bottom navigation: a floating, hairline-bordered bar; the active
/// tab is a solid ink tile holding both icon and label.
class _FloatingNavBar extends StatelessWidget {
  final List<_NavigationDestinationData> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _FloatingNavBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final appColors = AppColors.of(context);
    final labelStyle = Theme.of(context).textTheme.labelSmall;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: appColors.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: appColors.line),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 24,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: Semantics(
                      selected: i == selectedIndex,
                      button: true,
                      child: Material(
                        color: i == selectedIndex ? colors.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          onTap: () => onSelected(i),
                          child: SizedBox(
                            height: 54,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  i == selectedIndex ? items[i].selectedIcon : items[i].icon,
                                  size: 21,
                                  color: i == selectedIndex ? colors.onPrimary : appColors.muted,
                                ),
                                const SizedBox(height: 4),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 2),
                                  child: Text(
                                    items[i].label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: labelStyle?.copyWith(
                                      color: i == selectedIndex ? colors.onPrimary : appColors.muted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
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
