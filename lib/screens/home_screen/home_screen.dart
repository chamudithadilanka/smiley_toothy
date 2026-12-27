import 'package:smiley_toothy/color_theme/profile_look.dart';
import 'package:smiley_toothy/custom_widgets/tooth_outfit.dart';
import 'package:flutter/material.dart';
import '../../service/hive_service.dart';
import '../ai_agent/tooth_chat_screen.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/custom_widgets/animate_on_open.dart';
import 'package:smiley_toothy/custom_widgets/premium_page_route.dart';
import 'package:smiley_toothy/screens/register_screen/register_screen.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/breething_tooth.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/daily_strike_widget.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/home_screen_sidebar.dart';
import 'package:smiley_toothy/screens/notification_screen/notification_screen.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/home_screen_container_box.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/home_screen_container_box_left.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final _profileChanges = HivService.profileChanges;
  bool _isSidebarOpen = false;
  late final _notificationChanges = HivService.notificationChanges;

  void _toggleSidebar() {
    setState(() => _isSidebarOpen = !_isSidebarOpen);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _profileChanges,
    builder: (context, _) => _buildHome(context),
  );

  Widget _buildHome(BuildContext context) {
    final user = HivService.getUser();
    final look = ProfileLook.from(user?.gender);
    final avatar = avatarAssetForIndex(HivService.getAvatarIndex());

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
    String formattedDate = localization.date(
      now,
      localization.currentLanguage == 'si' ? 'MMMM d, EEEE' : 'EEEE, MMMM d',
    );

    return Scaffold(
      body: Stack(
        children: [
          AnimatedContainer(
            key: const ValueKey('home-background'),
            duration:
                MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 350),
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(gradient: look.dashboard),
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
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: look.avatar,
                                    ),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: .12,
                                        ),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: ToothOutfit(look: look, asset: avatar),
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
                                              color: look.nameColor,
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
                              ListenableBuilder(
                                listenable: _notificationChanges,
                                builder: (context, _) {
                                  final count =
                                      HivService.getUnseenNotificationCount();
                                  return IconButton(
                                    tooltip: context.tr('notifications'),
                                    onPressed:
                                        () => notificationDialog(
                                          context,
                                          look: look,
                                        ),
                                    style: IconButton.styleFrom(
                                      backgroundColor: Colors.white.withValues(
                                        alpha: .14,
                                      ),
                                      foregroundColor: Colors.white,
                                    ),
                                    icon: Badge(
                                      isLabelVisible: count > 0,
                                      backgroundColor: const Color(0xffff4568),
                                      label: Text(
                                        count > 99 ? '99+' : '$count',
                                      ),
                                      child: Icon(
                                        Icons.notifications,
                                        size: iconSize,
                                      ),
                                    ),
                                  );
                                },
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
                              SizedBox(width: sw * 0.02),
                              Expanded(child: HomeScreenContainerBoxRight()),
                            ],
                          ),
                        ),
                        SizedBox(height: sh * 0.03),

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
                                  color: look.border,
                                  width: 4,
                                ),
                              ),
                              child: Center(
                                child: Container(
                                  width: innerCircle,
                                  height: innerCircle,
                                  decoration: BoxDecoration(
                                    gradient: RadialGradient(
                                      colors: [
                                        Colors.white.withValues(alpha: .58),
                                        look.border.withValues(alpha: .52),
                                      ],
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
                                  child: BreathingTooth(look: look),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: sh * 0.03),

                        // ================= STRIKE + CHAT BOX =================
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            DailyStrikeWidget(look: look),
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
                                  width: sw * 0.36,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: sw * 0.025,
                                    vertical: sh * 0.014,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient:
                                        look.pink
                                            ? ProfileLook.roseCard
                                            : const LinearGradient(
                                              colors: [
                                                Color(0x66c2cefa),
                                                Color(0x14ffffff),
                                              ],
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                            ),
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.25,
                                      ),
                                      width: 1.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: look.primary.withValues(
                                          alpha: 0.3,
                                        ),
                                        blurRadius: 16,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // Chat icon with glow
                                      Container(
                                        width: sw * 0.16,
                                        height: sw * 0.16,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: RadialGradient(
                                            colors: [
                                              Colors.white.withValues(
                                                alpha: 0.3,
                                              ),
                                              Colors.white.withValues(
                                                alpha: 0.1,
                                              ),
                                            ],
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: look.highlight.withValues(
                                                alpha: 0.5,
                                              ),
                                              blurRadius: 20,
                                              spreadRadius: 10,
                                            ),
                                          ],
                                        ),
                                        child: ClipOval(
                                          child: Padding(
                                            padding: EdgeInsets.all(sw * 0.015),
                                            child: Image.asset(
                                              'assets/image/ai_chat_bot.png',
                                              fit: BoxFit.contain,
                                            ),
                                          ),
                                        ),
                                      ),
                                      SizedBox(height: sh * 0.008),
                                      // Chat label
                                      Text(
                                        localization.t('chat_tooth'),
                                        style: localization.textStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                          fontSize: sw * 0.027,
                                        ),
                                      ),
                                      SizedBox(height: sh * 0.006),
                                      // AI badge
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: sw * 0.02,
                                          vertical: sh * 0.004,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: 0.2,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.auto_awesome,
                                              color: Colors.white.withValues(
                                                alpha: 0.8,
                                              ),
                                              size: sw * 0.03,
                                            ),
                                            SizedBox(width: sw * 0.01),
                                            Text(
                                              'AI',
                                              style: TextStyle(
                                                color: Colors.white.withValues(
                                                  alpha: 0.8,
                                                ),
                                                fontSize: sw * 0.028,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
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
          if (_isSidebarOpen)
            HomeScreenSidebar(onClose: _toggleSidebar, look: look),
        ],
      ),
    );
  }
}
