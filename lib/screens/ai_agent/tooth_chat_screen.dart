import 'package:flutter/material.dart';
import '../../color_theme/profile_look.dart';
import '../../core/utils/app_utils.dart';
import '../../custom_widgets/tooth_outfit.dart';
import '../../custom_widgets/routine_page.dart';
import '../../l10n/localization_service.dart';
import '../../models/schedule_model.dart';
import '../../service/dental_health_service.dart';
import '../../service/hive_service.dart';
import '../../service/tooth_rewards.dart';
import '../health_dashboard/health_ui.dart';
import '../health_dashboard/personalized_plans_screen.dart';
import '../home_screen/widgets/animated_tooth.dart';

/// Convert a requested brush time to the format used by stored schedules.
String? chatBrushTime(String message) {
  final time = _parseTime(message);
  if (time == null) return null;
  final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${time.period == DayPeriod.am ? "AM" : "PM"}';
}

TimeOfDay? _parseTime(String message) {
  final text = message.toLowerCase();
  if (!RegExp(
    r'schedule|brush|time|දත් මදි|දත් මැද|කාලසටහන|මතක් කරන්න|වේලාව',
  ).hasMatch(text)) {
    return null;
  }
  final match = RegExp(
    r'(?:^|[^0-9])(\d{1,2})[:.](\d{2})(?!\d)\s*(am|pm)?',
  ).firstMatch(text);
  if (match == null) return null;
  var hour = int.parse(match[1]!);
  final minute = match[2]!;
  if (hour > 23 || int.parse(minute) > 59) return null;
  final pm = RegExp(r'ප\.?\s*ව\.|සවස|හවස|රෑ|රාත්‍රි|රාත්‍රී').hasMatch(text);
  final am = RegExp(r'පෙ\.?\s*ව\.|උදේ|උදෑසන').hasMatch(text);
  final period =
      match[3] ??
      (pm
          ? 'pm'
          : am
          ? 'am'
          : null);
  if (period != null && (hour < 1 || hour > 12)) return null;
  if (period != null) hour = hour % 12 + (period == 'pm' ? 12 : 0);
  return TimeOfDay(hour: hour, minute: int.parse(minute));
}

class FunToothFriendScreen extends StatefulWidget {
  const FunToothFriendScreen({super.key, this.look = ProfileLook.classic});
  final ProfileLook look;
  @override
  State<FunToothFriendScreen> createState() => _FriendState();
}

class _FriendState extends State<FunToothFriendScreen> {
  final _time = TextEditingController();
  String _reply = 'friend_welcome';
  int _joke = 0;
  String? _saved;
  bool _busy = false;
  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  void _tellJoke() => setState(() {
    _reply = 'friend_joke_$_joke';
    _joke = (_joke + 1) % 3;
  });

  String _message(RoutineDay today) {
    if (_reply == 'friend_today') return challengeStatus(today);
    if (_reply == 'chat_scheduled') {
      return localization.format(_reply, {'time': localization.time(_saved!)});
    }
    return localization.t(_reply);
  }

  Future<void> _addTime() async {
    if (_busy) return;
    final time = chatBrushTime('brush ${_time.text.trim()}');
    if (time == null) {
      message(context, 'friend_time_invalid');
      return;
    }
    final key = AppUtils.dateKey(DateTime.now());
    setState(() => _busy = true);
    try {
      // Create the two default routines before adding an optional calendar entry.
      final slots = HivService.getSchedulesForDate(key);
      if (slots.any((slot) => chatBrushTime('brush ${slot.time}') == time)) {
        message(context, 'friend_duplicate');
        return;
      }
      await HivService.saveSchedule(
        ScheduleModel(
          title: 'Custom',
          time: time,
          durationMinutes: 2,
          isEnabled: true,
          dateKey: key,
        ),
      );
      if (!mounted) return;
      FocusScope.of(context).unfocus();
      _time.clear();
      setState(() {
        _saved = time;
        _reply = 'chat_scheduled';
      });
      message(context, 'friend_added');
    } catch (_) {
      if (mounted) message(context, 'save_failed');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickTime(Color accent) async {
    FocusScope.of(context).unfocus();
    final picked = await showTimePicker(
      context: context,
      initialTime: _parseTime('brush ${_time.text}') ?? TimeOfDay.now(),
      helpText: context.tr('friend_time'),
      builder:
          (context, child) => Theme(
            data: Theme.of(context).copyWith(
              colorScheme: ColorScheme.fromSeed(
                seedColor: accent,
                primary: accent,
                onPrimary: Colors.white,
              ),
            ),
            child: child!,
          ),
    );
    if (!mounted || picked == null) return;
    _time.text =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
  }

  Widget _actions(
    BuildContext context,
    RoutineDay today,
    RoutinePalette palette,
  ) {
    const items = [
      ('friend_joke', Icons.sentiment_very_satisfied_rounded),
      ('friend_cheer', Icons.celebration_rounded),
      ('friend_today', Icons.flag_rounded),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final stack =
            box.maxWidth < MediaQuery.textScalerOf(context).scale(260);
        Widget action(String label, IconData icon) {
          final active =
              _reply == label ||
              (label == 'friend_joke' && _reply.startsWith('friend_joke_')) ||
              (label == 'friend_cheer' && _reply.startsWith('cheer_'));
          final color = active ? Colors.white : palette.accent;
          final caption = Text(
            context.tr(label),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: active ? Colors.white : ink,
            ),
          );
          return Semantics(
            selected: active,
            button: true,
            child: Material(
              color: active ? palette.accent : palette.paper,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: ValueKey(label),
                onTap: () {
                  if (label == 'friend_joke') return _tellJoke();
                  setState(
                    () =>
                        _reply =
                            label == 'friend_today'
                                ? label
                                : 'cheer_${today.sessions}',
                  );
                },
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: stack ? 14 : 2,
                    vertical: 12,
                  ),
                  child:
                      stack
                          ? Row(
                            children: [
                              Icon(icon, color: color),
                              const SizedBox(width: 10),
                              Expanded(child: caption),
                              const SizedBox(width: 24),
                            ],
                          )
                          : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(icon, color: color, size: 26),
                              const SizedBox(height: 6),
                              caption,
                            ],
                          ),
                ),
              ),
            ),
          );
        }

        if (stack) {
          return Column(
            children: [
              for (final (label, icon) in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: action(label, icon),
                ),
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (label, icon) in items) ...[
                if (label != 'friend_joke') const SizedBox(width: 8),
                Expanded(child: action(label, icon)),
              ],
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => HealthPage(
    title: 'fun_friend',
    look: widget.look,
    trackRoutine: true,
    content: (context) {
      final today = DentalHealthService.report(days: 1).days.single;
      final rewards = ToothRewards.read();
      final palette = RoutinePalette.forProfile(widget.look, rewards);
      final accent = palette.accent;
      final text = _message(today);
      return [
        Panel(
          child: Column(
            children: [
              SizedBox.square(
                dimension: 140,
                child: PetStyle(
                  hat: rewards.hat,
                  stage: rewards.stage,
                  child: AnimatedTooth(
                    status: ToothStatus.happy,
                    look: widget.look,
                    onTap: _tellJoke,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  Positioned(
                    top: -6,
                    child: Transform.rotate(
                      angle: 0.7854,
                      child: ColoredBox(
                        color: palette.paper,
                        child: const SizedBox.square(dimension: 16),
                      ),
                    ),
                  ),
                  AnimatedSize(
                    duration: motion(context, 220),
                    curve: Curves.easeOutCubic,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: palette.paper,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Semantics(
                        liveRegion: true,
                        child: AnimatedSwitcher(
                          duration: motion(context, 180),
                          child: Text(
                            text,
                            key: ValueKey(text),
                            style: tileTitle.copyWith(height: 1.45),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _actions(context, today, palette),
              const SizedBox(height: 12),
              Divider(height: 1, color: accent.withValues(alpha: .12)),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap:
                    () => openHealthPage(
                      context,
                      DailyChallengesScreen(look: widget.look),
                    ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 14, 0, 10),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.emoji_events_rounded,
                        color: Color(0xffdf8a00),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          context.tr('daily_challenges'),
                          style: tileTitle.copyWith(color: accent),
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: accent),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  RoutineIcon(Icons.edit_calendar_rounded, accent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(context.tr('friend_schedule'), style: heading),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(context.tr('friend_schedule_hint'), style: detail),
              const SizedBox(height: 16),
              TextField(
                controller: _time,
                enabled: !_busy,
                keyboardType: TextInputType.datetime,
                textInputAction: TextInputAction.done,
                cursorColor: accent,
                style: tileTitle,
                maxLength: 24,
                decoration: InputDecoration(
                  labelText: context.tr('friend_time'),
                  labelStyle: detail.copyWith(fontSize: 15),
                  floatingLabelStyle: tileTitle.copyWith(color: accent),
                  hintText: '15:30',
                  counterText: '',
                  filled: true,
                  fillColor: palette.paper,
                  suffixIcon: IconButton(
                    key: const ValueKey('friend-pick-time'),
                    tooltip: context.tr('change_time'),
                    onPressed: _busy ? null : () => _pickTime(accent),
                    icon: Icon(Icons.schedule_rounded, color: accent),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: accent.withValues(alpha: .18),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: accent, width: 2),
                  ),
                ),
                onSubmitted: (_) => _addTime(),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const ValueKey('friend-save'),
                style: friendButtonStyle(accent),
                onPressed: _busy ? null : _addTime,
                icon:
                    _busy
                        ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : const Icon(Icons.add_rounded),
                label: Text(context.tr('save')),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            context.tr('friend_offline'),
            style: detail,
            textAlign: TextAlign.center,
          ),
        ),
      ];
    },
  );
}
