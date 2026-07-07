import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/screens/daily_strike_screen/daily_strike_screen.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/breething_tooth.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/daily_strike_widget.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/home_screen_container_box.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/home_screen_container_box_left.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/home_screen_sidebar.dart';
import 'package:smiley_toothy/custom_widgets/animate_on_open.dart';
import 'package:smiley_toothy/custom_widgets/premium_page_route.dart';
import 'package:smiley_toothy/screens/notification_screen/notification_screen.dart';
import 'package:smiley_toothy/screens/register_screen/register_screen.dart';
import '../../service/hive_service.dart';
import '../ai_agent/tooth_chat_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _notifCount = 0;
  bool _isSidebarOpen = false;

  @override
  void initState() {
    super.initState();
    _refreshNotifCount();
  }

  void _refreshNotifCount() {
    setState(() => _notifCount = HivService.getUnseenNotificationCount());
  }

  void _toggleSidebar() {
    setState(() => _isSidebarOpen = !_isSidebarOpen);
  }

  @override
  Widget build(BuildContext context) {
    final user = HivService.getUser();

    final size = MediaQuery.of(context).size;
    final sw = size.width;
    final sh = size.height;

    final bool isTablet = sw > 600;

    double responsive(double mobile, double tablet) {
      return isTablet ? tablet : mobile;
    }

    final double horizontalPadding = sw * 0.05;
    final double avatarSize = responsive(sw * 0.14, 80);
    final double iconSize = responsive(sw * 0.08, 38);

    final double titleFont = responsive(sw * 0.045, 24);
    final double subtitleFont = responsive(sw * 0.040, 20);

    final double outerCircle = sw * 0.78;
    final double innerCircle = sw * 0.63;

    DateTime now = DateTime.now();
    String formattedDate = DateFormat('EEEE, MMMM d').format(now);

    return Scaffold(
      body: Stack(
        children: [
          Container(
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
                        SizedBox(height: sh * 0.01),
                        // ================= HEADER =================
                        AnimateOnOpen(
                          delay: Duration.zero,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GestureDetector(
                                onTap: _toggleSidebar,
                                child: Container(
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
                                      avatarAssetForIndex(
                                        HivService.getAvatarIndex(),
                                      ),
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: sw * 0.0),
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
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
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
                                              color:
                                                  kMainLoadingIndicatorYellowdark,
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
                              GestureDetector(
                                onTap: () {
                                  setState(() => _notifCount = 0);
                                  HivService.markNotificationsSeen();
                                  notificationDialog(context).then((_) => _refreshNotifCount());
                                },
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Icon(
                                      Icons.notifications,
                                      color: kMainLoadingWhitContainerColor,
                                      size: iconSize,
                                    ),
                                    if (_notifCount > 0)
                                      Positioned(
                                        top: -4,
                                        right: -4,
                                        child: Container(
                                          padding: const EdgeInsets.all(3),
                                          decoration: const BoxDecoration(
                                            color: Colors.red,
                                            shape: BoxShape.circle,
                                          ),
                                          constraints: const BoxConstraints(
                                            minWidth: 18,
                                            minHeight: 18,
                                          ),
                                          child: Text(
                                            _notifCount > 99 ? '99+' : '$_notifCount',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: sh * 0.035),

                        // ================= BOXES =================
                        AnimateOnOpen(
                          delay: const Duration(milliseconds: 150),
                          child: Row(
                            children: [
                              Expanded(child: HomeScreenContainerBoxLeft()),
                              SizedBox(width: sw * 0.04),
                              Expanded(child: HomeScreenContainerBoxRight()),
                            ],
                          ),
                        ),
                        SizedBox(height: sh * 0.07),

                        // ================= TOOTH =================
                        AnimateOnOpen(
                          delay: const Duration(milliseconds: 300),
                          child: Center(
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
                                    color: kMainLoadingWhitContainerColor
                                        .withValues(alpha: 0.4),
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
                        ),
                        SizedBox(height: sh * 0.0),

                        // ================= STRIKE + CHAT BOX =================
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const DailyStrikeWidget(),
                            SizedBox(width: sw * 0.03),
                            AnimateOnOpen(
                              delay: const Duration(milliseconds: 450),
                              child: GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    PremiumPageRoute(
                                      page: const ToothChatScreen(),
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: sw * 0.06,
                                    vertical: sh * 0.038,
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
                                      Icon(
                                        Icons.bolt_sharp,
                                        color: Colors.white,
                                        size: sw * 0.07,
                                      ),
                                      SizedBox(height: sw * 0.01),
                                      Text(
                                        'Chat',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                          fontSize: sw * 0.035,
                                        ),
                                      ),
                                      SizedBox(height: sw * 0.005),
                                      Text(
                                        'Tooth',
                                        style: TextStyle(
                                          color: Colors.white.withValues(alpha: 0.7),
                                          fontSize: sw * 0.025,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_isSidebarOpen)
            GestureDetector(
              onTap: _toggleSidebar,
              child: Container(color: Colors.black.withValues(alpha: 0.5)),
            ),
          if (_isSidebarOpen) HomeScreenSidebar(onClose: _toggleSidebar),
        ],
      ),
    );
  }
}
