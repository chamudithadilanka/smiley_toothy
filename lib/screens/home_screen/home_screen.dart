import 'package:flutter/material.dart';
import '../../service/hive_service.dart';
import 'package:smiley_toothy/service/tooth_rewards.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/color_theme/profile_look.dart';
import 'package:smiley_toothy/color_theme/smile_palette.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/custom_widgets/tooth_outfit.dart';
import 'package:smiley_toothy/custom_widgets/porcelain_tooth.dart';
import 'package:smiley_toothy/screens/shop/tooth_shop_screen.dart';
import 'package:smiley_toothy/custom_widgets/animate_on_open.dart';
import 'package:smiley_toothy/custom_widgets/premium_page_route.dart';
import 'package:smiley_toothy/screens/register_screen/register_screen.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/breething_tooth.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/tooth_shop_icon.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/daily_strike_widget.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/home_screen_sidebar.dart';
import 'package:smiley_toothy/screens/notification_screen/notification_screen.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/home_screen_container_box.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/home_screen_container_box_left.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.openCalendar});
  final VoidCallback? openCalendar;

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
    builder: (context, _) => BrightEnamel(child: _buildHome(context)),
  );

  Widget _buildHome(BuildContext context) {
    final user = HivService.getUser();
    final look = ProfileLook.from(user?.gender);
    final rewards = ToothRewards.read();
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
            decoration: BoxDecoration(gradient: rewards.theme.dashboard(look)),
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
                                  child: PetStyle(
                                    hat: rewards.hat,
                                    stage: rewards.stage,
                                    child: ToothOutfit(
                                      look: look,
                                      asset: avatar,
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
                                  child: PetStyle(
                                    hat: rewards.hat,
                                    stage: rewards.stage,
                                    child: BreathingTooth(
                                      look: look,
                                      openCalendar: widget.openCalendar,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: sh * 0.03),

                        // ================= STREAK + SHOP =================
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            DailyStrikeWidget(look: look),
                            SizedBox(width: sw * 0.03),
                            AnimateOnOpen(
                              delay: const Duration(milliseconds: 450),
                              child: _ToothShopCard(
                                look: look,
                                rewards: rewards,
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

class _ToothShopCard extends StatelessWidget {
  const _ToothShopCard({required this.look, required this.rewards});

  final ProfileLook look;
  final ToothRewards rewards;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final sw = size.width;
    final level = localization.format('pet_level', {
      'n': rewards.stage.index + 1,
    });
    final label = context.tr('pet_shop');
    final accent = rewards.theme.accent(look);
    const gold = Color(0xffffdf70);
    void open() => Navigator.of(
      context,
    ).push(PremiumPageRoute<void>(page: const ToothShopScreen()));

    return Semantics(
      button: true,
      label: '$label, $level, ${rewards.coins} ${context.tr('pet_coins')}',
      excludeSemantics: true,
      onTap: open,
      child: Container(
        width: sw * .36,
        decoration: BoxDecoration(
          gradient:
              look.pink
                  ? ProfileLook.roseCard
                  : const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0x55d1f3ff), Color(0x24b9ddff)],
                  ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white30, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: .22),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: const ValueKey('open-shop'),
            borderRadius: BorderRadius.circular(23),
            onTap: open,
            child: Padding(
              padding: EdgeInsets.symmetric(
                vertical: size.height * .014,
                horizontal: sw * .02,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: sw * .20,
                    height: sw * .16,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [Colors.white38, Colors.white10],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Badge(
                      isLabelVisible: rewards.hasGift,
                      backgroundColor: const Color(0xffff425e),
                      smallSize: sw * .025,
                      child: const ToothShopIcon(),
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
                        fontSize: sw * .03,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(height: size.height * .006),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: .22),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: sw * .022,
                        vertical: size.height * .004,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              level,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: sw * .028,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Icon(
                              Icons.monetization_on_rounded,
                              color: gold,
                              size: sw * .038,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${rewards.coins}',
                              style: TextStyle(
                                color: gold,
                                fontSize: sw * .03,
                                fontWeight: FontWeight.bold,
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
