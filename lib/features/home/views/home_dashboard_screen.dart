import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/enums/app_currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/turkish_case.dart';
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

    final textTheme = Theme.of(context).textTheme;
    final appColors = AppColors.of(context);
    final studioName = studioState is StudioLoaded ? studioState.studio.name : '';
    final locale = Localizations.localeOf(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        toolbarHeight: 72,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Text(
                _monogram(studioName, locale),
                style: textTheme.titleSmall?.copyWith(color: colors.onPrimary),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    studioName.isEmpty ? l10n.homeTitle : studioName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium,
                  ),
                  Text(l10n.homeWelcome, style: textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat.MMMEd(locale.toLanguageTag()).format(DateTime.now()),
                      style: textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    FutureBuilder<List<AppointmentModel>>(
                      future: _todayAppointmentsFuture,
                      builder: (context, snapshot) {
                        final value = snapshot.hasData ? '${snapshot.data!.length}' : '—';
                        return Text(value, style: textTheme.displayMedium);
                      },
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.dashboardTodayAppointments,
                      style: textTheme.bodyMedium?.copyWith(color: appColors.muted),
                    ),
                    const SizedBox(height: 18),
                    const Divider(),
                    const SizedBox(height: 14),
                    // Wrap, not Row: a six-digit revenue next to a long
                    // Turkish label must never overflow on a 320pt phone.
                    Wrap(
                      spacing: 28,
                      runSpacing: 12,
                      children: [
                        BlocBuilder<PaymentBloc, PaymentState>(
                          builder: (context, state) => _InlineStat(
                            value: state is PaymentLoaded
                                ? formatter.format(state.totalRevenue)
                                : '—',
                            label: l10n.dashboardMonthRevenue,
                          ),
                        ),
                        BlocBuilder<InboxBloc, InboxState>(
                          builder: (context, state) => _InlineStat(
                            value: state is InboxLoaded ? '${state.requests.length}' : '—',
                            label: l10n.dashboardPendingRequests,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Up to two initials of the studio name for the header tile.
  static String _monogram(String name, Locale locale) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final letters = words.take(2).map((w) => w[0]).join();
    return letters.isEmpty ? '·' : toUpperCaseForLocale(letters, locale);
  }
}

class _InlineStat extends StatelessWidget {
  final String value;
  final String label;

  const _InlineStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value, style: textTheme.titleLarge),
        const SizedBox(height: 2),
        Text(label, style: textTheme.bodySmall),
      ],
    );
  }
}
