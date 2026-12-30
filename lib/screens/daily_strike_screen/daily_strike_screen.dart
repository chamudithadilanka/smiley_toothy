import 'dart:math' as math;
import '../../ads/family_banner.dart';
import 'streak_flame.dart';
import 'daily_streak_builder.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../games/tooth_flight_game.dart';
import '../games/tooth_brushing_game.dart';
import '../../color_theme/color_theme.dart';
import '../../l10n/localization_service.dart';
import '../../service/daily_checkin_service.dart';
import '../home_screen/widgets/animated_tooth.dart';
import '../../custom_widgets/premium_page_route.dart';

const _ink = Color(0xFF132E5B);
const _blue = Color(0xFF125CF0);
const _green = Color(0xFF008766);
const _muted = Color(0xFF506689);

void openStreakPage(BuildContext context, Widget page) {
  Navigator.of(context).push(
    MediaQuery.disableAnimationsOf(context)
        ? PageRouteBuilder<void>(
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
          pageBuilder: (_, _, _) => page,
        )
        : PremiumPageRoute<void>(page: page),
  );
}

class DailyStrikeScreen extends StatelessWidget {
  const DailyStrikeScreen({super.key});

  @override
  Widget build(BuildContext context) => DailyStreakBuilder(
    builder: (context, data, clock) {
      final reduced = MediaQuery.disableAnimationsOf(context);
      return Scaffold(
        backgroundColor: kProfileBackground,
        bottomNavigationBar: const FamilyBanner(placement: AdPlacement.streak),
        appBar: AppBar(
          backgroundColor: kMainBackgroundBlueDark,
          systemOverlayStyle: SystemUiOverlayStyle.light,
          scrolledUnderElevation: 0,
          foregroundColor: Colors.white,
          centerTitle: true,
          leading: Center(
            child: IconButton.filledTonal(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: .17),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(Icons.arrow_back_rounded, size: 21),
            ),
          ),
          title: FittedBox(
            child: Text(
              context.tr('daily_strike'),
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w700,
                fontSize: 20,
              ),
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              children: [
                Stack(
                  children: [
                    Positioned.fill(
                      bottom: 68,
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              kMainBackgroundBlueDark,
                              kMainBackgroundBlueNormal,
                              Color(0xFF43B9FF),
                            ],
                          ),
                          borderRadius: BorderRadius.vertical(
                            bottom: Radius.circular(42),
                          ),
                        ),
                      ),
                    ),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          child: Column(
                            children: [_Hero(data, clock), _Week(data)],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('streak_milestones'),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            color: _ink,
                            fontWeight: FontWeight.w700,
                            fontSize: 19,
                          ),
                        ),
                        const SizedBox(height: 12),
                        for (final (index, entry)
                            in DailyCheckInService.rewards.entries.indexed)
                          TweenAnimationBuilder<double>(
                            duration:
                                reduced
                                    ? Duration.zero
                                    : Duration(milliseconds: 430 + index * 100),
                            tween: Tween(begin: 0, end: 1),
                            curve: Interval(
                              index * .12,
                              1,
                              curve: Curves.easeOutCubic,
                            ),
                            builder:
                                (_, value, child) => Opacity(
                                  opacity: value,
                                  child: Transform.translate(
                                    offset: Offset(0, 18 * (1 - value)),
                                    child: child,
                                  ),
                                ),
                            child: _RewardRow(
                              entry.key,
                              entry.value,
                              data.count,
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(2, 5, 2, 0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                size: 17,
                                color: _muted,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  context.tr('streak_hint'),
                                  style: const TextStyle(
                                    color: _muted,
                                    fontSize: 12,
                                    height: 1.5,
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
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _Hero extends StatelessWidget {
  const _Hero(this.data, this.clock);
  final DailyStreak data;
  final Animation<double> clock;

  @override
  Widget build(BuildContext context) {
    final reward = context
        .tr('streak_reward')
        .replaceAll('{n}', '+${data.todayReward}');
    final last = data.lastCheckIn;
    final status =
        data.checkedIn
            ? [
              context.tr('streak_today'),
              if (data.todayReward > 0) reward,
            ].join('  ')
            : last == null
            ? context.tr('streak_unknown')
            : '${context.tr('streak_last')}  ${last.day}/${last.month}/${last.year}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 6),
      child: Row(
        children: [
          Expanded(
            flex: 11,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    children: [
                      CustomPaint(
                        size: const Size(44, 52),
                        painter: StreakFlame(clock),
                      ),
                      const SizedBox(width: 8),
                      AnimatedSwitcher(
                        duration:
                            MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 400),
                        child: Text(
                          '${data.count}',
                          key: ValueKey(data.count),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 66,
                            height: 1.12,
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr(data.count == 1 ? 'streak_day' : 'streak_days'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'Poppins',
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0x3300218D),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          data.checkedIn
                              ? Icons.check_circle_rounded
                              : Icons.calendar_today_rounded,
                          size: 16,
                          color: const Color(0xFF88FFDC),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            status,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 10,
            child: AspectRatio(
              aspectRatio: 1,
              child: Stack(
                alignment: Alignment.center,
                fit: StackFit.expand,
                children: [
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [Color(0xAA8EEFFF), Color(0x008EEFFF)],
                      ),
                    ),
                  ),
                  const Positioned(
                    top: 12,
                    left: 3,
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      size: 20,
                      color: Color(0xFFFFE780),
                    ),
                  ),
                  const Positioned(
                    bottom: 24,
                    right: 13,
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      size: 15,
                      color: Colors.white,
                    ),
                  ),
                  AnimatedBuilder(
                    animation: clock,
                    builder:
                        (_, child) => Transform.translate(
                          offset: Offset(
                            -4,
                            5 * math.sin(clock.value * math.pi * 4),
                          ),
                          child: Transform.scale(scale: 1.17, child: child),
                        ),
                    child: ToothFace(status: ToothStatus.happy, clock: clock),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Week extends StatelessWidget {
  const _Week(this.data);
  final DailyStreak data;

  @override
  Widget build(BuildContext context) {
    final points = context
        .tr('streak_reward')
        .replaceAll('{n}', '${data.points}');
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 15, 12, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x141D51B8),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    context.tr('streak_week'),
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Semantics(
                    label: "${context.tr('streak_points')}, $points",
                    excludeSemantics: true,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF4D6),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: Color(0xFFFFA909),
                              size: 20,
                            ),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                points,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF935109),
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (int i = 6; i >= 0; i--)
                Expanded(
                  child: _day(
                    context,
                    data.today.subtract(Duration(days: i)),
                    i,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _day(BuildContext context, DateTime date, int index) {
    final checked = data.recentDays.contains(date);
    final today = index == 0;
    final color =
        !checked
            ? const Color(0xFFEAF0FC)
            : today
            ? _green
            : _blue;
    final label = '${date.day}/${date.month}';
    return Semantics(
      label:
          "$label, ${context.tr(checked ? 'streak_checked' : 'streak_unknown')}",
      excludeSemantics: true,
      child: Column(
        children: [
          TweenAnimationBuilder<double>(
            duration:
                MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : Duration(milliseconds: 350 + (6 - index) * 80),
            tween: Tween(begin: .5, end: 1),
            curve: Curves.easeOutBack,
            builder:
                (_, scale, child) =>
                    Transform.scale(scale: scale, child: child),
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(shape: BoxShape.circle, color: color),
              child: Icon(
                checked ? Icons.check_rounded : Icons.remove_rounded,
                size: 19,
                color: checked ? Colors.white : const Color(0xFF99AACA),
              ),
            ),
          ),
          const SizedBox(height: 7),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              today ? context.tr('streak_today') : label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: today ? FontWeight.w700 : FontWeight.w500,
                color: today ? _green : _muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RewardRow extends StatelessWidget {
  const _RewardRow(this.days, this.points, this.count);
  final int days;
  final int points;
  final int count;

  @override
  Widget build(BuildContext context) {
    final (icon, color, gameName, game) = switch (days) {
      7 => (
        Icons.sports_esports_rounded,
        const Color(0xFF7556D5),
        'streak_brush_game',
        const ToothBrushingGame(),
      ),
      30 => (
        Icons.emoji_events_rounded,
        const Color(0xFFB56400),
        'streak_clean_game',
        const ToothFlightGame(),
      ),
      3 => (Icons.bolt_rounded, _blue, null, null),
      _ => (Icons.calendar_today_rounded, _green, null, null),
    };
    final unlocked = count >= days;
    final playable = game != null && unlocked;
    final title =
        days == 1
            ? context.tr('streak_daily')
            : context.tr('streak_every').replaceAll('{n}', '$days');
    final reward = context.tr('streak_reward').replaceAll('{n}', '+$points');

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: playable ? const Color(0xFFBBD6FF) : const Color(0xFFE6EDFB),
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: !playable ? null : () => openStreakPage(context, game),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 21,
                  backgroundColor: color.withValues(alpha: .10),
                  child: Icon(icon, color: color, size: 23),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text.rich(
                        TextSpan(
                          text: reward,
                          style: const TextStyle(
                            color: _blue,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                          children: [
                            if (gameName != null)
                              TextSpan(
                                text: '  ·  ${context.tr(gameName)}',
                                style: const TextStyle(
                                  color: _muted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                if (playable)
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: _blue,
                    child: Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      semanticLabel: context.tr('streak_play'),
                    ),
                  )
                else
                  Icon(
                    unlocked
                        ? Icons.check_circle_rounded
                        : Icons.lock_outline_rounded,
                    color: unlocked ? _green : const Color(0xFF93A4C1),
                    size: 22,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
