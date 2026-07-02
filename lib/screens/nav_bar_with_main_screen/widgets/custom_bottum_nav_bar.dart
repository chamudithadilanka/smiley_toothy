import 'package:flutter/material.dart';
import 'package:smiley_toothy/screens/nav_bar_with_main_screen/widgets/nav_item.dart';
import '../../../color_theme/color_theme.dart';

class CustomBottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemTapped;

  const CustomBottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onItemTapped,
  });

  static const _primaryBlue = Color(0xFF2563EB);
  static const _lightBlue   = Color(0xFF60A5FA);
  static final  Color _backgroundColor = kMainBackgroundBlueDark;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;

    // ✅ All sizes scale with screen — no hardcoded values
    final isTablet       = mq.size.shortestSide >= 600;
    final navBarHeight   = isTablet ? sh * 0.110 : sh * 0.095;
    final floatingBtnSize = isTablet ? sw * 0.140 : sw * 0.175;
    final overlapAmount  = floatingBtnSize * 0.28;
    final iconSize       = isTablet ? sw * 0.040 : sw * 0.055;
    final calIconSize    = selectedIndex == 1
        ? iconSize * 1.20
        : iconSize;

    return ColoredBox(
      color: _backgroundColor,
      child: SizedBox(
        height: navBarHeight + overlapAmount,
        child: Stack(
          clipBehavior: Clip.none,
          children: [

            // ── White bar ──
            Positioned(
              bottom: 0,
              left:   0,
              right:  0,
              height: navBarHeight,
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft:  Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color:      Color(0x14000000),
                      blurRadius: 20,
                      offset:     Offset(0, -4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    NavItem(
                      icon:          Icons.home_rounded,
                      index:         0,
                      selectedIndex: selectedIndex,
                      onTap:         onItemTapped,
                      primaryColor:  _primaryBlue,
                    ),
                    // ✅ Gap scales with floating button size
                    SizedBox(width: floatingBtnSize + sw * 0.04),
                    NavItem(
                      icon:          Icons.person_outline_rounded,
                      index:         2,
                      selectedIndex: selectedIndex,
                      onTap:         onItemTapped,
                      primaryColor:  _primaryBlue,
                    ),
                  ],
                ),
              ),
            ),

            // ── Floating center button ──
            Positioned(
              top:   0,
              left:  0,
              right: 0,
              child: Center(
                child: GestureDetector(
                  onTap: () => onItemTapped(1),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width:  floatingBtnSize,
                    height: floatingBtnSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const RadialGradient(
                        colors: [_lightBlue, _primaryBlue],
                        center: Alignment.topLeft,
                        radius: 1.4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:        _primaryBlue.withValues(alpha: 0.4),
                          blurRadius:   20,
                          spreadRadius: 4,
                          offset:       const Offset(0, 4),
                        ),
                        BoxShadow(
                          color:        _lightBlue.withValues(alpha: 0.3),
                          blurRadius:   40,
                          spreadRadius: 10,
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.calendar_month_rounded,
                      color: Colors.white,
                      size:  calIconSize,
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