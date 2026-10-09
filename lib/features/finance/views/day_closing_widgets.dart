import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/enums/payment_method.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_label.dart';
import '../../../data/models/day_closing_model.dart';
import '../../../data/models/payment_model.dart';
import '../../../data/repositories/payment_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../settings/bloc/location_cubit.dart';
import '../bloc/day_closing_bloc.dart';

DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Color for a counted-minus-recorded difference: nothing for a match,
/// danger when money is missing, warning when there is more than recorded
/// (usually a payment that was never entered).
Color? _differenceColor(BuildContext context, double? difference) {
  if (difference == null || difference.abs() < 0.005) return null;
  final colors = AppColors.of(context);
  return difference < 0 ? colors.danger : colors.warning;
}

String _signed(NumberFormat formatter, double value) {
  if (value.abs() < 0.005) return formatter.format(0);
  return value > 0 ? '+${formatter.format(value)}' : formatter.format(value);
}

/// One-line card on the Payments tab: whether today is closed, and the way
/// into closing it or reading past closings.
///
/// With branches every branch closes its own till: [locationId] is the
/// Finance branch filter; with none selected the card counts how many
/// branches have closed today.
class DayClosingCard extends StatefulWidget {
  final NumberFormat formatter;
  final LocationState locations;
  final String? locationId;

  const DayClosingCard({
    super.key,
    required this.formatter,
    this.locations = const LocationState(),
    this.locationId,
  });

  @override
  State<DayClosingCard> createState() => _DayClosingCardState();
}

class _DayClosingCardState extends State<DayClosingCard> {
  @override
  void initState() {
    super.initState();
    context.read<DayClosingBloc>().add(const LoadDayClosings());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final appColors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    final locations = widget.locations;
    final multi = locations.isMultiLocation;
    final locationId = multi ? widget.locationId : null;
    // All branches at once: closed only when every branch is.
    final perBranch = multi && locationId == null;

    return BlocBuilder<DayClosingBloc, DayClosingState>(
      builder: (context, state) {
        final now = DateTime.now();
        final loaded = state is DayClosingLoaded ? state : null;
        final closedBranches = !perBranch || loaded == null
            ? const <String>[]
            : [
                for (final l in locations.active)
                  if (loaded.forDay(now, locationId: l.id) != null) l.id!,
              ];
        final today = perBranch
            ? null
            : loaded?.forDay(now, locationId: locationId);
        final allClosed =
            perBranch && closedBranches.length == locations.active.length;
        final status = state is DayClosingError
            ? state.message
            : perBranch
                ? l10n.dayClosingBranchesClosed(
                    closedBranches.length, locations.active.length)
                : today == null
                    ? l10n.dayClosingOpenToday
                    : l10n.dayClosingClosedToday(
                        _signed(widget.formatter, today.totalDifference));
        final closed = today != null || allClosed;
        // The close button opens the first branch still open.
        final String? closeFor = perBranch
            ? locations.active
                .map((l) => l.id)
                .firstWhere((id) => !closedBranches.contains(id),
                    orElse: () => locations.active.first.id)
            : locationId;

        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => showDayClosingHistory(context, widget.formatter,
                locations: locations),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
              child: Row(
                children: [
                  Icon(
                    closed ? Icons.lock_outline : Icons.lock_open_outlined,
                    size: 20,
                    color: closed ? appColors.success : appColors.muted,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.dayClosingTitle, style: textTheme.titleSmall),
                        Text(
                          status,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: today == null
                                ? null
                                : _differenceColor(context, today.totalDifference),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () => showCloseDaySheet(
                        context, DateTime.now(), widget.formatter,
                        locations: locations, locationId: closeFor),
                    child: Text(l10n.dayClosingClose),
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

/// Opens the close-day form for [day]. If that day is already closed the
/// sheet shows the closing instead, with the option to delete it.
Future<void> showCloseDaySheet(
  BuildContext context,
  DateTime day,
  NumberFormat formatter, {
  LocationState locations = const LocationState(),
  String? locationId,
  // From the history: [locationId] is that closing's, null included (a
  // whole-studio closing from before branches), not a default to fill in.
  bool exactLocation = false,
}) {
  final bloc = context.read<DayClosingBloc>();
  final payments = context.read<PaymentRepository>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => BlocProvider.value(
      value: bloc,
      child: _CloseDaySheet(
        initialDay: _dayOnly(day),
        payments: payments,
        formatter: formatter,
        locations: locations,
        initialLocationId: locationId,
        exactLocation: exactLocation,
      ),
    ),
  );
}

Future<void> showDayClosingHistory(
  BuildContext context,
  NumberFormat formatter, {
  LocationState locations = const LocationState(),
}) {
  final bloc = context.read<DayClosingBloc>();
  final payments = context.read<PaymentRepository>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => MultiRepositoryProvider(
      providers: [RepositoryProvider<PaymentRepository>.value(value: payments)],
      child: BlocProvider.value(
        value: bloc,
        child: _ClosingHistorySheet(formatter: formatter, locations: locations),
      ),
    ),
  );
}

class _CloseDaySheet extends StatefulWidget {
  final DateTime initialDay;
  final PaymentRepository payments;
  final NumberFormat formatter;
  final LocationState locations;
  final String? initialLocationId;
  final bool exactLocation;

  const _CloseDaySheet({
    required this.initialDay,
    required this.payments,
    required this.formatter,
    required this.locations,
    this.initialLocationId,
    this.exactLocation = false,
  });

  @override
  State<_CloseDaySheet> createState() => _CloseDaySheetState();
}

class _CloseDaySheetState extends State<_CloseDaySheet> {
  late DateTime _day;
  late Future<List<PaymentModel>> _paymentsFuture;

  /// Branch being closed; null without branches (the whole studio). An old
  /// whole-studio closing opened from the history keeps null.
  late String? _locationId =
      widget.locations.isMultiLocation && !widget.exactLocation
          ? widget.initialLocationId ?? widget.locations.active.first.id
          : widget.initialLocationId;
  final _counted = {
    for (final m in PaymentMethod.values) m: TextEditingController(),
  };
  final _note = TextEditingController();

  @override
  void initState() {
    super.initState();
    _setDay(widget.initialDay);
  }

  void _setDay(DateTime day) {
    _day = day;
    _paymentsFuture = widget.payments.fetchPayments(
      day,
      DateTime(day.year, day.month, day.day, 23, 59, 59),
    );
  }

  @override
  void dispose() {
    for (final c in _counted.values) {
      c.dispose();
    }
    _note.dispose();
    super.dispose();
  }

  /// Blank means "not counted". Turkish keyboards give a decimal comma.
  double? _parse(PaymentMethod m) {
    final raw = _counted[m]!.text.trim().replaceAll(',', '.');
    return raw.isEmpty ? null : double.tryParse(raw);
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(DateTime.now().year - 1),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _setDay(_dayOnly(picked)));
  }

  void _save(Map<PaymentMethod, double> expected) {
    final counted = <PaymentMethod, double>{};
    for (final m in PaymentMethod.values) {
      final v = _parse(m);
      if (v != null) counted[m] = v;
    }
    context.read<DayClosingBloc>().add(SaveDayClosing(DayClosingModel(
          closingDate: _day,
          expected: expected,
          counted: counted,
          note: _note.text.trim(),
          locationId: _locationId,
        )));
    Navigator.of(context).pop();
  }

  Future<void> _delete(DayClosingModel closing) async {
    final l10n = AppLocalizations.of(context)!;
    final bloc = context.read<DayClosingBloc>();
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(l10n.dayClosingDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || closing.id == null) return;
    bloc.add(DeleteDayClosing(closing.id!));
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toString();
    final formatter = widget.formatter;

    final blocState = context.watch<DayClosingBloc>().state;
    final existing = blocState is DayClosingLoaded
        ? blocState.forDay(_day, locationId: _locationId)
        : null;
    final locations = widget.locations;
    final showBranch = locations.isMultiLocation &&
        (_locationId == null || locations.active.any((l) => l.id == _locationId));

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        ),
        // Three amount fields and a note: scrollable from the start so the
        // save button stays reachable with the keyboard up.
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.dayClosingTitle,
                style: textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Center(
                child: TextButton.icon(
                  onPressed: existing == null ? _pickDay : null,
                  icon: const Icon(Icons.calendar_today_outlined, size: 16),
                  label: Text(DateFormat.yMMMMEEEEd(locale).format(_day)),
                ),
              ),
              if (showBranch && _locationId != null) ...[
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _locationId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.locationLabel),
                  items: [
                    for (final l in locations.active)
                      DropdownMenuItem(value: l.id, child: Text(l.name)),
                  ],
                  onChanged: (v) => setState(() => _locationId = v),
                ),
              ] else if (_locationId != null) ...[
                // A deactivated branch's closing, opened from the history.
                Text(
                  locations.nameOf(_locationId) ?? '',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium,
                ),
              ],
              const SizedBox(height: 12),
              if (existing != null)
                _ExistingClosing(
                  closing: existing,
                  formatter: formatter,
                  onDelete: () => _delete(existing),
                )
              else
                FutureBuilder<List<PaymentModel>>(
                  future: _paymentsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Text(
                        snapshot.error.toString(),
                        style: textTheme.bodyMedium?.copyWith(color: colors.error),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final all = snapshot.data!;
                    // A branch's till holds that branch's takings only.
                    final mine = _locationId == null
                        ? all
                        : all.where((p) => p.locationId == _locationId).toList();
                    final expected = DayClosingModel.totalsByMethod(mine);
                    final unassigned = _locationId == null
                        ? 0.0
                        : all
                            .where((p) => p.locationId == null)
                            .fold<double>(0, (s, p) => s + p.amount);
                    return _CountForm(
                      expected: expected,
                      unassigned: unassigned,
                      counted: _counted,
                      note: _note,
                      formatter: formatter,
                      parse: _parse,
                      onChanged: () => setState(() {}),
                      onSave: () => _save(expected),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountForm extends StatelessWidget {
  final Map<PaymentMethod, double> expected;

  /// That day's takings with no branch, which no branch's count includes.
  final double unassigned;
  final Map<PaymentMethod, TextEditingController> counted;
  final TextEditingController note;
  final NumberFormat formatter;
  final double? Function(PaymentMethod) parse;
  final VoidCallback onChanged;
  final VoidCallback onSave;

  const _CountForm({
    required this.expected,
    this.unassigned = 0,
    required this.counted,
    required this.note,
    required this.formatter,
    required this.parse,
    required this.onChanged,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final appColors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    final differences = {
      for (final m in PaymentMethod.values)
        m: parse(m) == null ? null : parse(m)! - (expected[m] ?? 0),
    };
    final anyCounted = differences.values.any((d) => d != null);
    final total = differences.values
        .whereType<double>()
        .fold<double>(0, (a, b) => a + b);
    final invalid = PaymentMethod.values.any((m) =>
        counted[m]!.text.trim().isNotEmpty &&
        (parse(m) == null || parse(m)! < 0));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (unassigned > 0) ...[
          Text(
            l10n.dayClosingUnassigned(formatter.format(unassigned)),
            style: textTheme.bodySmall?.copyWith(color: appColors.warning),
          ),
          const SizedBox(height: 12),
        ],
        for (final m in PaymentMethod.values) ...[
          Row(
            children: [
              Icon(m.icon, size: 16, color: appColors.muted),
              const SizedBox(width: 6),
              Expanded(child: Text(m.localize(l10n), style: textTheme.titleSmall)),
              Flexible(
                child: Text(
                  l10n.dayClosingSystem(formatter.format(expected[m] ?? 0)),
                  textAlign: TextAlign.end,
                  style: textTheme.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            controller: counted[m],
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
            onChanged: (_) => onChanged(),
            decoration: InputDecoration(
              labelText: l10n.dayClosingCounted,
              hintText: l10n.dayClosingCountedHint,
              suffixText: differences[m] == null
                  ? null
                  : differences[m]!.abs() < 0.005
                      ? l10n.dayClosingMatch
                      : _signed(formatter, differences[m]!),
              suffixStyle: textTheme.bodySmall?.copyWith(
                color: _differenceColor(context, differences[m]) ??
                    appColors.success,
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        TextField(
          controller: note,
          decoration: InputDecoration(labelText: l10n.dayClosingNote),
        ),
        if (anyCounted) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(l10n.dayClosingTotalDifference,
                    style: textTheme.titleSmall),
              ),
              Text(
                _signed(formatter, total),
                style: textTheme.titleMedium?.copyWith(
                  color: _differenceColor(context, total),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 24),
        FilledButton(
          onPressed: invalid ? null : onSave,
          child: Text(l10n.dayClosingClose),
        ),
      ],
    );
  }
}

class _ExistingClosing extends StatelessWidget {
  final DayClosingModel closing;
  final NumberFormat formatter;
  final VoidCallback onDelete;

  const _ExistingClosing({
    required this.closing,
    required this.formatter,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (closing.createdAt != null)
          Text(
            l10n.dayClosingAlreadyClosed(
                DateFormat.Hm(locale).format(closing.createdAt!)),
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium,
          ),
        const SizedBox(height: 12),
        ClosingBreakdown(closing: closing, formatter: formatter),
        if (closing.note != null && closing.note!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(closing.note!, style: textTheme.bodySmall),
        ],
        const SizedBox(height: 24),
        OutlinedButton(onPressed: onDelete, child: Text(l10n.dayClosingDelete)),
      ],
    );
  }
}

/// Per-method recorded / counted / difference lines of a closing.
class ClosingBreakdown extends StatelessWidget {
  final DayClosingModel closing;
  final NumberFormat formatter;

  const ClosingBreakdown({
    super.key,
    required this.closing,
    required this.formatter,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final appColors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        for (final m in PaymentMethod.values)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Icon(m.icon, size: 14, color: appColors.muted),
                const SizedBox(width: 6),
                Expanded(child: Text(m.localize(l10n), style: textTheme.bodySmall)),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      closing.counted[m] == null
                          ? formatter.format(closing.expectedFor(m))
                          : '${formatter.format(closing.counted[m]!)}  '
                              '(${_signed(formatter, closing.differenceFor(m)!)})',
                      style: textTheme.bodySmall?.copyWith(
                        color: _differenceColor(context, closing.differenceFor(m)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ClosingHistorySheet extends StatelessWidget {
  final NumberFormat formatter;
  final LocationState locations;

  const _ClosingHistorySheet({
    required this.formatter,
    this.locations = const LocationState(),
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final appColors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toString();

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: BlocBuilder<DayClosingBloc, DayClosingState>(
            builder: (context, state) {
              final closings =
                  state is DayClosingLoaded ? state.closings : const <DayClosingModel>[];
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionLabel(l10n.dayClosingHistory),
                  const SizedBox(height: 8),
                  if (state is DayClosingLoading)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (closings.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        l10n.dayClosingHistoryEmpty,
                        style: textTheme.bodyMedium?.copyWith(color: appColors.muted),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: closings.length,
                        separatorBuilder: (_, __) =>
                            Divider(height: 1, color: appColors.line),
                        itemBuilder: (context, i) {
                          final c = closings[i];
                          final branch = locations.nameOf(c.locationId);
                          return InkWell(
                            onTap: () => showCloseDaySheet(
                                context, c.closingDate, formatter,
                                locations: locations,
                                locationId: c.locationId,
                                exactLocation: true),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          [
                                            DateFormat.yMMMEd(locale).format(c.closingDate),
                                            if (branch != null) branch,
                                          ].join(' · '),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: textTheme.titleSmall,
                                        ),
                                      ),
                                      Text(
                                        _signed(formatter, c.totalDifference),
                                        style: textTheme.titleSmall?.copyWith(
                                          color: _differenceColor(
                                              context, c.totalDifference),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  ClosingBreakdown(closing: c, formatter: formatter),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
