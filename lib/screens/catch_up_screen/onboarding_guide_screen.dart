import 'package:flutter/material.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';

class OnboardingGuideScreen extends StatefulWidget {
  const OnboardingGuideScreen({super.key});

  @override
  State<OnboardingGuideScreen> createState() => _OnboardingGuideScreenState();
}

class _OnboardingGuideScreenState extends State<OnboardingGuideScreen>
    with TickerProviderStateMixin {
  late PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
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
          child: Column(
            children: [
              // Header
              Padding(
                padding: EdgeInsets.all(sw * 0.05),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Icon(
                        Icons.arrow_back,
                        color: kMainLoadingWhitContainerColor,
                        size: sw * 0.08,
                      ),
                    ),
                    Text(
                      'Getting Started',
                      style: TextStyle(
                        color: kMainLoadingWhitContainerColor,
                        fontSize: sw * 0.06,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(width: sw * 0.08),
                  ],
                ),
              ),

              // Page Indicator
              Padding(
                padding: EdgeInsets.symmetric(horizontal: sw * 0.05),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    4,
                    (index) => Container(
                      width: sw * 0.02,
                      height: sw * 0.02,
                      margin: EdgeInsets.symmetric(horizontal: sw * 0.01),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _currentPage == index
                            ? kMainLoadingIndicatorYellowdark
                            : Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                  ),
                ),
              ),

              SizedBox(height: sh * 0.03),

              // Pages
              Expanded(
                child: PageView(
                  controller: _pageController,
                  onPageChanged: (index) {
                    setState(() => _currentPage = index);
                  },
                  children: [
                    _buildPage1(sw, sh),
                    _buildPage2(sw, sh),
                    _buildPage3(sw, sh),
                    _buildPage4(sw, sh),
                  ],
                ),
              ),

              // Navigation Buttons
              Padding(
                padding: EdgeInsets.all(sw * 0.05),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (_currentPage > 0)
                      GestureDetector(
                        onTap: () {
                          _pageController.previousPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: sw * 0.06,
                            vertical: sh * 0.015,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            'Back',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: sw * 0.04,
                            ),
                          ),
                        ),
                      )
                    else
                      SizedBox(width: sw * 0.2),
                    if (_currentPage < 3)
                      GestureDetector(
                        onTap: () {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: sw * 0.06,
                            vertical: sh * 0.015,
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
                          ),
                          child: Text(
                            'Next',
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                              fontSize: sw * 0.04,
                            ),
                          ),
                        ),
                      )
                    else
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: sw * 0.06,
                            vertical: sh * 0.015,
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
                          ),
                          child: Text(
                            'Done',
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                              fontSize: sw * 0.04,
                            ),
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
    );
  }

  Widget _buildPage1(double sw, double sh) {
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: sw * 0.05),
        child: Column(
          children: [
            Text(
              '🦷',
              style: TextStyle(fontSize: sw * 0.2),
            ),
            SizedBox(height: sh * 0.03),
            Text(
              'Welcome to Smiley Toothy!',
              style: TextStyle(
                color: kMainLoadingWhitContainerColor,
                fontSize: sw * 0.06,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: sh * 0.02),
            Text(
              'Your personal dental health companion',
              style: TextStyle(
                color: kMainLoadingWhitContainerColor.withValues(alpha: 0.8),
                fontSize: sw * 0.04,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: sh * 0.04),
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
                    'What You Can Do:',
                    style: TextStyle(
                      color: kMainLoadingWhitContainerColor,
                      fontSize: sw * 0.045,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: sh * 0.02),
                  _buildFeature(sw, '✓ Track daily brushing', 'Morning and night'),
                  SizedBox(height: sh * 0.015),
                  _buildFeature(sw, '🔥 Build streaks', 'Keep consistency'),
                  SizedBox(height: sh * 0.015),
                  _buildFeature(sw, '⭐ Earn rewards', 'Points for brushing'),
                  SizedBox(height: sh * 0.015),
                  _buildFeature(sw, '🎮 Play games', 'Fun dental challenges'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPage2(double sw, double sh) {
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: sw * 0.05),
        child: Column(
          children: [
            Text(
              '⏰',
              style: TextStyle(fontSize: sw * 0.2),
            ),
            SizedBox(height: sh * 0.03),
            Text(
              'Set Your Schedule',
              style: TextStyle(
                color: kMainLoadingWhitContainerColor,
                fontSize: sw * 0.06,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: sh * 0.02),
            Text(
              'Get reminders at your preferred times',
              style: TextStyle(
                color: kMainLoadingWhitContainerColor.withValues(alpha: 0.8),
                fontSize: sw * 0.04,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: sh * 0.04),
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
                    'How to Set Schedule:',
                    style: TextStyle(
                      color: kMainLoadingWhitContainerColor,
                      fontSize: sw * 0.045,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: sh * 0.02),
                  _buildStep(sw, '1', 'Go to Calendar tab'),
                  SizedBox(height: sh * 0.015),
                  _buildStep(sw, '2', 'Add morning brush time'),
                  SizedBox(height: sh * 0.015),
                  _buildStep(sw, '3', 'Add night brush time'),
                  SizedBox(height: sh * 0.015),
                  _buildStep(sw, '4', 'Enable notifications'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPage3(double sw, double sh) {
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: sw * 0.05),
        child: Column(
          children: [
            Text(
              '🔔',
              style: TextStyle(fontSize: sw * 0.2),
            ),
            SizedBox(height: sh * 0.03),
            Text(
              'Missed a Notification?',
              style: TextStyle(
                color: kMainLoadingWhitContainerColor,
                fontSize: sw * 0.06,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: sh * 0.02),
            Text(
              'No problem! Here\'s what to do',
              style: TextStyle(
                color: kMainLoadingWhitContainerColor.withValues(alpha: 0.8),
                fontSize: sw * 0.04,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: sh * 0.04),
            Container(
              padding: EdgeInsets.all(sw * 0.05),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.orange.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'What to Do:',
                    style: TextStyle(
                      color: kMainLoadingWhitContainerColor,
                      fontSize: sw * 0.045,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: sh * 0.02),
                  _buildAction(sw, '1', 'Open the app anytime'),
                  SizedBox(height: sh * 0.015),
                  _buildAction(sw, '2', 'Tap "Catch Up" button'),
                  SizedBox(height: sh * 0.015),
                  _buildAction(sw, '3', 'Mark brush as done'),
                  SizedBox(height: sh * 0.015),
                  _buildAction(sw, '4', 'Keep your streak alive!'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPage4(double sw, double sh) {
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: sw * 0.05),
        child: Column(
          children: [
            Text(
              '🎯',
              style: TextStyle(fontSize: sw * 0.2),
            ),
            SizedBox(height: sh * 0.03),
            Text(
              'Tips for Success',
              style: TextStyle(
                color: kMainLoadingWhitContainerColor,
                fontSize: sw * 0.06,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: sh * 0.02),
            Text(
              'Maximize your dental health journey',
              style: TextStyle(
                color: kMainLoadingWhitContainerColor.withValues(alpha: 0.8),
                fontSize: sw * 0.04,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: sh * 0.04),
            Container(
              padding: EdgeInsets.all(sw * 0.05),
              decoration: BoxDecoration(
                color: Colors.purple.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.purple.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pro Tips:',
                    style: TextStyle(
                      color: kMainLoadingWhitContainerColor,
                      fontSize: sw * 0.045,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: sh * 0.02),
                  _buildTip(sw, '💡', 'Brush for 2 minutes'),
                  SizedBox(height: sh * 0.015),
                  _buildTip(sw, '💡', 'Brush twice daily'),
                  SizedBox(height: sh * 0.015),
                  _buildTip(sw, '💡', 'Use the games to learn'),
                  SizedBox(height: sh * 0.015),
                  _buildTip(sw, '💡', 'Check your streak daily'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeature(double sw, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
                subtitle,
                style: TextStyle(
                  color: kMainLoadingWhitContainerColor.withValues(alpha: 0.6),
                  fontSize: sw * 0.035,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStep(double sw, String number, String text) {
    return Row(
      children: [
        Container(
          width: sw * 0.08,
          height: sw * 0.08,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: kMainLoadingIndicatorYellowdark,
          ),
          child: Center(
            child: Text(
              number,
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: sw * 0.04,
              ),
            ),
          ),
        ),
        SizedBox(width: sw * 0.03),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: kMainLoadingWhitContainerColor,
              fontSize: sw * 0.04,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAction(double sw, String number, String text) {
    return Row(
      children: [
        Container(
          width: sw * 0.08,
          height: sw * 0.08,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.orange,
          ),
          child: Center(
            child: Text(
              number,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: sw * 0.04,
              ),
            ),
          ),
        ),
        SizedBox(width: sw * 0.03),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: kMainLoadingWhitContainerColor,
              fontSize: sw * 0.04,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTip(double sw, String emoji, String text) {
    return Row(
      children: [
        Text(
          emoji,
          style: TextStyle(fontSize: sw * 0.05),
        ),
        SizedBox(width: sw * 0.03),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: kMainLoadingWhitContainerColor,
              fontSize: sw * 0.04,
            ),
          ),
        ),
      ],
    );
  }
}
