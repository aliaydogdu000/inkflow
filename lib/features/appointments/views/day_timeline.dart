import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/appointment_model.dart';

/// Where one appointment sits on the day grid: its time span and which of
/// [laneCount] side-by-side columns it takes in its overlap group.
class TimelineSlot {
  final AppointmentModel appointment;
  final DateTime start;
  final DateTime end;
  final int lane;
  final int laneCount;

  const TimelineSlot({
    required this.appointment,
    required this.start,
    required this.end,
    required this.lane,
    required this.laneCount,
  });
}

/// Lays out a day's appointments: each goes into the first free lane, and
/// every appointment in a cluster of overlaps shares that cluster's lane
/// count, so blocks in a busy hour split the width and quiet hours use all
/// of it. Without a duration an appointment counts as an hour, as in the
/// conflict check.
List<TimelineSlot> layoutDay(List<AppointmentModel> appointments) {
  final items = [
    for (final a in appointments)
      (a, a.appointmentDate, a.endDate ?? a.appointmentDate.add(AppointmentModel.assumedDuration)),
  ]..sort((x, y) => x.$2.compareTo(y.$2));

  final result = <TimelineSlot>[];
  var cluster = <(AppointmentModel, DateTime, DateTime, int)>[];
  DateTime? clusterEnd;
  final laneEnds = <DateTime>[];

  void flush() {
    final count = cluster.isEmpty ? 0 : cluster.map((c) => c.$4).reduce(math.max) + 1;
    for (final c in cluster) {
      result.add(TimelineSlot(
          appointment: c.$1, start: c.$2, end: c.$3, lane: c.$4, laneCount: count));
    }
    cluster = [];
    laneEnds.clear();
  }

  for (final (a, start, end) in items) {
    // A start at or after everything so far ends the overlap group.
    if (clusterEnd != null && !start.isBefore(clusterEnd)) {
      flush();
      clusterEnd = null;
    }
    var lane = laneEnds.indexWhere((e) => !start.isBefore(e));
    if (lane == -1) {
      lane = laneEnds.length;
      laneEnds.add(end);
    } else {
      laneEnds[lane] = end;
    }
    cluster.add((a, start, end, lane));
    if (clusterEnd == null || end.isAfter(clusterEnd)) clusterEnd = end;
  }
  flush();
  return result;
}

/// The selected day as an hour grid with appointment blocks.
class DayTimeline extends StatefulWidget {
  final DateTime day;
  final List<AppointmentModel> appointments;
  final void Function(AppointmentModel) onTap;

  /// Customer name for a block; the card's fallback text otherwise.
  final String Function(AppointmentModel) titleFor;

  const DayTimeline({
    super.key,
    required this.day,
    required this.appointments,
    required this.onTap,
    required this.titleFor,
  });

  static const hourHeight = 64.0;
  static const gutter = 48.0;

  @override
  State<DayTimeline> createState() => _DayTimelineState();
}

class _DayTimelineState extends State<DayTimeline> {
  late final ScrollController _scroll;

  // Business hours by default, widened to fit anything outside them.
  int get _firstHour {
    var h = 9;
    for (final a in widget.appointments) {
      h = math.min(h, a.appointmentDate.hour);
    }
    return h;
  }

  int get _lastHour {
    var h = 21;
    for (final a in widget.appointments) {
      final end = a.endDate ?? a.appointmentDate.add(AppointmentModel.assumedDuration);
      final endHour = end.day != a.appointmentDate.day ? 24 : end.hour + (end.minute > 0 ? 1 : 0);
      h = math.max(h, endHour);
    }
    return math.min(h, 24);
  }

  @override
  void initState() {
    super.initState();
    // Open scrolled to the first appointment (half an hour of lead-in).
    final first = widget.appointments.isEmpty
        ? null
        : widget.appointments
            .map((a) => a.appointmentDate)
            .reduce((x, y) => x.isBefore(y) ? x : y);
    final offset = first == null
        ? 0.0
        : math.max(0.0, (_minutesFromStart(first) - 30) / 60 * DayTimeline.hourHeight);
    _scroll = ScrollController(initialScrollOffset: offset);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  double _minutesFromStart(DateTime t) =>
      ((t.hour - _firstHour) * 60 + t.minute).toDouble();

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final hm = DateFormat.Hm(Localizations.localeOf(context).toString());
    final hours = _lastHour - _firstHour;
    final height = hours * DayTimeline.hourHeight;
    final slots = layoutDay(widget.appointments);
    final now = DateTime.now();
    final isToday = now.year == widget.day.year &&
        now.month == widget.day.month &&
        now.day == widget.day.day;

    return SingleChildScrollView(
      controller: _scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth - DayTimeline.gutter;
            return Stack(
              children: [
                // Hour lines and labels.
                for (var i = 0; i <= hours; i++)
                  Positioned(
                    top: i * DayTimeline.hourHeight,
                    left: 0,
                    right: 0,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: DayTimeline.gutter,
                          child: Transform.translate(
                            offset: const Offset(0, -7),
                            child: Text(
                              i == hours && _firstHour + i == 24
                                  ? ''
                                  : '${(_firstHour + i).toString().padLeft(2, '0')}:00',
                              style: textTheme.bodySmall?.copyWith(color: appColors.faint),
                            ),
                          ),
                        ),
                        Expanded(child: Divider(height: 1, color: appColors.line)),
                      ],
                    ),
                  ),
                for (final s in slots)
                  Positioned(
                    top: _minutesFromStart(s.start) / 60 * DayTimeline.hourHeight,
                    height: math.max(
                      28.0,
                      s.end.difference(s.start).inMinutes / 60 * DayTimeline.hourHeight - 2,
                    ),
                    left: DayTimeline.gutter + width / s.laneCount * s.lane + 2,
                    width: width / s.laneCount - 4,
                    child: _Block(
                      slot: s,
                      title: widget.titleFor(s.appointment),
                      range: '${hm.format(s.start)}–${hm.format(s.end)}',
                      onTap: () => widget.onTap(s.appointment),
                    ),
                  ),
                if (isToday && now.hour >= _firstHour && now.hour < _lastHour)
                  Positioned(
                    top: _minutesFromStart(now) / 60 * DayTimeline.hourHeight,
                    left: DayTimeline.gutter - 4,
                    right: 0,
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                              color: appColors.danger, shape: BoxShape.circle),
                        ),
                        Expanded(child: Container(height: 1.5, color: appColors.danger)),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Block extends StatelessWidget {
  final TimelineSlot slot;
  final String title;
  final String range;
  final VoidCallback onTap;

  const _Block({
    required this.slot,
    required this.title,
    required this.range,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final a = slot.appointment;
    final color = appColors.appointmentStatus(a.status);
    final inactive = a.status == 'cancelled' || a.status == 'no_show';

    return Opacity(
      opacity: inactive ? 0.5 : 1,
      child: Material(
        color: appColors.tint(color),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: color, width: 3)),
            ),
            padding: const EdgeInsets.fromLTRB(8, 4, 6, 4),
            child: LayoutBuilder(
              builder: (context, c) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelLarge,
                  ),
                  // Only when there is room: a 30-minute block shows the
                  // name alone.
                  if (c.maxHeight >= 40)
                    Text(
                      range,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall,
                    ),
                  if (c.maxHeight >= 60 && (a.notes?.isNotEmpty ?? false))
                    Flexible(
                      child: Text(
                        a.notes!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
