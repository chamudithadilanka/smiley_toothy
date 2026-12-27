import 'color_theme.dart';
import 'package:flutter/material.dart';

/// Derived from the profile so a saved edit also updates every open tab.
enum ProfileLook {
  classic,
  ocean,
  blossom;

  static ProfileLook from(String? gender) => switch (gender
      ?.trim()
      .toLowerCase()) {
    'male' => ocean,
    'female' => blossom,
    _ => classic,
  };

  bool get pink => this == blossom;
  Color get primary => pink ? const Color(0xffb52982) : const Color(0xff155ee2);
  Color get highlight =>
      pink ? const Color(0xffff8bc0) : const Color(0xff66c7ff);
  Color get paper => pink ? const Color(0xfffff3fa) : kProfileBackground;
  Color get calendarAccent => pink ? primary : kMainBackgroundBlueDark;
  Color get calendarBase => pink ? background.last : kMainBackgroundBlueDark;

  Gradient calendarGradient({double radius = .5}) =>
      pink
          ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [background.first, const Color(0xffbf3b88), calendarBase],
          )
          : RadialGradient(
            colors: const [
              kMainBackgroundBlueNormal,
              kMainBackgroundBlueDark,
              kMainBackgroundBlueDark,
            ],
            radius: radius,
          );
  Color get border => pink ? const Color(0xffffd6ec) : const Color(0xffa7ecff);
  Color get nameColor =>
      pink ? const Color(0xffffedba) : const Color(0xffffe486);
  List<Color> get header =>
      pink
          ? const [Color(0xff8634a2), Color(0xffba307f), Color(0xffe25389)]
          : const [Color(0xff1248be), Color(0xff1469de), Color(0xff1598ec)];
  List<Color> get avatar =>
      pink
          ? const [Color(0xffffeef6), Color(0xffff9cca)]
          : const [Color(0xffd9faff), Color(0xff78beff)];
  List<Color> get background => switch (this) {
    ocean => const [Color(0xff0b55ce), Color(0xff1386f4), Color(0xff103db4)],
    blossom => const [Color(0xffa62976), Color(0xffe85896), Color(0xffb42660)],
    classic => const [
      kMainBackgroundBlueDark,
      kMainBackgroundBlueNormal,
      kMainBackgroundBlueDark,
    ],
  };
  static const roseCard = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x55fff2f5), Color(0x24ffb9cd)],
  );
  LinearGradient get dashboard => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: background,
    stops: const [0, .48, 1],
  );
}
