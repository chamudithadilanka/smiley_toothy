import 'dart:async';
import '../../ads/family_banner.dart';
import 'package:flutter/material.dart';
import '../../service/brush_history.dart';
import '../../l10n/localization_service.dart';
import '../../custom_widgets/routine_page.dart';


const _tones = {
  BrushDayStatus.full: Color(0xff007957),
  BrushDayStatus.partial: Color(0xffa45a00),
  BrushDayStatus.missed: Color(0xffbc3b53),
  BrushDayStatus.pending: Color(0xff3567b6),
  BrushDayStatus.none: routineMuted,
};

class BrushHistoryScreen extends StatefulWidget {
  const BrushHistoryScreen({super.key});
  @override
  State<BrushHistoryScreen> createState() => _BrushHistoryScreenState();
}

class _BrushHistoryScreenState extends State<BrushHistoryScreen> {
  late final _updates = BrushHistory.changes;
  late final AppLifecycleListener _lifecycle;
  late BrushHistory history;
  late DateTime selected;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    history = BrushHistory.read(DateTime.now());
    selected = history.today;
    _updates.addListener(_refresh);
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    _scheduleTick();
  }

  void _scheduleTick() {
    _tick?.cancel();
    final now = DateTime.now();
    _tick = Timer(
      DateTime(
        now.year,
        now.month,
        now.day,
        now.hour,
        now.minute + 1,
      ).difference(now),
      _refresh,
    );
  }

  void _refresh() {
    if (!mounted) return;
    final next = BrushHistory.read(DateTime.now());
    setState(() {
      if (selected == history.today ||
          selected.isBefore(next.start) ||
          selected.isAfter(next.today)) {
        selected = next.today;
      }
      history = next;
    });
    _scheduleTick();
  }

  @override
  void dispose() {
    _tick?.cancel();
    _updates.removeListener(_refresh);
    _lifecycle.dispose();
    super.dispose();
  }

  void _month(int delta) {
    final next = DateTime(selected.year, selected.month + delta);
    setState(() {
      if (DateUtils.isSameMonth(next, history.today)) {
        selected = history.today;
      } else {
        selected = DateTime(next.year, next.month + 1, 0);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = RoutinePalette();
    final rate = history.due == 0 ? 0.0 : history.completed / history.due;
    final month = DateTime(selected.year, selected.month);
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final leading = month.weekday % 7;
    final entries = history.day(selected).sessions;
    final counts = <BrushDayStatus, int>{};
    for (var i = 1; i <= days; i++) {
      final status = history.day(DateTime(month.year, month.month, i)).status;
      counts.update(status, (n) => n + 1, ifAbsent: () => 1);
    }
    final duration =
        MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 240);
    const heading = TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w800,
      color: routineInk,
    );
    Widget streak(String label, IconData icon, Color color, int count) =>
        Expanded(
          child: Row(
            children: [
              RoutineIcon(icon, color),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$count', style: heading.copyWith(fontSize: 20)),
                    Text(
                      context.tr(label),
                      style: const TextStyle(
                        fontSize: 12,
                        color: routineMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

    return RoutinePage(
      palette: palette,
      bottomNavigationBar: const FamilyBanner(placement: AdPlacement.history),
      title: context.tr('brush_history'),
      summary: Row(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: rate),
            duration: duration * 2,
            curve: Curves.easeOutCubic,
            builder:
                (_, v, _) => SizedBox.square(
                  dimension: 82,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: v,
                        strokeWidth: 7,
                        strokeCap: StrokeCap.round,
                        color: const Color(0xff97ffe2),
                        backgroundColor: Colors.white24,
                      ),
                      Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            history.due == 0 ? '—' : '${(100 * v).round()}%',
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
          ),
          const SizedBox(width: 22),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('overall'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  history.due == 0
                      ? context.tr('history_waiting')
                      : localization.format('sessions_done', {
                        'done': history.completed,
                        'total': history.due,
                      }),
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
      children: [
        RoutinePanel(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                streak(
                  'history_current',
                  Icons.local_fire_department_rounded,
                  const Color(0xffd95913),
                  history.streak,
                ),
                const SizedBox(width: 10),
                streak(
                  'history_best',
                  Icons.emoji_events_rounded,
                  const Color(0xff996300),
                  history.best,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        RoutinePanel(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip:
                          MaterialLocalizations.of(
                            context,
                          ).previousMonthTooltip,
                      onPressed:
                          DateUtils.isSameMonth(month, history.start)
                              ? null
                              : () => _month(-1),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Text(
                        localization.date(month, 'MMMM y'),
                        style: heading,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    IconButton(
                      tooltip:
                          MaterialLocalizations.of(context).nextMonthTooltip,
                      onPressed:
                          DateUtils.isSameMonth(month, history.today)
                              ? null
                              : () => _month(1),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                Row(
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              localization.weekday(i, compact: true),
                              style: const TextStyle(
                                color: routineMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                for (var week = 0; week < leading + days; week += 7)
                  Row(
                    children: [
                      for (var i = 0; i < 7; i++)
                        Expanded(
                          child:
                              week + i < leading || week + i >= days + leading
                                  ? const SizedBox.shrink()
                                  : _dateCell(
                                    DateTime(
                                      month.year,
                                      month.month,
                                      week + i - leading + 1,
                                    ),
                                    palette.accent,
                                    duration,
                                  ),
                        ),
                    ],
                  ),
                const SizedBox(height: 12),
                Text(
                  localization.format('history_month_days', {
                    'n': days - (counts[BrushDayStatus.none] ?? 0),
                  }),
                  style: const TextStyle(
                    fontSize: 12,
                    color: routineMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                for (final pair in const [
                  [BrushDayStatus.full, BrushDayStatus.partial],
                  [BrushDayStatus.missed, BrushDayStatus.pending],
                ])
                  Row(
                    children: [
                      for (final status in pair)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.circle,
                                  size: 9,
                                  color: _tones[status],
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    '${context.tr('history_${status.name}')} · ${counts[status] ?? 0}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: routineMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        RoutinePanel(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        localization.date(selected, 'EEE, d MMM y'),
                        style: heading,
                      ),
                    ),
                    if (selected != history.today)
                      Flexible(
                        child: TextButton(
                          onPressed:
                              () => setState(() => selected = history.today),
                          child: Text(
                            context.tr('today_label'),
                            style: TextStyle(color: palette.accent),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (entries.isEmpty)
                  Text(
                    context.tr('no_record'),
                    style: const TextStyle(color: routineMuted),
                  ),
                for (final session in entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        RoutineIcon(
                          switch (session.name) {
                            'Morning' => Icons.wb_sunny_rounded,
                            'Night' => Icons.nightlight_round,
                            _ => Icons.alarm_rounded,
                          },
                          switch (session.name) {
                            'Morning' => const Color(0xffbf6a00),
                            'Night' => const Color(0xff694fd0),
                            _ => palette.accent,
                          },
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                localization.session(session.name),
                                style: heading.copyWith(fontSize: 14),
                              ),
                              if (session.time != null)
                                Text(
                                  localization.time(session.time!),
                                  style: const TextStyle(
                                    color: routineMuted,
                                    fontSize: 13,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            context.tr(
                              session.status == BrushDayStatus.full
                                  ? 'done'
                                  : 'history_${session.status.name}',
                            ),
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 13,
                              color: _tones[session.status],
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        RoutinePanel(
          child: ExpansionTile(
            shape: const Border(),
            collapsedShape: const Border(),
            title: Text(context.tr('total_days'), style: heading),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${history.totalDays}', style: heading),
                const Icon(Icons.unfold_more_rounded),
              ],
            ),
            childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
            children: [
              for (final status in BrushDayStatus.values)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(Icons.circle, size: 10, color: _tones[status]),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(context.tr('history_${status.name}')),
                      ),
                      Text('${history.count(status)}', style: heading),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _dateCell(DateTime date, Color accent, Duration duration) {
    final enabled =
        !date.isBefore(history.start) && !date.isAfter(history.today);
    final chosen = selected == date;
    final status = history.day(date).status;
    final color = _tones[status]!;
    final marked = status != BrushDayStatus.none;
    final label = localization.date(date, 'd MMMM y');
    return Semantics(
      button: enabled,
      selected: chosen,
      enabled: enabled,
      excludeSemantics: true,
      label:
          enabled ? '$label, ${context.tr('history_${status.name}')}' : label,
      child: InkWell(
        key: ValueKey('history-${date.day}'),
        borderRadius: BorderRadius.circular(12),
        onTap: enabled ? () => setState(() => selected = date) : null,
        child: AnimatedContainer(
          duration: duration,
          alignment: Alignment.center,
          margin: const EdgeInsets.all(2),
          height: 40,
          decoration: BoxDecoration(
            color: marked ? color.withValues(alpha: .1) : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              width: 2,
              color: chosen ? accent : Colors.transparent,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${date.day}',
              style: TextStyle(
                color: enabled ? color : const Color(0xffbfc6d6),
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
