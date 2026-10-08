import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/enums/app_currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/duration_format.dart';
import '../../../core/widgets/section_label.dart';
import '../../../data/models/change_request_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../settings/bloc/studio_bloc.dart';
import '../../staff/bloc/staff_bloc.dart';
import '../bloc/appointment_bloc.dart';
import '../bloc/change_request_bloc.dart';

/// Pending appointment change requests at the top of the Inbox. The owner
/// approves or rejects; anyone else sees their own requests and can take
/// them back. Renders nothing when there are none.
class ChangeRequestsSection extends StatelessWidget {
  const ChangeRequestsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final pending = context.select<ChangeRequestBloc, List<ChangeRequestModel>>(
        (b) => b.state.pending);
    if (pending.isEmpty) return const SizedBox.shrink();

    return ConstrainedBox(
      // A long queue scrolls inside its own box instead of pushing the
      // booking requests off the screen.
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.45,
      ),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        children: [
          SectionLabel(l10n.changeRequestsTitle),
          const SizedBox(height: 8),
          for (final r in pending)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _ChangeRequestCard(request: r),
            ),
        ],
      ),
    );
  }
}

class _ChangeRequestCard extends StatelessWidget {
  final ChangeRequestModel request;

  const _ChangeRequestCard({required this.request});

  void _decide(BuildContext context, bool approve) {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final appointments = context.read<AppointmentBloc>();
    context.read<ChangeRequestBloc>().add(DecideChangeRequest(
          id: request.id!,
          approve: approve,
          onDone: () {
            final s = appointments.state;
            appointments.add(LoadAppointments(
                s is AppointmentLoaded ? s.focusedDay : DateTime.now()));
            messenger.showSnackBar(SnackBar(
              content: Text(approve
                  ? l10n.changeRequestApproved
                  : l10n.changeRequestRejected),
            ));
          },
        ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final appColors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toString();

    final staff = context.watch<StaffBloc>().state;
    final isOwner = staff is StaffLoaded && staff.isOwner;
    String? requester;
    if (staff is StaffLoaded) {
      for (final a in staff.artists) {
        if (a.userId != null && a.userId == request.requestedBy) {
          requester = a.name;
        }
      }
    }

    final studio = context.watch<StudioBloc>().state;
    final currency =
        studio is StudioLoaded ? studio.studio.currency : AppCurrency.tryLira;
    final money =
        NumberFormat.currency(locale: currency.formatLocale, symbol: currency.symbol);
    final dateFmt = DateFormat.yMMMd(locale).add_Hm();

    String date(DateTime? d) => d == null ? l10n.changeRequestNone : dateFmt.format(d);
    String duration(int? m) =>
        m == null ? l10n.changeRequestNone : formatDurationShort(m, l10n);
    String price(double? p) => p == null ? l10n.changeRequestNone : money.format(p);

    Widget line(String label, String before, String after) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 84,
                child: Text(label, style: textTheme.bodySmall),
              ),
              Expanded(
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(
                      text: before,
                      style: textTheme.bodyMedium?.copyWith(
                        color: appColors.muted,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                    const TextSpan(text: '  →  '),
                    TextSpan(text: after, style: textTheme.titleSmall),
                  ]),
                ),
              ),
            ],
          ),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(request.customerName ?? '', style: textTheme.titleMedium),
            if (requester != null)
              Text(l10n.changeRequestBy(requester), style: textTheme.bodySmall),
            if (request.changesDate)
              line(l10n.changeRequestDate, date(request.oldDate), date(request.newDate)),
            if (request.changesDuration)
              line(l10n.changeRequestDuration, duration(request.oldDuration),
                  duration(request.newDuration)),
            if (request.changesPrice)
              line(l10n.changeRequestPrice, price(request.oldPrice),
                  price(request.newPrice)),
            const SizedBox(height: 12),
            if (isOwner)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _decide(context, false),
                      child: Text(l10n.changeRequestReject),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _decide(context, true),
                      child: Text(l10n.changeRequestApprove),
                    ),
                  ),
                ],
              )
            else
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => context
                      .read<ChangeRequestBloc>()
                      .add(WithdrawChangeRequest(request.id!)),
                  child: Text(l10n.changeRequestWithdraw),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
