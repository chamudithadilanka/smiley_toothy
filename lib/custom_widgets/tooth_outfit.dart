import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../color_theme/profile_look.dart';
import '../service/tooth_rewards.dart';
import 'porcelain_tooth.dart';

part 'tooth_accessories.dart';

/// Align the visible enamel in the square shared by the different poses.
/// Hearts, brush and headwear are outside the measured body.
enum ToothFrame {
  // Both give a visible height of about half the screen width on a phone.
  dashboard(.79, .53),
  game(.67, .50),
  // The scrub board has its own fixed plaque and touch coordinates.
  wash(.73, .50);

  const ToothFrame(this.height, this.centerY);
  final double height, centerY;

  // Centre and height of the tooth in a 230-square BoxFit.contain preview.
  (double, Offset) _layout(String asset) {
    final (x, y, h) = switch (asset.split('/').last) {
      'lovly_tooth.png' => (108.0, 122.5, 157.0),
      'sad.png' => (113.0, 112.5, 173.0),
      'crash.png' => (109.0, 124.0, 154.0),
      _ => (115.0, 113.5, 167.0),
    };
    final scale = height * 230 / h;
    final shift = Offset(.5, centerY) - Offset(x, y) * (scale / 230);
    return (scale, shift);
  }

  Offset point(String asset, Offset point, double side) {
    final (scale, shift) = _layout(asset);
    return point * scale + shift * side;
  }

  Widget place(String asset, Widget child) {
    final (scale, shift) = _layout(asset);
    return FractionalTranslation(
      translation: shift,
      child: Transform.scale(
        alignment: Alignment.topLeft,
        scale: scale,
        child: child,
      ),
    );
  }
}

class PetStyle extends InheritedWidget {
  const PetStyle({
    super.key,
    required this.hat,
    required this.stage,
    required super.child,
  });
  final Headwear hat;
  final Growth stage;
  @override
  bool updateShouldNotify(PetStyle oldWidget) =>
      hat != oldWidget.hat || stage != oldWidget.stage;
}

/// The sprite and its accessory share one transform, including during taps.
class ToothOutfit extends StatelessWidget {
  const ToothOutfit({
    super.key,
    required this.look,
    required this.asset,
    this.showEvolutionStars = true,
    this.frame,
    this.reserveHatSpace = false,
    this.child,
  });
  final ProfileLook look;
  final String asset;
  final bool showEvolutionStars;
  final ToothFrame? frame;
  final bool reserveHatSpace;
  final Widget? child;

  static (double, double, double, double) _fit(String asset, Headwear hat) {
    // Crown center, top and width in a 160 x 160 BoxFit.contain viewport.
    final (x, y, w) = switch (asset.split('/').last) {
      'happy.png' => (73.0, 37.0, 91.0),
      'sad.png' => (79.0, 21.0, 106.0),
      'splash_screen_teeth.png' => (80.0, 40.0, 71.0),
      'lovly_tooth.png' => (76.0, 33.0, 97.0),
      'smile_teeth_with_brush.png' => (74.0, 10.0, 111.0),
      'hello.png' => (80.0, 20.0, 88.0),
      'crash.png' => (76.0, 35.0, 87.0),
      _ => (80.0, 24.0, 105.0),
    };
    final top =
        y -
        w *
            switch (hat) {
              Headwear.original => 0.0,
              Headwear.cap => .36,
              Headwear.bow => .19,
              Headwear.wizard => .56,
              Headwear.crown => .34,
              Headwear.kitten => .35,
              Headwear.berry || Headwear.pirate => .44,
              Headwear.headphones => .22,
              Headwear.panda => .43,
              Headwear.bunny => .54,
              Headwear.dragon => .49,
              _ => .25,
            };
    final shift = math.max(0.0, 4 - top);
    return (x, y, w, shift);
  }

  @override
  Widget build(BuildContext context) {
    final artwork = Image.asset(
      asset,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
    // The greeting asset is lettering. Pair it with a face for the avatar.
    final face =
        child ??
        (asset == 'assets/image/hello.png'
            ? Stack(
              fit: StackFit.expand,
              children: [
                FractionallySizedBox(
                  alignment: Alignment.topCenter,
                  heightFactor: .84,
                  child: PorcelainTooth.asset('assets/image/normal.png'),
                ),
                FractionallySizedBox(
                  alignment: Alignment.bottomCenter,
                  heightFactor: .45,
                  child: artwork,
                ),
              ],
            )
            : PorcelainTooth(child: artwork));
    final style = context.dependOnInheritedWidgetOfExactType<PetStyle>();
    // Registration previews keep their profile styling until a shop
    // selection is available. Original always means no headwear.
    final hat =
        style?.hat ??
        switch (look) {
          ProfileLook.ocean => Headwear.cap,
          ProfileLook.blossom => Headwear.bow,
          ProfileLook.classic => Headwear.original,
        };
    final stage = style?.stage ?? Growth.seed;
    if (hat == Headwear.original && stage == Growth.seed && !reserveHatSpace) {
      if (frame != null) return frame!.place(asset, face);
      return face;
    }
    final (x, y, w, shift) = _fit(
      asset,
      reserveHatSpace ? Headwear.wizard : hat,
    );
    final dressed = CustomPaint(
      painter:
          stage == Growth.seed
              ? null
              : _Evolution(stage, showStars: showEvolutionStars),
      foregroundPainter:
          hat == Headwear.original
              ? null
              : _Accessory(
                hat,
                x,
                y,
                w,
                compact: frame != null,
                leftBow: const {
                  'happy.png',
                  'lovly_tooth.png',
                  'crash.png',
                }.contains(asset.split('/').last),
              ),
      child: SizedBox.expand(child: face),
    );
    if (frame != null) return frame!.place(asset, dressed);
    final scale = 160 / (160 + shift);
    return Center(
      child: AspectRatio(
        aspectRatio: 1,
        child: FractionalTranslation(
          translation: Offset(0, shift * scale / 320),
          child: Transform.scale(scale: scale, child: dressed),
        ),
      ),
    );
  }
}

class _Accessory extends CustomPainter {
  const _Accessory(
    this.hat,
    this.x,
    this.y,
    this.width, {
    required this.leftBow,
    required this.compact,
  });
  final bool leftBow;
  final bool compact;
  final Headwear hat;
  final double x, y, width;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 160);
    canvas.translate(x, y);
    canvas.scale(width / 100);
    // Fit tall hats into the headroom without shrinking the tooth.
    if (compact && hat == Headwear.wizard) {
      // Seat the brim a little lower so the tip fits without flattening
      // the cone, star or round gem.
      canvas.translate(0, 2);
      canvas.scale(.74);
    } else if (compact) {
      final height = switch (hat) {
        Headwear.bunny => .64,
        Headwear.panda ||
        Headwear.dragon ||
        Headwear.berry ||
        Headwear.pirate => .78,
        _ => 1.0,
      };
      canvas.scale(1.0, height);
    }
    if (hat == Headwear.bow) {
      canvas.translate(leftBow ? -28 : 29, 2);
      canvas.rotate(leftBow ? -.31 : .31);
      _bow(canvas);
    } else if (hat == Headwear.cap) {
      canvas.translate(-5, 6);
      canvas.rotate(-.115);
      _cap(canvas);
    } else {
      if (const {
        Headwear.halo,
        Headwear.wizard,
        Headwear.flower,
        Headwear.crown,
      }.contains(hat)) {
        canvas.rotate(-.09);
      }
      _special(canvas, hat);
    }
    canvas.restore();
  }

  Paint _gradient(Rect rect, List<Color> colors) =>
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(rect);
  Paint _line(Color color, double width) =>
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width;

  void _cap(Canvas c) {
    final crown =
        Path()
          ..moveTo(-42, -1)
          ..cubicTo(-42, -47, 32, -55, 42, -2)
          ..quadraticBezierTo(43, 5, 38, 5)
          ..quadraticBezierTo(5, -7, -42, 3)
          ..close();
    c.drawShadow(crown, const Color(0xff102e69), 3, false);
    c.drawPath(
      crown,
      _gradient(crown.getBounds(), const [
        Color(0xff68ddff),
        Color(0xff1e83fa),
        Color(0xff1548bf),
      ]),
    );
    c.drawPath(crown, _line(const Color(0xff144ebb), 1.5));
    c.drawPath(
      Path()
        ..moveTo(-36, -4)
        ..quadraticBezierTo(-36, -23, -8, -34),
      _line(const Color(0x88e8fcff), 2.4),
    );
    c.drawPath(
      Path()
        ..moveTo(-5, -36)
        ..quadraticBezierTo(23, -32, 25, -1),
      _line(const Color(0x74113b9a), 1.8),
    );
    c.drawOval(
      const Rect.fromLTWH(-11, -39, 13, 6),
      Paint()..color = const Color(0xff103eae),
    );
    c.drawOval(
      const Rect.fromLTWH(-9, -39, 10, 3.2),
      Paint()..color = const Color(0xff54cfff),
    );
    final peak =
        Path()
          ..moveTo(-40, -5)
          ..quadraticBezierTo(-64, 0, -60, 8)
          ..cubicTo(-57, 16, -21, 1, 30, 4)
          ..quadraticBezierTo(8, -10, -40, -5)
          ..close();
    c.drawShadow(peak, const Color(0xff183783), 3, false);
    c.drawPath(
      peak,
      _gradient(peak.getBounds(), const [
        Color(0xff4bbfff),
        Color(0xff2461ef),
        Color(0xff123798),
      ]),
    );
    c.drawPath(peak, _line(const Color(0xff1243a8), 1.5));
    c.drawPath(
      Path()
        ..moveTo(-57, 6)
        ..quadraticBezierTo(-43, -4, -13, -3),
      _line(const Color(0xffa1eeff), 1.8),
    );
    final bolt =
        Path()
          ..moveTo(-7, -30)
          ..lineTo(-20, -18)
          ..lineTo(-13, -18)
          ..lineTo(-18, -8)
          ..lineTo(-2, -22)
          ..lineTo(-9, -22)
          ..lineTo(-3, -30)
          ..close();
    c.drawPath(bolt, Paint()..color = const Color(0xffffed84));
  }

  void _bow(Canvas c) {
    for (final side in [-1.0, 1.0]) {
      c.save();
      c.scale(side, 1);
      final wing =
          Path()
            ..moveTo(1, 0)
            ..cubicTo(10, -14, 23, -19, 26, -11)
            ..cubicTo(29, -3, 29, 13, 22, 14)
            ..quadraticBezierTo(13, 16, 1, 3)
            ..close();
      c.drawShadow(wing, const Color(0xff822556), 2.5, false);
      c.drawPath(
        wing,
        _gradient(wing.getBounds(), const [
          Color(0xffffbfdf),
          Color(0xffff548d),
          Color(0xffdc195f),
        ]),
      );
      c.drawPath(wing, _line(const Color(0xffc82767), 1.25));
      c.drawPath(
        Path()
          ..moveTo(5, 0)
          ..quadraticBezierTo(26, -7, 20, 1)
          ..quadraticBezierTo(17, 6, 5, 2),
        Paint()..color = const Color(0x99b40b50),
      );
      c.drawPath(
        Path()
          ..moveTo(12, -7)
          ..quadraticBezierTo(23, -15, 23, -8),
        _line(const Color(0xccfff4fb), 2.7),
      );
      c.restore();
    }
    final knot =
        Path()
          ..moveTo(0, 10)
          ..cubicTo(-19, -2, -7, -14, 0, -6)
          ..cubicTo(7, -14, 19, -2, 0, 10)
          ..close();
    c.drawPath(
      knot,
      _gradient(knot.getBounds(), const [Color(0xfffff3b7), Color(0xffffbd53)]),
    );
    c.drawPath(knot, _line(const Color(0xffe47836), 1.25));
    c.drawCircle(const Offset(-4, -4), 2, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_Accessory old) =>
      hat != old.hat ||
      compact != old.compact ||
      leftBow != old.leftBow ||
      x != old.x ||
      y != old.y ||
      width != old.width;
}
