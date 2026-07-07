import 'package:flutter/material.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';

class CatchUpScreen extends StatefulWidget {
  final bool isMorning;

  const CatchUpScreen({
    super.key,
    this.isMorning = true,
  });

  @override
  State<CatchUpScreen> createState() => _CatchUpScreenState();
}

class _CatchUpScreenState extends State<CatchUpScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  bool _brushCompleted = false;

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

  void _markBrushComplete() {
    setState(() => _brushCompleted = true);
    AppUtils.playSound('assets/sounds/success.mp3');
    _animationController.forward();

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) Navigator.pop(context, true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final sw = size.width;
    final sh = size.height;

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
                horizontal: sw * 0.05,
                vertical: sh * 0.02,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Icon(
                          Icons.arrow_back,
                          color: kMainLoadingWhitContainerColor,
                          size: sw * 0.08,
                        ),
                      ),
                      SizedBox(width: sw * 0.04),
                      Text(
                        'Catch Up!',
                        style: TextStyle(
                          color: kMainLoadingWhitContainerColor,
                          fontSize: sw * 0.06,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: sh * 0.04),

                  // Main Message
                  ScaleTransition(
                    scale: Tween<double>(begin: 0.8, end: 1).animate(
                      CurvedAnimation(
                        parent: _animationController,
                        curve: Curves.elasticOut,
                      ),
                    ),
                    child: Container(
                      padding: EdgeInsets.all(sw * 0.06),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            kMainLoadingIndicatorYellowdark
                                .withValues(alpha: 0.2),
                            kMainLoadingIndicatorYellowdark
                                .withValues(alpha: 0.1),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: kMainLoadingIndicatorYellowdark
                              .withValues(alpha: 0.4),
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            widget.isMorning ? '☀️' : '🌙',
                            style: TextStyle(fontSize: sw * 0.15),
                          ),
                          SizedBox(height: sw * 0.04),
                          Text(
                            'Missed Your ${widget.isMorning ? 'Morning' : 'Night'} Brush?',
                            style: TextStyle(
                              color: kMainLoadingWhitContainerColor,
                              fontSize: sw * 0.05,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: sw * 0.02),
                          Text(
                            'No worries! You can still brush now and keep your streak alive! 🔥',
                            style: TextStyle(
                              color: kMainLoadingWhitContainerColor
                                  .withValues(alpha: 0.8),
                              fontSize: sw * 0.04,
                              height: 1.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: sh * 0.04),

                  // Why It Matters
                  Container(
                    padding: EdgeInsets.all(sw * 0.05),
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
                          '💡 Why Brush Now?',
                          style: TextStyle(
                            color: kMainLoadingWhitContainerColor,
                            fontSize: sw * 0.045,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: sw * 0.03),
                        _buildBenefitItem(
                          sw,
                          '🔥 Keep Your Streak',
                          'Brushing now keeps your daily streak alive!',
                        ),
                        SizedBox(height: sw * 0.02),
                        _buildBenefitItem(
                          sw,
                          '⭐ Earn Rewards',
                          'Get points for every brush session!',
                        ),
                        SizedBox(height: sw * 0.02),
                        _buildBenefitItem(
                          sw,
                          '😊 Healthy Teeth',
                          'Regular brushing keeps your smile bright!',
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: sh * 0.04),

                  // Tips Section
                  Container(
                    padding: EdgeInsets.all(sw * 0.05),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.green.withValues(alpha: 0.3),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '🦷 Brushing Tips',
                          style: TextStyle(
                            color: kMainLoadingWhitContainerColor,
                            fontSize: sw * 0.045,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: sw * 0.03),
                        _buildTipItem(
                          sw,
                          'Brush for 2 minutes',
                          'Use gentle circular motions',
                        ),
                        SizedBox(height: sw * 0.02),
                        _buildTipItem(
                          sw,
                          'Brush all surfaces',
                          'Front, back, and chewing surfaces',
                        ),
                        SizedBox(height: sw * 0.02),
                        _buildTipItem(
                          sw,
                          'Twice daily',
                          'Morning and night for best results',
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: sh * 0.04),

                  // Action Buttons
                  if (!_brushCompleted)
                    Column(
                      children: [
                        GestureDetector(
                          onTap: _markBrushComplete,
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(
                              vertical: sh * 0.02,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  kMainLoadingIndicatorYellowdark,
                                  kMainLoadingIndicatorYellowdark
                                      .withValues(alpha: 0.8),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: kMainLoadingIndicatorYellowdark
                                      .withValues(alpha: 0.4),
                                  blurRadius: 15,
                                  spreadRadius: 3,
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                'I Just Brushed!',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold,
                                  fontSize: sw * 0.045,
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: sh * 0.02),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(
                              vertical: sh * 0.02,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                                width: 1.5,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                'Maybe Later',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: sw * 0.045,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    Column(
                      children: [
                        Container(
                          padding: EdgeInsets.all(sw * 0.06),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.green.withValues(alpha: 0.5),
                              width: 2,
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                '✨',
                                style: TextStyle(fontSize: sw * 0.15),
                              ),
                              SizedBox(height: sw * 0.03),
                              Text(
                                'Great Job!',
                                style: TextStyle(
                                  color: Colors.green,
                                  fontSize: sw * 0.06,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: sw * 0.02),
                              Text(
                                'Your streak is safe! 🔥',
                                style: TextStyle(
                                  color: kMainLoadingWhitContainerColor,
                                  fontSize: sw * 0.04,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                  SizedBox(height: sh * 0.03),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBenefitItem(double sw, String title, String description) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '•',
          style: TextStyle(
            color: kMainLoadingIndicatorYellowdark,
            fontSize: sw * 0.05,
          ),
        ),
        SizedBox(width: sw * 0.03),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: kMainLoadingWhitContainerColor,
                  fontSize: sw * 0.04,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                description,
                style: TextStyle(
                  color: kMainLoadingWhitContainerColor.withValues(alpha: 0.7),
                  fontSize: sw * 0.035,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTipItem(double sw, String title, String description) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '✓',
          style: TextStyle(
            color: Colors.green,
            fontSize: sw * 0.05,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(width: sw * 0.03),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: kMainLoadingWhitContainerColor,
                  fontSize: sw * 0.04,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                description,
                style: TextStyle(
                  color: kMainLoadingWhitContainerColor.withValues(alpha: 0.7),
                  fontSize: sw * 0.035,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
