import 'package:flutter/material.dart';

/// Opt in to brighter enamel without tinting outfits or the surrounding UI.
class BrightEnamel extends InheritedWidget {
  const BrightEnamel({super.key, required super.child});

  @override
  bool updateShouldNotify(BrightEnamel oldWidget) => false;
}

/// A common enamel finish for the static sprites and the animated face.
/// Accessories, dirt and wash effects are painted outside this layer.
class PorcelainTooth extends StatelessWidget {
  const PorcelainTooth({super.key, required this.child});
  final Widget child;

  PorcelainTooth.asset(
    String asset, {
    super.key,
    double? width,
    double? height,
    ImageFrameBuilder? frameBuilder,
  }) : child = Image.asset(
         asset,
         fit: BoxFit.contain,
         width: width,
         height: height,
         excludeFromSemantics: true,
         frameBuilder: frameBuilder,
       );

  // The first pass stores the positive excess of red above an enamel
  // threshold in half range. The clamp between passes lets the second pass
  // lift pale cyan without recoloring the green brush or the red hearts.
  // dart format off
  static const _separate = ColorFilter.matrix(<double>[
    .5, -.54, -.46, 0, 127.5,
    0, 1, 0, 0, 0,
    0, .035, 1, 0, 0,
    0, 0, 0, 1, 0,
  ]);
  static const _enamel = ColorFilter.matrix(<double>[
    2, 1.10, .92, 0, -255,
    0, 1, 0, 0, 0,
    0, -.035, 1, 0, 0,
    0, 0, 0, 1, 0,
  ]);
  // Lift the enamel midtones while keeping black pupils and transparency.
  static const _brightEnamel = ColorFilter.matrix(<double>[
    2, 1.145, .92, 0, -255,
    0, 1.045, 0, 0, 0,
    0, -.012, 1, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  // dart format on

  // Keep the original rounded edge shadows. Light the upper left and
  // deepen the far side without drawing outside the sprite silhouette.
  static const _light = RadialGradient(
    center: Alignment(-.49, -.68),
    radius: .74,
    colors: [
      Color(0x70ffffff),
      Color(0x00ffffff),
      Color(0x00495388),
      Color(0x20495388),
    ],
    stops: [0, .11, .62, 1],
  );

  @override
  Widget build(BuildContext context) {
    final bright =
        context.dependOnInheritedWidgetOfExactType<BrightEnamel>() != null;
    return ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: _light.createShader,
      child: ColorFiltered(
        colorFilter: bright ? _brightEnamel : _enamel,
        child: ColorFiltered(colorFilter: _separate, child: child),
      ),
    );
  }
}
