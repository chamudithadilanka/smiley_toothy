import 'profile_look.dart';
import 'package:flutter/material.dart';
import '../service/tooth_rewards.dart';

extension SmilePalette on SmileTheme {
  List<Color> colors(ProfileLook look) => switch (this) {
    SmileTheme.original => look.background,
    SmileTheme.lagoon => const [
      Color(0xff005069),
      Color(0xff009c99),
      Color(0xff005468),
    ],
    SmileTheme.sunset => const [
      Color(0xff9d234d),
      Color(0xffe56039),
      Color(0xff90244e),
    ],
    SmileTheme.galaxy => const [
      Color(0xff2d216d),
      Color(0xff8551cb),
      Color(0xff332061),
    ],
  };
  LinearGradient dashboard(ProfileLook look) =>
      this == SmileTheme.original
          ? look.dashboard
          : LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors(look),
          );
  Gradient calendar(ProfileLook look) =>
      this == SmileTheme.original ? look.calendarGradient() : dashboard(look);
  Color accent(ProfileLook look) =>
      this == SmileTheme.original ? look.primary : colors(look).first;
  Color bubbleTint(ProfileLook look) => switch (this) {
    SmileTheme.original => look.border,
    SmileTheme.lagoon => const Color(0xff92ffed),
    SmileTheme.sunset => const Color(0xffffd2a1),
    SmileTheme.galaxy => const Color(0xffdcc4ff),
  };
  Color base(ProfileLook look) =>
      this == SmileTheme.original ? look.calendarBase : colors(look).last;
}
