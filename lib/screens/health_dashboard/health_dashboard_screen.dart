import 'package:flutter/material.dart';
import '../../color_theme/profile_look.dart';
import '../../color_theme/smile_palette.dart';
import '../../custom_widgets/tooth_outfit.dart';
import '../../l10n/localization_service.dart';
import '../../service/dental_health_service.dart';
import '../../service/tooth_rewards.dart';
import '../ai_agent/tooth_chat_screen.dart';
import '../home_screen/widgets/animated_tooth.dart';
import '../tooth_care/care_builder.dart';
import '../tooth_care/tooth_wash_screen.dart';
import 'health_ui.dart';
import 'personalized_plans_screen.dart';
import 'progress_reports_screen.dart';

class MyProgressScreen extends StatelessWidget {
  const MyProgressScreen({super.key, this.look = ProfileLook.classic});
  final ProfileLook look;

  @override
  Widget build(BuildContext context) => HealthPage(
    title: 'my_progress',
    trackRoutine: true,
    look: look,
    content: (context) {
      final week = DentalHealthService.report();
      final rewards = ToothRewards.read();
      final accent = rewards.theme.accent(look);
      final today = week.days.last;
      return [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.tr('consistency'), style: heading),
              const SizedBox(height: 14),
              Row(
                children: [
                  SizedBox.square(
                    dimension: 88,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: TweenAnimationBuilder<double>(
                            duration: motion(context, 750),
                            tween: Tween(begin: 0, end: week.activeDays / 7),
                            builder:
                                (_, v, _) => CircularProgressIndicator(
                                  value: v,
                                  strokeWidth: 8,
                                  strokeCap: StrokeCap.round,
                                  backgroundColor: accent.withValues(
                                    alpha: .14,
                                  ),
                                  color: week.activeDays == 7 ? mint : accent,
                                ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(9),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${week.consistency}%',
                              style: heading.copyWith(fontSize: 24),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          localization.format('active_seven', {
                            'n': week.activeDays,
                          }),
                          style: tileTitle,
                        ),
                        const SizedBox(height: 4),
                        Text(context.tr('consistency_note'), style: detail),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 32),
              WeekStrip(week),
            ],
          ),
        ),
        Panel(
          inset: 0,
          child: Column(
            children: [
              HealthRow(
                Icons.flag_rounded,
                accent,
                context.tr('daily_challenges'),
                subtitle: challengeStatus(today),
                onTap:
                    () => openHealthPage(
                      context,
                      DailyChallengesScreen(look: look),
                    ),
              ),
              const Divider(height: 1, indent: 64),
              HealthRow(
                Icons.calendar_month_rounded,
                mint,
                context.tr('weekly_summary'),
                subtitle: context.tr('week_intro'),
                onTap:
                    () => openHealthPage(
                      context,
                      WeeklyActivityScreen(look: look),
                    ),
              ),
            ],
          ),
        ),
        Panel(
          child: Row(
            children: [
              PetStyle(
                hat: rewards.hat,
                stage: rewards.stage,
                child: _Buddy(look),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('fun_friend'), style: heading),
                    Text(context.tr('friend_intro'), style: detail),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      key: const ValueKey('friend-hello'),
                      style: friendButtonStyle(accent),
                      onPressed:
                          () => openHealthPage(
                            context,
                            FunToothFriendScreen(look: look),
                          ),
                      icon: const Icon(
                        Icons.waving_hand_rounded,
                        size: 20,
                        color: Color(0xffffde87),
                      ),
                      label: Text(
                        context.tr('say_hello'),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Text(
          context.tr('local_activity'),
          style: detail,
          textAlign: TextAlign.center,
        ),
      ];
    },
  );
}

class _Buddy extends StatelessWidget {
  const _Buddy(this.look);
  final ProfileLook look;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: MediaQuery.sizeOf(context).width < 356 ? 52 : 72,
    child: CareBuilder(
      builder: (care) {
        final slot = care.pending;
        return Semantics(
          label: context.tr(
            slot != null
                ? 'wash_title'
                : care.plaque == 0
                ? 'wash_clean'
                : 'wash_mood',
          ),
          child: AnimatedTooth(
            status: care.mood,
            plaque: care.plaque,
            look: look,
            onTap: () {
              if (slot != null) openToothWash(context, slot);
            },
          ),
        );
      },
    ),
  );
}
