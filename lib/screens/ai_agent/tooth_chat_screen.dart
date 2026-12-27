import 'package:flutter/material.dart';
import '../../color_theme/profile_look.dart';
import '../../core/utils/app_utils.dart';
import '../../custom_widgets/tooth_outfit.dart';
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
  return '${hour % 12 == 0 ? 12 : hour % 12}:$minute ${hour < 12 ? "AM" : "PM"}';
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

  @override
  Widget build(BuildContext context) => HealthPage(
    title: 'fun_friend',
    look: widget.look,
    trackRoutine: true,
    content: (context) {
      final today = DentalHealthService.report(days: 1).days.single;
      final rewards = ToothRewards.read();
      final text = _message(today);
      return [
        Panel(
          child: Column(
            children: [
              SizedBox.square(
                dimension: 156,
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
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: widget.look.paper,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Semantics(
                  liveRegion: true,
                  child: AnimatedSwitcher(
                    duration: motion(context, 220),
                    child: Text(
                      text,
                      key: ValueKey(text),
                      style: tileTitle,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final (label, icon) in [
                    ('friend_joke', Icons.sentiment_very_satisfied_rounded),
                    ('friend_cheer', Icons.celebration_rounded),
                    ('friend_today', Icons.flag_rounded),
                  ])
                    FilledButton.tonalIcon(
                      key: ValueKey(label),
                      icon: Icon(icon, size: 18),
                      label: Text(
                        context.tr(label),
                        textAlign: TextAlign.center,
                      ),
                      onPressed: () {
                        if (label == 'friend_joke') {
                          _tellJoke();
                          return;
                        }
                        setState(
                          () =>
                              _reply =
                                  label == 'friend_today'
                                      ? label
                                      : 'cheer_${today.sessions}',
                        );
                      },
                    ),
                ],
              ),
              TextButton(
                onPressed:
                    () => openHealthPage(
                      context,
                      DailyChallengesScreen(look: widget.look),
                    ),
                child: Text(context.tr('daily_challenges')),
              ),
            ],
          ),
        ),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.tr('friend_schedule'), style: heading),
              const SizedBox(height: 6),
              Text(context.tr('friend_schedule_hint'), style: detail),
              const SizedBox(height: 12),
              TextField(
                controller: _time,
                keyboardType: TextInputType.datetime,
                maxLength: 24,
                decoration: InputDecoration(
                  labelText: context.tr('friend_time'),
                  hintText: '15:30',
                  counterText: '',
                  border: const OutlineInputBorder(),
                ),
                onSubmitted: (_) => _addTime(),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: _busy ? null : _addTime,
                child: Text(context.tr('save')),
              ),
            ],
          ),
        ),
        Text(
          context.tr('friend_offline'),
          style: detail,
          textAlign: TextAlign.center,
        ),
      ];
    },
  );
}
