import 'dart:async';

import 'package:flutter/material.dart';
import '../../../color_theme/profile_look.dart';
import '../../../core/utils/app_utils.dart';
import '../../../l10n/localization_service.dart';
import '../../../service/daily_checkin_service.dart';
import '../../daily_strike_screen/daily_streak_builder.dart';
import '../../daily_strike_screen/daily_strike_screen.dart';
import '../../daily_strike_screen/streak_flame.dart';

class DailyStrikeWidget extends StatefulWidget {
  const DailyStrikeWidget({super.key, this.look = ProfileLook.classic});

  final ProfileLook look;

  @override
  State<DailyStrikeWidget> createState() => _DailyStrikeWidgetState();
}

class _DailyStrikeWidgetState extends State<DailyStrikeWidget> {
  Timer? _message;
  int? _reward;

  void _celebrate(int points) {
    _message?.cancel();
    setState(() => _reward = points);
    _message = Timer(
      const Duration(seconds: 2),
      () => setState(() => _reward = null),
    );
    AppUtils.playSound('assets/sounds/success.mp3');
  }

  @override
  void dispose() {
    _message?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      DailyStreakBuilder(onReward: _celebrate, builder: _card);

  Widget _card(
    BuildContext context,
    DailyStreak data,
    Animation<double> clock,
  ) {
    final size = MediaQuery.sizeOf(context);
    final width = size.width;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final points = context
        .tr('streak_reward')
        .replaceAll('{n}', '${data.points}');
    final label = context.tr('daily_strike');
    final duration =
        reduced ? Duration.zero : const Duration(milliseconds: 320);
    const gold = Color(0xFFFFE278);
    void open() => openStreakPage(context, const DailyStrikeScreen());

    return Semantics(
      button: true,
      onTap: open,
      label: '$label, ${data.count}, $points',
      excludeSemantics: true,
      child: Container(
        width: width * .36,
        decoration: BoxDecoration(
          gradient:
              widget.look.pink
                  ? ProfileLook.roseCard
                  : const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0x55D1F3FF), Color(0x24B9DDFF)],
                  ),
          border: Border.all(color: Colors.white30, width: 1.5),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color:
                  widget.look.pink
                      ? const Color(0x228c123b)
                      : const Color(0x220429AE),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(23),
            onTap: open,
            child: Padding(
              padding: EdgeInsets.symmetric(
                vertical: size.height * .014,
                horizontal: width * .02,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox.square(
                    dimension: width * .16,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: TweenAnimationBuilder<double>(
                            duration:
                                reduced
                                    ? Duration.zero
                                    : const Duration(milliseconds: 920),
                            curve: Curves.easeOutCubic,
                            tween: Tween(
                              begin: 0,
                              end: (data.count / 30).clamp(0.0, 1.0),
                            ),
                            builder:
                                (_, value, _) => CircularProgressIndicator(
                                  value: value,
                                  color: gold,
                                  backgroundColor: Colors.white24,
                                  strokeCap: StrokeCap.round,
                                  strokeWidth: width * .01,
                                ),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CustomPaint(
                              size: Size(width * .052, width * .061),
                              painter: StreakFlame(clock),
                            ),
                            SizedBox(
                              width: width * .105,
                              height: width * .056,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '${data.count}',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontWeight: FontWeight.w800,
                                    fontSize: width * .045,
                                    height: 1.2,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: size.height * .008),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: TextStyle(
                        color: Colors.white,
                        fontFamily: 'Poppins',
                        fontSize: width * .03,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(height: size.height * .006),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color:
                          widget.look.pink
                              ? const Color(0x668c123b)
                              : const Color(0x440032AC),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: width * .024,
                        vertical: size.height * .004,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.star_rounded,
                              size: width * .038,
                              color: gold,
                            ),
                            const SizedBox(width: 3),
                            AnimatedSwitcher(
                              duration: duration,
                              transitionBuilder:
                                  (child, animation) => ScaleTransition(
                                    scale: animation,
                                    child: child,
                                  ),
                              child: Text(
                                _reward == null
                                    ? '${data.points}'
                                    : '+$_reward',
                                key: ValueKey(_reward),
                                style: TextStyle(
                                  color: gold,
                                  fontSize: width * .03,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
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
