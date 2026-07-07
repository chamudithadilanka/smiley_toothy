import 'package:flutter/material.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/service/daily_checkin_service.dart';
import 'package:smiley_toothy/screens/games/tooth_brushing_game.dart';
import 'package:smiley_toothy/screens/games/tooth_flight_game.dart';
import 'package:smiley_toothy/custom_widgets/premium_page_route.dart';

class DailyStrikeScreen extends StatefulWidget {
  const DailyStrikeScreen({super.key});

  @override
  State<DailyStrikeScreen> createState() => _DailyStrikeScreenState();
}

class _DailyStrikeScreenState extends State<DailyStrikeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final strikeCount = DailyCheckInService.getStrikeCount();
    final totalRewards = DailyCheckInService.getTotalRewards();
    final lastCheckIn = DailyCheckInService.getLastCheckInDate();

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: RadialGradient(
            colors: [
              kMainBackgroundBlueNormal,
              kMainBackgroundBlueDark,
              kMainBackgroundBlueDark,
            ],
            radius: 1.2,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: size.width * 0.05,
                vertical: size.height * 0.02,
              ),
              child: Column(
                children: [
                  // Header
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Icon(
                          Icons.arrow_back,
                          color: kMainLoadingWhitContainerColor,
                          size: size.width * 0.08,
                        ),
                      ),
                      SizedBox(width: size.width * 0.04),
                      Text(
                        'Daily Streak',
                        style: TextStyle(
                          color: kMainLoadingWhitContainerColor,
                          fontSize: size.width * 0.06,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: size.height * 0.04),

                  // Main Strike Card
                  ScaleTransition(
                    scale: Tween<double>(begin: 0.8, end: 1).animate(
                      CurvedAnimation(
                        parent: _animationController,
                        curve: Curves.elasticOut,
                      ),
                    ),
                    child: Container(
                      padding: EdgeInsets.all(size.width * 0.08),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            kMainLoadingIndicatorYellowdark.withValues(alpha: 0.3),
                            kMainLoadingIndicatorYellowdark.withValues(alpha: 0.1),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: kMainLoadingIndicatorYellowdark.withValues(alpha: 0.5),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: kMainLoadingIndicatorYellowdark.withValues(alpha: 0.2),
                            blurRadius: 20,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            '🔥',
                            style: TextStyle(fontSize: size.width * 0.15),
                          ),
                          SizedBox(height: size.width * 0.04),
                          Text(
                            '$strikeCount',
                            style: TextStyle(
                              color: kMainLoadingIndicatorYellowdark,
                              fontSize: size.width * 0.12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: size.width * 0.02),
                          Text(
                            'Day Streak',
                            style: TextStyle(
                              color: kMainLoadingWhitContainerColor.withValues(alpha: 0.8),
                              fontSize: size.width * 0.05,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: size.height * 0.04),

                  // Rewards Card
                  Container(
                    padding: EdgeInsets.all(size.width * 0.06),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          children: [
                            Text(
                              '⭐',
                              style: TextStyle(fontSize: size.width * 0.1),
                            ),
                            SizedBox(height: size.width * 0.02),
                            Text(
                              'Total Points',
                              style: TextStyle(
                                color: kMainLoadingWhitContainerColor.withValues(alpha: 0.7),
                                fontSize: size.width * 0.035,
                              ),
                            ),
                            SizedBox(height: size.width * 0.01),
                            Text(
                              '$totalRewards',
                              style: TextStyle(
                                color: kMainLoadingIndicatorYellowdark,
                                fontSize: size.width * 0.08,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          width: 2,
                          height: size.width * 0.2,
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                        Column(
                          children: [
                            Text(
                              '📅',
                              style: TextStyle(fontSize: size.width * 0.1),
                            ),
                            SizedBox(height: size.width * 0.02),
                            Text(
                              'Last Check-in',
                              style: TextStyle(
                                color: kMainLoadingWhitContainerColor.withValues(alpha: 0.7),
                                fontSize: size.width * 0.035,
                              ),
                            ),
                            SizedBox(height: size.width * 0.01),
                            Text(
                              lastCheckIn != null
                                  ? '${lastCheckIn.month}/${lastCheckIn.day}'
                                  : 'Never',
                              style: TextStyle(
                                color: kMainLoadingIndicatorYellowdark,
                                fontSize: size.width * 0.08,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: size.height * 0.04),

                  // Reward Milestones
                  Text(
                    'Reward Milestones',
                    style: TextStyle(
                      color: kMainLoadingWhitContainerColor,
                      fontSize: size.width * 0.05,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  SizedBox(height: size.height * 0.02),

                  _buildMilestoneCard(
                    size,
                    '✨',
                    'Daily Check-in',
                    '+10 Points',
                    strikeCount >= 1,
                    false,
                  ),

                  SizedBox(height: size.width * 0.03),

                  _buildMilestoneCard(
                    size,
                    '🌟',
                    '3-Day Streak',
                    '+20 Points',
                    strikeCount >= 3,
                    false,
                  ),

                  SizedBox(height: size.width * 0.03),

                  _buildMilestoneCard(
                    size,
                    '🎉',
                    '7-Day Streak',
                    '+50 Points + Game',
                    strikeCount >= 7,
                    strikeCount >= 7,
                    onTap: strikeCount >= 7
                        ? () {
                            Navigator.push(
                              context,
                              PremiumPageRoute(
                                page: const ToothBrushingGame(),
                              ),
                            );
                          }
                        : null,
                  ),

                  SizedBox(height: size.width * 0.03),

                  _buildMilestoneCard(
                    size,
                    '👑',
                    '30-Day Streak',
                    '+200 Points + Game',
                    strikeCount >= 30,
                    strikeCount >= 30,
                    onTap: strikeCount >= 30
                        ? () {
                            Navigator.push(
                              context,
                              PremiumPageRoute(
                                page: const ToothFlightGame(),
                              ),
                            );
                          }
                        : null,
                  ),

                  SizedBox(height: size.height * 0.04),

                  // Tips Section
                  Container(
                    padding: EdgeInsets.all(size.width * 0.05),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.blue.withValues(alpha: 0.3),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '💡 Tips to Maintain Your Streak',
                          style: TextStyle(
                            color: kMainLoadingWhitContainerColor,
                            fontSize: size.width * 0.045,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: size.width * 0.03),
                        _buildTipItem(size, 'Open the app daily to maintain your streak'),
                        SizedBox(height: size.width * 0.02),
                        _buildTipItem(size, 'Missing one day resets your streak to 1'),
                        SizedBox(height: size.width * 0.02),
                        _buildTipItem(size, 'Reach 7 days to unlock the brushing game!'),
                      ],
                    ),
                  ),

                  SizedBox(height: size.height * 0.03),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMilestoneCard(
    Size size,
    String emoji,
    String title,
    String reward,
    bool unlocked,
    bool isClickable, {
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: isClickable ? onTap : null,
      child: Container(
        padding: EdgeInsets.all(size.width * 0.04),
        decoration: BoxDecoration(
          color: unlocked
              ? kMainLoadingIndicatorYellowdark.withValues(alpha: 0.15)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: unlocked
                ? kMainLoadingIndicatorYellowdark.withValues(alpha: 0.4)
                : Colors.white.withValues(alpha: 0.1),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Text(
              emoji,
              style: TextStyle(fontSize: size.width * 0.08),
            ),
            SizedBox(width: size.width * 0.04),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: kMainLoadingWhitContainerColor,
                      fontSize: size.width * 0.04,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    reward,
                    style: TextStyle(
                      color: kMainLoadingIndicatorYellowdark,
                      fontSize: size.width * 0.035,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: size.width * 0.03,
                vertical: size.width * 0.015,
              ),
              decoration: BoxDecoration(
                color: unlocked
                    ? kMainLoadingIndicatorYellowdark.withValues(alpha: 0.3)
                    : Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                unlocked ? (isClickable ? '▶' : '✓') : '🔒',
                style: TextStyle(fontSize: size.width * 0.05),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTipItem(Size size, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '•',
          style: TextStyle(
            color: kMainLoadingIndicatorYellowdark,
            fontSize: size.width * 0.05,
          ),
        ),
        SizedBox(width: size.width * 0.03),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: kMainLoadingWhitContainerColor.withValues(alpha: 0.8),
              fontSize: size.width * 0.035,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
