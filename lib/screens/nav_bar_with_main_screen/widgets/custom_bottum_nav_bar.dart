import 'package:smiley_toothy/color_theme/profile_look.dart';
import 'package:smiley_toothy/color_theme/smile_palette.dart';
import 'package:smiley_toothy/service/tooth_rewards.dart';
import 'package:flutter/material.dart';
import 'package:smiley_toothy/screens/nav_bar_with_main_screen/widgets/nav_item.dart';
import '../../home_screen/widgets/home_tour.dart';

const tabTransitionDuration = Duration(milliseconds: 260);
const tabTransitionCurve = Curves.easeInOut;

class CustomBottomNavBar extends StatelessWidget {
  final ProfileLook look;
  final SmileTheme theme;
  final int selectedIndex;
  final ValueChanged<int> onItemTapped;
  final HomeTourTargets? tour;

  const CustomBottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onItemTapped,
    this.look = ProfileLook.classic,
    this.theme = SmileTheme.original,
    this.tour,
  });

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final side = mq.size.shortestSide;
    final navBarHeight = (side * 0.17).clamp(64.0, 76.0);
    final floatingBtnSize = (side * 0.17).clamp(56.0, 72.0);
    final overlapAmount = floatingBtnSize * 0.30;
    final calIconSize = floatingBtnSize * (selectedIndex == 1 ? 0.48 : 0.42);
    final height = navBarHeight + overlapAmount + mq.padding.bottom;
    final backdrop = switch (selectedIndex) {
      0 => theme.colors(look).last,
      2 => look.paper,
      _ => theme.base(look),
    };
    final primary = theme.accent(look);
    final highlight = theme == SmileTheme.original ? look.highlight : theme.colors(look)[1];
    final duration =
        MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : tabTransitionDuration;

    // Blend with the page at the top edge throughout the tab transition.
    return AnimatedContainer(
      duration: duration,
      curve: tabTransitionCurve,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [backdrop.withValues(alpha: 0), backdrop],
          stops: [0, overlapAmount / height],
        ),
      ),
      child: SizedBox(
        height: height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // ── White bar ──
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              top: overlapAmount,
              child: Container(
                padding: EdgeInsets.only(bottom: mq.padding.bottom),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 20,
                      offset: Offset(0, -4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    NavItem(
                      icon: Icons.home_rounded,
                      index: 0,
                      selectedIndex: selectedIndex,
                      onTap: onItemTapped,
                      primaryColor: primary,
                    ),
                    // ✅ Gap scales with floating button size
                    SizedBox(width: floatingBtnSize + 12),
                    NavItem(
                      key: tour?[HomeTip.profile],
                      icon: Icons.person_outline_rounded,
                      index: 2,
                      selectedIndex: selectedIndex,
                      onTap: onItemTapped,
                      primaryColor: primary,
                    ),
                  ],
                ),
              ),
            ),

            // ── Floating center button ──
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Center(
                child: GestureDetector(
                  key: tour?[HomeTip.calendar],
                  onTap: () => onItemTapped(1),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: floatingBtnSize,
                    height: floatingBtnSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [highlight, primary],
                        center: Alignment.topLeft,
                        radius: 1.4,
                      ),
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: primary.withValues(alpha: .25),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: TweenAnimationBuilder<double>(
                      duration: duration,
                      curve: tabTransitionCurve,
                      tween: Tween(end: calIconSize),
                      builder:
                          (_, size, _) => Icon(
                            Icons.calendar_month_rounded,
                            color: Colors.white,
                            size: size,
                          ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
