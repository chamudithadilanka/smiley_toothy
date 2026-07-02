import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/breething_tooth.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/home_screen_container_box.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/home_screen_container_box_left.dart';

import '../../service/hive_service.dart';
import '../ai_agent/tooth_chat_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = HivService.getUser();

    final size = MediaQuery.of(context).size;
    final sw = size.width;
    final sh = size.height;

    // Responsive helpers
    final bool isTablet = sw > 600;

    double responsive(double mobile, double tablet) {
      return isTablet ? tablet : mobile;
    }

    final double horizontalPadding = sw * 0.05;
    final double avatarSize = responsive(sw * 0.14, 80);
    final double iconSize = responsive(sw * 0.08, 38);

    final double titleFont = responsive(sw * 0.045, 24);
    final double subtitleFont = responsive(sw * 0.040, 20);

    // Tooth sizes
    final double outerCircle = sw * 0.78;
    final double innerCircle = sw * 0.63;

    DateTime now = DateTime.now();
    String formattedDate = DateFormat('EEEE, MMMM d').format(now);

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
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: sh - MediaQuery.of(context).padding.top,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: sh * 0.02,
                ),
                child: Column(
                  children: [
                    // ================= HEADER =================
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Avatar
                        Container(
                          width: avatarSize,
                          height: avatarSize,
                          decoration: BoxDecoration(
                            color: kMainLoadingWhitContainerColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: kMainLoadingIndicatorYellowdark,
                              width: 3,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Image.asset(
                              'assets/image/splash_screen_teeth.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),

                        SizedBox(width: sw * 0.03),

                        // Date + Name
                        Expanded(
                          child: Column(
                            children: [
                              SizedBox(height: sh * 0.01),

                              Text(
                                formattedDate,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: kMainLoadingWhitContainerColor,
                                  fontSize: titleFont,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),

                              SizedBox(height: sh * 0.008),

                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Image.asset(
                                    'assets/image/hello.png',
                                    width: sw * 0.10,
                                  ),

                                  SizedBox(width: sw * 0.01),

                                  Flexible(
                                    child: Text(
                                      user?.name ?? "",
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: kMainLoadingIndicatorYellowdark,
                                        fontSize: subtitleFont,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Notification
                        Icon(
                          Icons.notifications,
                          color: kMainLoadingWhitContainerColor,
                          size: iconSize,
                        ),
                      ],
                    ),

                    SizedBox(height: sh * 0.035),

                    // ================= BOXES =================
                    Row(
                      children: [
                        Expanded(child: HomeScreenContainerBoxLeft()),

                        SizedBox(width: sw * 0.04),

                        Expanded(child: HomeScreenContainerBoxRight()),
                      ],
                    ),

                    SizedBox(height: sh * 0.06),

                    // ================= TOOTH =================
                    Center(
                      child: Container(
                        width: outerCircle,
                        height: outerCircle,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: kMainLoadingWhitContainerColor,
                            width: 8,
                          ),
                        ),
                        child: Center(
                          child: Container(
                            width: innerCircle,
                            height: innerCircle,
                            decoration: BoxDecoration(
                              color: kMainLoadingWhitContainerColor.withValues(
                                alpha: 0.4,
                              ),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: kMainLoadingWhitContainerColor
                                      .withValues(alpha: 0.25),
                                  blurRadius: 30,
                                  spreadRadius: 8,
                                ),
                              ],
                            ),
                            child: const BreathingTooth(),
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: sh * 0.05),

                    // ================= CHAT BUTTON =================
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ToothChatScreen(),
                          ),
                        );
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: sw * 0.06,
                          vertical: sh * 0.018,
                        ),
                        decoration: BoxDecoration(
                          color: kMainBackgroundBlueDark,
                          borderRadius: BorderRadius.circular(25),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.chat_bubble_outline,
                              color: Colors.white,
                              size: sw * 0.05,
                            ),

                            SizedBox(width: sw * 0.025),

                            Text(
                              'Chat with your Tooth',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: responsive(15, 18),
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
          ),
        ),
      ),

      floatingActionButton: FloatingActionButton(
          backgroundColor: kMainBackgroundBlueDark,
          onPressed: () {}),
    );
  }
}
