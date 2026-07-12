import 'dart:math';
import 'package:flutter/material.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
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

    // Delay check to after first frame to avoid setState during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _checkDailyCheckIn();
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _checkDailyCheckIn() {
    if (!DailyCheckInService.hasCheckedInToday()) {
      DailyCheckInService.performDailyCheckIn();
      setState(() {
        _showRewardPopup = true;
        _rewardMessage =
            DailyCheckInService.getRewardMessage(DailyCheckInService.getStrikeCount());
      });
      _animationController.forward();
      AppUtils.playSound('assets/sounds/success.mp3');
    }
  }

  @override
  Widget build(BuildContext context) {
    final strikeCount = DailyCheckInService.getStrikeCount();
    final totalRewards = DailyCheckInService.getTotalRewards();
    final size = MediaQuery.of(context).size;
    final sw = size.width;
    final sh = size.height;

    // Calculate progress (max 30 days for full circle)
    final progress = (strikeCount / 30).clamp(0.0, 1.0);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          PremiumPageRoute(page: const DailyStrikeScreen()),
        );
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: sw * 0.36,
            padding: EdgeInsets.symmetric(
              horizontal: sw * 0.025,
              vertical: sh * 0.014,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                     const Color.fromARGB(255, 194, 206, 250).withValues(alpha: 0.4),
                                        Colors.blue.withValues(alpha: 0.3),
                  Colors.white.withValues(alpha: 0.08),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.25),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Circular progress with fire icon
                SizedBox(
                  width: sw * 0.16,
                  height: sw * 0.16,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Background circle
                      Container(
                        width: sw * 0.16,
                        height: sw * 0.16,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                      // Progress circle
                      CustomPaint(
                        size: Size(sw * 0.16, sw * 0.16),
                        painter: _CircularProgressPainter(
                          progress: progress,
                          color: kMainLoadingIndicatorYellowdark,
                          backgroundColor: Colors.white.withValues(alpha: 0.15),
                          strokeWidth: 5,
                        ),
                      ),
                      // Fire icon
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '🔥',
                            style: TextStyle(fontSize: sw * 0.045),
                          ),
                          Text(
                            '$strikeCount',
                            style: TextStyle(
                              color: kMainLoadingIndicatorYellowdark,
                              fontWeight: FontWeight.bold,
                              fontSize: sw * 0.04,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: sh * 0.008),
                // Streak label
                Text(
                  localization.t('daily_strike'),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: sw * 0.027,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: sh * 0.006),
                // Rewards badge
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: sw * 0.02,
                    vertical: sh * 0.004,
                  ),
                  decoration: BoxDecoration(
                    color: kMainLoadingIndicatorYellowdark.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '⭐',
                        style: TextStyle(fontSize: sw * 0.03),
                      ),
                      SizedBox(width: sw * 0.01),
                      Text(
                        '$totalRewards',
                        style: TextStyle(
                          color: kMainLoadingIndicatorYellowdark,
                          fontWeight: FontWeight.bold,
                          fontSize: sw * 0.028,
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
              top: -sh * 0.06,
              left: sw * 0.02,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0, end: 1).animate(
                  CurvedAnimation(parent: _animationController, curve: Curves.elasticOut),
                ),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: sw * 0.03,
                    vertical: sh * 0.008,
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
                      fontSize: sw * 0.028,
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

class _CircularProgressPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color backgroundColor;
  final double strokeWidth;

  _CircularProgressPainter({
    required this.progress,
    required this.color,
    required this.backgroundColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Background circle
    final bgPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    // Progress arc
    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final startAngle = -pi / 2;
    final sweepAngle = 2 * pi * progress;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularProgressPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
