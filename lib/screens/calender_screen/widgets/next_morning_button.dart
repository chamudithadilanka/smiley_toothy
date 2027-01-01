import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/utils/app_utils.dart';
import '../../../l10n/localization_service.dart';
import '../../../models/schedule_model.dart';
import '../../../notifications/notifications.dart';
import '../../../service/hive_service.dart';

/// Edit only the next morning, leaving today's completed routine intact.
class NextMorningButton extends StatefulWidget {
  const NextMorningButton({
    super.key,
    required this.night,
    required this.accent,
    this.compact = false,
  });

  final ScheduleModel night;
  final Color accent;
  final bool compact;

  @override
  State<NextMorningButton> createState() => _NextMorningButtonState();
}

class _NextMorningButtonState extends State<NextMorningButton> {
  late final _changes = HivService.scheduleBox.listenable();
  bool _saving = false;

  bool _eligible(ScheduleModel night) =>
      night.title == 'Night' &&
      night.isEnabled &&
      night.isCompleted &&
      night.dateKey == AppUtils.dateKey(DateTime.now()) &&
      HivService.peekSchedulesForDate(night.dateKey).contains(night);

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _pick(String dateKey, ScheduleModel? previous) async {
    final night = widget.night;
    if (_saving || !_eligible(night)) return;
    final at = previous == null ? null : BrushReminder.from(previous)?.at;
    final picked = await showTimePicker(
      context: context,
      helpText: context.tr('plan_morning'),
      initialTime:
          at == null
              ? const TimeOfDay(hour: 7, minute: 0)
              : TimeOfDay.fromDateTime(at),
      builder:
          (context, child) => Theme(
            data: Theme.of(context).copyWith(
              colorScheme: ColorScheme.fromSeed(seedColor: widget.accent),
            ),
            child: child!,
          ),
    );
    if (picked == null || !mounted || !_eligible(night)) return;
    if (picked.hour < 5 || picked.hour >= 12) {
      _message(context.tr('morning_range'));
      return;
    }

    // The reminder service usually creates this pair several days ahead.
    final morning =
        HivService.getSchedulesForDate(
          dateKey,
        ).where((s) => s.title == 'Morning').firstOrNull;
    if (morning == null || !morning.isEnabled || morning.isCompleted) return;
    // New days inherit the latest routine time. Keep the normal time after
    // tomorrow even if the device hasn't scheduled its first week yet.
    if (!HivService.schedules.any(
      (s) => s.title == 'Morning' && s.dateKey.compareTo(dateKey) > 0,
    )) {
      final day = DateTime.parse(dateKey);
      HivService.getSchedulesForDate(
        AppUtils.dateKey(DateTime(day.year, day.month, day.day + 1)),
      );
    }
    final old = morning.time;
    setState(() => _saving = true);
    morning.time =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')} AM';
    try {
      await morning.save();
    } catch (_) {
      morning.time = old;
      if (mounted) setState(() => _saving = false);
      _message(localization.t('save_failed'));
      return;
    }
    try {
      await Notifications.scheduleDailyReminders();
      _message(
        '${localization.t('done')} · ${localization.time(morning.time)}',
      );
    } catch (_) {
      _message(localization.t('reminder_failed'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _changes,
    builder: (context, _) {
      if (!_eligible(widget.night)) return const SizedBox.shrink();
      final day = DateTime.parse(widget.night.dateKey);
      final key = AppUtils.dateKey(DateTime(day.year, day.month, day.day + 1));
      final slots = HivService.peekSchedulesForDate(key);
      final morning = slots.where((s) => s.title == 'Morning').firstOrNull;
      if (slots.isNotEmpty &&
          (morning == null || morning.isCompleted || !morning.isEnabled)) {
        return const SizedBox.shrink();
      }
      final title = context.tr('plan_morning');
      final time = morning == null ? null : localization.time(morning.time);
      final edit = _saving ? null : () => _pick(key, morning);
      if (widget.compact) {
        return IconButton.filledTonal(
          tooltip: time == null ? title : '$title · $time',
          visualDensity: VisualDensity.compact,
          onPressed: edit,
          icon: const Icon(Icons.alarm_add_rounded),
        );
      }
      return FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: widget.accent,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          minimumSize: const Size(0, 48),
        ),
        onPressed: edit,
        child: Row(
          children: [
            const Icon(Icons.wb_sunny_rounded, color: Color(0xffef9200)),
            const SizedBox(width: 10),
            Expanded(child: Text(title)),
            if (time != null) ...[
              const SizedBox(width: 6),
              Text(time, style: const TextStyle(fontWeight: FontWeight.w800)),
            ],
            const SizedBox(width: 6),
            const Icon(Icons.edit_rounded, size: 17),
          ],
        ),
      );
    },
  );
}
