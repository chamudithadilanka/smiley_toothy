import 'package:flutter/material.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/service/daily_checkin_service.dart';
import 'package:smiley_toothy/screens/daily_strike_screen/daily_strike_screen.dart';
import 'package:smiley_toothy/custom_widgets/premium_page_route.dart';

class DailyStrikeWidget extends StatefulWidget {
  const DailyStrikeWidget({super.key});

  @override
  State<DailyStrikeWidget> createState() => _DailyStrikeWidgetState();
}

class _DailyStrikeWidgetState extends State<DailyStrikeWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  bool _showRewardPopup = false;
  String _rewardMessage = '';

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _checkDailyCheckIn();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _checkDailyCheckIn() {
    if (!DailyCheckInService.hasCheckedInToday()) {
      DailyCheckInService.performDailyCheckIn();
      _showRewardPopup = true;
      _rewardMessage =
          DailyCheckInService.getRewardMessage(DailyCheckInService.getStrikeCount());
      _animationController.forward();
      AppUtils.playSound('assets/sounds/success.mp3');
    }
  }

  @override
  Widget build(BuildContext context) {
    final strikeCount = DailyCheckInService.getStrikeCount();
    final totalRewards = DailyCheckInService.getTotalRewards();
    final size = MediaQuery.of(context).size;
    final sh = size.height;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          PremiumPageRoute(page: const DailyStrikeScreen()),
        );
      },
      child: Stack(
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: size.width * 0.04,
              vertical: sh * 0.01,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
                width: 1.8,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '🔥',
                  style: TextStyle(fontSize: size.width * 0.07),
                ),
                SizedBox(height: size.width * 0.01),
                Text(
                  '$strikeCount',
                  style: TextStyle(
                    color: kMainLoadingIndicatorYellowdark,
                    fontWeight: FontWeight.bold,
                    fontSize: size.width * 0.05,
                  ),
                ),
                SizedBox(height: size.width * 0.005),
                Text(
                  'Streak',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: size.width * 0.025,
                  ),
                ),
                SizedBox(height: size.width * 0.01),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: size.width * 0.02,
                    vertical: size.width * 0.005,
                  ),
                  decoration: BoxDecoration(
                    color: kMainLoadingIndicatorYellowdark.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '⭐',
                        style: TextStyle(fontSize: size.width * 0.04),
                      ),
                      SizedBox(width: size.width * 0.01),
                      Text(
                        '$totalRewards',
                        style: TextStyle(
                          color: kMainLoadingIndicatorYellowdark,
                          fontWeight: FontWeight.bold,
                          fontSize: size.width * 0.035,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Reward Popup
          if (_showRewardPopup)
            Positioned(
              top: -size.width * 0.12,
              left: size.width * 0.02,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0, end: 1).animate(
                  CurvedAnimation(parent: _animationController, curve: Curves.elasticOut),
                ),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: size.width * 0.03,
                    vertical: size.width * 0.015,
                  ),
                  decoration: BoxDecoration(
                    color: kMainLoadingIndicatorYellowdark,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: kMainLoadingIndicatorYellowdark.withValues(alpha: 0.5),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Text(
                    _rewardMessage,
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: size.width * 0.03,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
