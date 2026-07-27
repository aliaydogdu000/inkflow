import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/enums/app_currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../data/models/appointment_model.dart';
import '../../../data/repositories/appointment_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../finance/bloc/payment_bloc.dart';
import '../../inbox/bloc/inbox_bloc.dart';
import '../../inbox/bloc/inbox_event.dart';
import '../../inbox/bloc/inbox_state.dart';
import '../../settings/bloc/studio_bloc.dart';

/// "Today at a glance" landing screen (new tab 0): today's appointment
/// count, this month's revenue, pending booking-request count. Deliberately
/// does NOT touch the shared AppointmentBloc/ReportsBloc period state —
/// both are also driven by user-browsable UI on other tabs (Calendar's
/// browsed month, Reports' period selector), and forcing them to "today"/
/// "this month" here would silently reset what the user was looking at
/// there. Today's count uses a direct, independent repository fetch;
/// revenue reuses PaymentBloc, which the Payments tab already always keeps
/// pinned to the current month (no period selector to clobber there).
class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  late Future<List<AppointmentModel>> _todayAppointmentsFuture;

  @override
  void initState() {
    super.initState();
    _loadTodayAppointments();
    if (context.read<PaymentBloc>().state is! PaymentLoaded) {
      _dispatchLoadPayments();
    }
    context.read<InboxBloc>().add(const LoadRequests());
  }

  void _loadTodayAppointments() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1)).subtract(const Duration(seconds: 1));
    _todayAppointmentsFuture =
        context.read<AppointmentRepository>().fetchAppointmentsLean(start, end);
  }

  void _dispatchLoadPayments() {
    final now = DateTime.now();
    context.read<PaymentBloc>().add(LoadPayments(
          DateTime(now.year, now.month, 1),
          DateTime(now.year, now.month + 1, 0, 23, 59, 59),
        ));
  }

  Future<void> _refresh() async {
    setState(_loadTodayAppointments);
    _dispatchLoadPayments();
    context.read<InboxBloc>().add(const LoadRequests());
    await Future.wait([
      _todayAppointmentsFuture,
      context.read<PaymentBloc>().stream.firstWhere(
          (s) => s is PaymentLoaded || s is PaymentError),
      context.read<InboxBloc>().stream.firstWhere(
          (s) => s is InboxLoaded || s is InboxError),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final studioState = context.watch<StudioBloc>().state;
    final currency =
        studioState is StudioLoaded ? studioState.studio.currency : AppCurrency.tryLira;
    final formatter =
        NumberFormat.currency(locale: currency.formatLocale, symbol: currency.symbol);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(l10n.homeTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              l10n.homeWelcome,
              style: TextStyle(color: colors.onSurfaceAt(0.7), fontSize: 15),
            ),
            const SizedBox(height: 16),
            FutureBuilder<List<AppointmentModel>>(
              future: _todayAppointmentsFuture,
              builder: (context, snapshot) {
                final value = snapshot.hasData ? '${snapshot.data!.length}' : '—';
                return StatCard(
                  accent: colors.primary,
                  title: l10n.dashboardTodayAppointments,
                  value: value,
                );
              },
            ),
            const SizedBox(height: 12),
            // No crossAxisAlignment.stretch here — this Row is a direct
            // ListView child, which gives it unbounded height, and stretch
            // demands infinite height in that case (throws every frame and
            // blanks the whole body). Both StatCards already share the same
            // intrinsic height since they render identical content shapes.
            Row(
              children: [
                Expanded(
                  child: BlocBuilder<PaymentBloc, PaymentState>(
                    builder: (context, state) {
                      final value = state is PaymentLoaded
                          ? formatter.format(state.totalRevenue)
                          : '—';
                      return StatCard(
                        accent: colors.secondary,
                        title: l10n.dashboardMonthRevenue,
                        value: value,
                        compact: true,
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: BlocBuilder<InboxBloc, InboxState>(
                    builder: (context, state) {
                      final value = state is InboxLoaded ? '${state.requests.length}' : '—';
                      return StatCard(
                        accent: const Color(0xFF9575CD),
                        title: l10n.dashboardPendingRequests,
                        value: value,
                        compact: true,
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
