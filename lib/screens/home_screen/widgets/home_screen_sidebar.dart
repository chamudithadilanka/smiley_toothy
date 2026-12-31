import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../custom_widgets/premium_page_route.dart';
import '../../../custom_widgets/routine_page.dart';
import '../../../l10n/localization_service.dart';
import '../../../service/hive_service.dart';
import '../../ai_agent/tooth_chat_screen.dart';
import '../../brush_history_screen/brush_history_screen.dart';
import '../../calender_screen/calender_screen.dart';
import '../../health_dashboard/health_dashboard_screen.dart';
import '../../help_support/help_support_screen.dart';
import '../../profile_screen/profile_screen.dart';
import '../../settings_screen/settings_screen.dart';
import '../home_screen.dart';

enum _Destination {
  home('home', Icons.home_rounded, 0),
  calendar('calendar', Icons.calendar_month_rounded, 1),
  history('brush_history', Icons.history_rounded),
  progress('my_progress', Icons.insights_rounded),
  friend('fun_friend', Icons.emoji_emotions_rounded),
  profile('profile', Icons.person_rounded, 2),
  settings('settings', Icons.settings_rounded),
  help('help_support', Icons.help_outline_rounded);

  const _Destination(this.label, this.icon, [this.tab]);
  final String label;
  final IconData icon;
  final int? tab;
}

class HomeScreenSidebar extends StatelessWidget {
  const HomeScreenSidebar({super.key, required this.currentTab});
  final int currentTab;

  static Future<void> open(
    BuildContext context, {
    required int currentTab,
    ValueChanged<int>? selectTab,
  }) async {
    if (ModalRoute.isCurrentOf(context) == false) return;
    final destination = await showGeneralDialog<_Destination>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: const Color(0x850b1836),
      transitionDuration:
          MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 270),
      pageBuilder: (_, _, _) => HomeScreenSidebar(currentTab: currentTab),
      transitionBuilder:
          (_, animation, _, child) => SlideTransition(
            position: Tween(
              begin: const Offset(-1, 0),
              end: Offset.zero,
            ).chain(CurveTween(curve: Curves.easeOutCubic)).animate(animation),
            child: child,
          ),
    );
    if (!context.mounted ||
        destination == null ||
        currentTab == destination.tab) {
      return;
    }
    if (destination.tab != null && selectTab != null) {
      selectTab(destination.tab!);
      return;
    }
    final look = RoutinePalette().look;
    final page = switch (destination) {
      _Destination.home => const HomeScreen(),
      _Destination.calendar => const CalenderScreen(),
      _Destination.profile => const ProfileScreen(),
      _Destination.history => const BrushHistoryScreen(),
      _Destination.progress => MyProgressScreen(look: look),
      _Destination.friend => FunToothFriendScreen(look: look),
      _Destination.settings => const SettingsScreen(),
      _Destination.help => const HelpSupportScreen(),
    };
    final navigator = Navigator.of(context, rootNavigator: true);
    if (destination == _Destination.home && navigator.canPop()) {
      navigator.popUntil((route) => route.isFirst);
    } else {
      await navigator.push(PremiumPageRoute<void>(page: page));
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = RoutinePalette();
    final rewards = palette.rewards;
    final name = HivService.getUser()?.name.trim() ?? '';
    void choose([_Destination? item]) {
      if (ModalRoute.isCurrentOf(context) == true) Navigator.pop(context, item);
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(
        width: math.min(360, MediaQuery.sizeOf(context).width * .85),
        height: double.infinity,
        child: Material(
          color: Colors.white,
          clipBehavior: Clip.antiAlias,
          borderRadius: const BorderRadius.horizontal(
            right: Radius.circular(30),
          ),
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(gradient: palette.gradient),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 12, 22),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                context.tr('menu'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  fontSize: 22,
                                ),
                              ),
                            ),
                            CloseButton(
                              color: Colors.white,
                              onPressed: () => choose(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            palette.avatar(64),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name.isEmpty
                                        ? context.tr('app_name')
                                        : name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        localization.format('pet_level', {
                                          'n': rewards.stage.index + 1,
                                        }),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.monetization_on_rounded,
                                            color: Color(0xffffdd76),
                                            size: 18,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${rewards.coins}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 14, 12, 20),
                  child: Column(
                    children: [
                      for (final item in _Destination.values) ...[
                        if (item == _Destination.profile)
                          const Divider(
                            height: 24,
                            indent: 12,
                            endIndent: 12,
                            color: Color(0xffe9edf6),
                          ),
                        ListTile(
                          key: ValueKey('menu-${item.label}'),
                          selected: item.tab == currentTab,
                          selectedTileColor: palette.accent.withValues(
                            alpha: .09,
                          ),
                          selectedColor: palette.accent,
                          textColor: routineInk,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(17),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 2,
                          ),
                          leading: RoutineIcon(item.icon, switch (item) {
                            _Destination.history => const Color(0xff008578),
                            _Destination.progress => const Color(0xff7355c9),
                            _Destination.friend => const Color(0xffc36a12),
                            _ => palette.accent,
                          }),
                          title: Text(
                            context.tr(item.label),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          trailing: Icon(
                            item.tab == currentTab
                                ? Icons.check_circle_rounded
                                : Icons.chevron_right_rounded,
                            color:
                                item.tab == currentTab
                                    ? palette.accent
                                    : const Color(0xff9aa8bf),
                            size: 20,
                          ),
                          onTap: () => choose(item),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
