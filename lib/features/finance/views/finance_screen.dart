import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../settings/bloc/location_cubit.dart';
import '../export/export_sheet.dart';
import 'audit_log_screen.dart';
import 'expenses_view.dart';
import 'payments_view.dart';
import 'payouts_view.dart';
import 'reports_overview_view.dart';

/// Shell for the Finance tab: an Overview/Payments/Expenses/Payouts
/// segmented switch above an IndexedStack (state and scroll positions survive toggling). The payment
/// list that used to live directly in this file is now PaymentsView; the
/// reports dashboard (Faz 2 item 8) is ReportsOverviewView.
class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  int _selectedView = 0;

  /// Branch filter for every segment; null = all branches.
  String? _locationId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locations = context.watch<LocationCubit>().state;
    // Drop a filter whose branch is gone (deactivated, or down to one).
    final locationId = locations.isMultiLocation &&
            locations.active.any((l) => l.id == _locationId)
        ? _locationId
        : null;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(
          l10n.finance),
        actions: [
          if (locations.isMultiLocation)
            PopupMenuButton<String?>(
              tooltip: l10n.locationLabel,
              icon: Icon(locationId == null
                  ? Icons.storefront_outlined
                  : Icons.store_rounded),
              initialValue: locationId,
              onSelected: (v) => setState(() => _locationId = v),
              itemBuilder: (_) => [
                PopupMenuItem<String?>(value: null, child: Text(l10n.locationAll)),
                for (final l in locations.active)
                  PopupMenuItem<String?>(value: l.id, child: Text(l.name)),
              ],
            ),
          IconButton(
            tooltip: l10n.auditTitle,
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AuditLogScreen()),
            ),
          ),
          IconButton(
            tooltip: l10n.exportTitle,
            icon: const Icon(Icons.ios_share),
            onPressed: () => showFinanceExportSheet(context),
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 4),
          // Four segments, labels only: with icons "Ödemeler" and "Giderler"
          // broke mid-word on a 390pt phone. FittedBox scales a label down
          // on narrower screens instead of wrapping it.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                segments: [
                  for (final (i, label) in [
                    l10n.financeTabOverview,
                    l10n.financeTabPayments,
                    l10n.financeTabExpenses,
                    l10n.financeTabPayouts,
                  ].indexed)
                    ButtonSegment(
                      value: i,
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(label, maxLines: 1, softWrap: false),
                      ),
                    ),
                ],
                selected: {_selectedView},
                onSelectionChanged: (selection) =>
                    setState(() => _selectedView = selection.first),
                showSelectedIcon: false,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: IndexedStack(
              index: _selectedView,
              children: [
                ReportsOverviewView(locationId: locationId),
                PaymentsView(locationId: locationId),
                ExpensesView(locationId: locationId),
                PayoutsView(locationId: locationId),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
