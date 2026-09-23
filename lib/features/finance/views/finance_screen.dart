import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import 'expenses_view.dart';
import 'payments_view.dart';
import 'reports_overview_view.dart';

/// Shell for the Finance tab: an Overview/Payments segmented switch above an
/// IndexedStack (state and scroll positions survive toggling). The payment
/// list that used to live directly in this file is now PaymentsView; the
/// reports dashboard (Faz 2 item 8) is ReportsOverviewView.
class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  int _selectedView = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          l10n.finance,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          const SizedBox(height: 4),
          SegmentedButton<int>(
            segments: [
              ButtonSegment(
                value: 0,
                label: Text(l10n.financeTabOverview),
                icon: const Icon(Icons.insights_rounded, size: 18),
              ),
              ButtonSegment(
                value: 1,
                label: Text(l10n.financeTabPayments),
                icon: const Icon(Icons.receipt_long_rounded, size: 18),
              ),
              ButtonSegment(
                value: 2,
                label: Text(l10n.financeTabExpenses),
                icon: const Icon(Icons.trending_down_rounded, size: 18),
              ),
            ],
            selected: {_selectedView},
            onSelectionChanged: (selection) =>
                setState(() => _selectedView = selection.first),
            showSelectedIcon: false,
          ),
          const SizedBox(height: 8),
          Expanded(
            child: IndexedStack(
              index: _selectedView,
              children: const [
                ReportsOverviewView(),
                PaymentsView(),
                ExpensesView(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
