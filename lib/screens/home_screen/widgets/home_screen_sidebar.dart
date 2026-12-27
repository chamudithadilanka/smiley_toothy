import 'package:smiley_toothy/color_theme/profile_look.dart';
import 'package:flutter/material.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/screens/ai_agent/tooth_chat_screen.dart';
import 'package:smiley_toothy/screens/health_dashboard/health_dashboard_screen.dart';
import 'package:smiley_toothy/screens/brush_history_screen/brush_history_screen.dart';
import 'package:smiley_toothy/screens/calender_screen/calender_screen.dart';
import 'package:smiley_toothy/screens/help_support/help_support_screen.dart';
import 'package:smiley_toothy/screens/profile_screen/profile_screen.dart';
import 'package:smiley_toothy/custom_widgets/premium_page_route.dart';

class HomeScreenSidebar extends StatefulWidget {
  final VoidCallback onClose;

  final ProfileLook look;
  const HomeScreenSidebar({super.key, required this.onClose,this.look=ProfileLook.classic});

  @override
  State<HomeScreenSidebar> createState() => _HomeScreenSidebarState();
}

class _HomeScreenSidebarState extends State<HomeScreenSidebar>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _navigateTo(Widget page) {
    Navigator.of(context, rootNavigator: true).push(
      PremiumPageRoute(page: page),
    );
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final sw = size.width;
    final sh = size.height;

    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(-1.0, 0.0),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
      ),
      child: Container(
        width: sw * 0.75,
        height: sh,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              widget.look.background.first.withValues(alpha: 0.95),
              widget.look.background.last.withValues(alpha: 0.95),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 20,
              spreadRadius: 5,
            ),
          ],
        ),
        child: SafeArea(
          child: Column(
            children: [
              // ── Header ──
              Padding(
                padding: EdgeInsets.all(sw * 0.05),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      localization.t('menu'),
                      style: TextStyle(
                        color: kMainLoadingWhitContainerColor,
                        fontSize: sw * 0.06,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    GestureDetector(
                      onTap: widget.onClose,
                      child: Icon(
                        Icons.close,
                        color: kMainLoadingWhitContainerColor,
                        size: sw * 0.07,
                      ),
                    ),
                  ],
                ),
              ),

              Divider(
                color: kMainLoadingWhitContainerColor.withValues(alpha: 0.2),
                thickness: 1,
                indent: sw * 0.05,
                endIndent: sw * 0.05,
              ),

              // ── Menu Items ──
              Expanded(
                child: ListView(
                  padding: EdgeInsets.symmetric(vertical: sh * 0.02),
                  children: [
                    _SidebarMenuItem(
                      icon: Icons.home_rounded,
                      label: localization.t('home'),
                      onTap: widget.onClose,
                      sw: sw,
                    ),
                    _SidebarMenuItem(
                      icon: Icons.calendar_today_rounded,
                      label: localization.t('calendar'),
                      onTap: () => _navigateTo(const CalenderScreen()),
                      sw: sw,
                    ),
                    _SidebarMenuItem(
                      icon: Icons.history_rounded,
                      label: localization.t('brush_history'),
                      onTap: () => _navigateTo(const BrushHistoryScreen()),
                      sw: sw,
                    ),
                    _SidebarMenuItem(
                      icon: Icons.person_rounded,
                      label: localization.t('profile'),
                      onTap: () => _navigateTo(const ProfileScreen()),
                      sw: sw,
                    ),
                    _SidebarMenuItem(
                      icon: Icons.insights_rounded,
                      label: localization.t('my_progress'),
                      onTap: () => _navigateTo(MyProgressScreen(look: widget.look)),
                      sw: sw,
                    ),
                    _SidebarMenuItem(
                      icon: Icons.emoji_emotions_rounded,
                      label: localization.t('fun_friend'),
                      onTap: () => _navigateTo(FunToothFriendScreen(look: widget.look)),
                      sw: sw,
                    ),
                    _SidebarMenuItem(
                      icon: Icons.settings_rounded,
                      label: localization.t('settings'),
                      onTap: widget.onClose,
                      sw: sw,
                    ),
                    _SidebarMenuItem(
                      icon: Icons.help_rounded,
                      label: localization.t('help_support'),
                      onTap: () => _navigateTo(const HelpSupportScreen()),
                      sw: sw,
                    ),
                  ],
                ),
              ),

              // ── Footer ──
              Padding(
                padding: EdgeInsets.all(sw * 0.05),
                child: Column(
                  children: [
                    Divider(
                      color: kMainLoadingWhitContainerColor.withValues(alpha: 0.2),
                      thickness: 1,
                    ),
                    SizedBox(height: sh * 0.02),
                    Text(
                      'v1.0.0',
                      style: TextStyle(
                        color: kMainLoadingWhitContainerColor.withValues(alpha: 0.6),
                        fontSize: sw * 0.03,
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
}

class _SidebarMenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double sw;

  const _SidebarMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.sw,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.symmetric(
          horizontal: sw * 0.04,
          vertical: sw * 0.02,
        ),
        padding: EdgeInsets.symmetric(
          horizontal: sw * 0.04,
          vertical: sw * 0.035,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: kMainLoadingIndicatorYellowdark,
              size: sw * 0.06,
            ),
            SizedBox(width: sw * 0.04),
            Expanded(child: Text(
              label,
              style: TextStyle(
                color: kMainLoadingWhitContainerColor,
                fontSize: sw * 0.04,
                fontWeight: FontWeight.w500,
              ),
            )),
          ],
        ),
      ),
    );
  }
}
