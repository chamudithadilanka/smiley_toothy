import 'widgets/home_tour.dart';
import 'package:flutter/material.dart';
import '../../service/hive_service.dart';
import 'widgets/tooth_water_bubble.dart';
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
  const HomeScreen({super.key, this.openCalendar, this.tour, this.selectTab});
  final ValueChanged<int>? selectTab;
  final VoidCallback? openCalendar;
  final HomeTourTargets? tour;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final _profileChanges = HivService.profileChanges;
  late final _notificationChanges = HivService.notificationChanges;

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
              child: LayoutBuilder(
                builder: (context, box) {
                  final wide = box.maxWidth > box.maxHeight * 1.15;
                  final width = wide ? box.maxWidth / 2 : box.maxWidth;
                  // The cards use MediaQuery for their artwork and type sizes.
                  // Keep their measurements local to the available dashboard.
                  final panel = Size(width, box.maxHeight);
                  return MediaQuery(
                    data: MediaQuery.of(context).copyWith(size: panel),
                    child: _dashboard(
                      context,
                      look,
                      rewards,
                      avatar,
                      user?.name ?? '',
                      panel,
                      wide,
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dashboard(
    BuildContext context,
    ProfileLook look,
    ToothRewards rewards,
    String avatar,
    String name,
    Size panel,
    bool wide,
  ) {
    final sw = panel.width;
    final bool isTablet = sw > 600;

    double responsive(double mobile, double tablet) {
      return isTablet ? tablet : mobile;
    }

    final double avatarSize = responsive(sw * 0.14, 80);
    final double iconSize = responsive(sw * 0.08, 38);

    final double titleFont = responsive(sw * 0.038, 24);
    final double subtitleFont = responsive(sw * 0.040, 20);

    final double outerCircle = sw * 0.78;
    final double innerCircle = sw * 0.63;

    DateTime now = DateTime.now();
    String formattedDate = localization.date(
      now,
      localization.currentLanguage == 'si' ? 'MMMM d, EEEE' : 'EEEE, MMMM d',
    );

    final header = AnimateOnOpen(
      delay: Duration.zero,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            key: widget.tour?[HomeTip.menu],
            tooltip: context.tr('menu'),
            padding: EdgeInsets.zero,
            onPressed: () => HomeScreenSidebar.open(
              context,
              currentTab: 0,
              selectTab: widget.selectTab,
            ),
            icon: Container(
              width: avatarSize,
              height: avatarSize,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: look.avatar,
                ),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .12),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: PetStyle(
                hat: rewards.hat,
                stage: rewards.stage,
                child: ToothOutfit(look: look, asset: avatar),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    formattedDate,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: kMainLoadingWhitContainerColor,
                      fontSize: titleFont,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset('assets/image/hello.png', width: sw * 0.10),
                    SizedBox(width: sw * 0.01),
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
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
              final count = HivService.getUnseenNotificationCount();
              return IconButton(
                key: widget.tour?[HomeTip.bell],
                tooltip: context.tr('notifications'),
                onPressed: () => notificationDialog(context, look: look),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: .14),
                  foregroundColor: Colors.white,
                ),
                icon: Badge(
                  isLabelVisible: count > 0,
                  backgroundColor: const Color(0xffff4568),
                  label: Text(count > 99 ? '99+' : '$count'),
                  child: ShaderMask(
                    blendMode: BlendMode.modulate,
                    shaderCallback: const RadialGradient(
                      center: Alignment(-.22, -.32),
                      radius: .63,
                      colors: [
                        Colors.white,
                        Color(0xfff8fbff),
                        Color(0xffd2e3fa),
                        Colors.white,
                      ],
                      stops: [0, .42, .80, 1],
                    ).createShader,
                    child: Icon(
                      Icons.notifications,
                      size: iconSize,
                      shadows: [
                        Shadow(
                          color: const Color(0x55082052),
                          offset: Offset(0, iconSize * .09),
                          blurRadius: iconSize * .11,
                        ),
                        Shadow(
                          color: const Color(0xffb4cbed),
                          offset: Offset(0, iconSize * .045),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
    final cards = AnimateOnOpen(
      key: const ValueKey('home-reminders'),
      delay: const Duration(milliseconds: 150),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: HomeScreenContainerBoxLeft(
                key: widget.tour?[HomeTip.nextBrush],
              ),
            ),
            SizedBox(width: sw * 0.02),
            Expanded(
              child: HomeScreenContainerBoxRight(
                key: widget.tour?[HomeTip.tracker],
              ),
            ),
          ],
        ),
      ),
    );
    final companion = AnimateOnOpen(
      delay: const Duration(milliseconds: 300),
      child: Center(
        child: Stack(
          alignment: Alignment.topCenter,
          clipBehavior: Clip.none,
          children: [
            ToothWaterBubble(
              key: const ValueKey('home-ring'),
              diameter: outerCircle,
              innerDiameter: innerCircle,
              tint: rewards.theme.bubbleTint(look),
              targetKey: widget.tour?[HomeTip.toothy],
            ),
            Padding(
              padding: EdgeInsets.only(top: (outerCircle - innerCircle) / 2),
              child: PetStyle(
                hat: rewards.hat,
                stage: rewards.stage,
                child: BreathingTooth(
                  diameter: innerCircle,
                  look: look,
                  openCalendar: widget.openCalendar,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    final actions = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        DailyStrikeWidget(key: widget.tour?[HomeTip.streak], look: look),
        SizedBox(width: sw * 0.03),
        AnimateOnOpen(
          delay: const Duration(milliseconds: 450),
          child: _ToothShopCard(
            key: widget.tour?[HomeTip.shop],
            look: look,
            rewards: rewards,
          ),
        ),
      ],
    );

    // Each row can shrink independently on short screens. The dashboard
    // never needs a scroll gesture to reach the shop or the brushing action.
    Widget section(int flex, Widget child) => Flexible(
      flex: flex,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(width: sw * .9, child: child),
      ),
    );
    final space = ((panel.height - sw * 1.55) * .22).clamp(10.0, 34.0);
    if (wide) {
      return Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                section(24, header),
                section(33, cards),
                section(43, actions),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(width: sw * .9, child: companion),
              ),
            ),
          ),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          section(12, header),
          SizedBox(height: space),
          section(18, cards),
          const SizedBox(height: 35),
          section(47, companion),
          SizedBox(height: space),
          section(23, actions),
        ],
      ),
    );
  }
}

class _ToothShopCard extends StatelessWidget {
  const _ToothShopCard({
    super.key,
    required this.look,
    required this.rewards,
  });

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
