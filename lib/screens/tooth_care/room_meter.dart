import 'package:flutter/material.dart';
import '../../l10n/localization_service.dart';

class RoomHealthMeter extends StatelessWidget {
  const RoomHealthMeter({super.key, required this.health});
  final int health;

  @override
  Widget build(BuildContext context) {
    final label = context.tr('food_health');
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        label: label,
        value: '$health%',
        excludeSemantics: true,
        child: _MeterShell(
          child: Row(
            children: [
              const _Heart(size: 26, filled: true),
              const SizedBox(width: 4),
              Expanded(
                child: DecoratedBox(
                  decoration: const ShapeDecoration(
                    shape: StadiumBorder(),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xffa2b1d3), Color(0xffe6efff)],
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: health / 100),
                      duration:
                          MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 850),
                      curve: const Interval(.32, 1, curve: Curves.easeOutCubic),
                      builder:
                          (_, fill, child) => FractionallySizedBox(
                            widthFactor: fill,
                            alignment: Alignment.centerLeft,
                            child: child,
                          ),
                      child: const DecoratedBox(
                        key: ValueKey('health-fill'),
                        decoration: ShapeDecoration(
                          shape: StadiumBorder(),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: [0, .28, .55, 1],
                            colors: [
                              Color(0xffacffdd),
                              Color(0xff48f5b4),
                              Color(0xff0ed69a),
                              Color(0xff039979),
                            ],
                          ),
                        ),
                        child: SizedBox(height: 11),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 5),
              SizedBox(
                width: 39,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$health%',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xff056b60),
                    ),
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

class BubbleMeter extends StatelessWidget {
  const BubbleMeter({
    super.key,
    required this.count,
    required this.total,
    required this.accent,
  });
  final int count, total;
  final Color accent;

  @override
  Widget build(BuildContext context) => _MeterShell(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < total; i++)
            TweenAnimationBuilder<double>(
              duration:
                  MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 320),
              curve: Curves.easeOutBack,
              tween: Tween(end: i < count ? 1.0 : .88),
              builder:
                  (_, scale, child) =>
                      Transform.scale(scale: scale, child: child),
              child: _Heart(size: 21, filled: i < count),
            ),
          const SizedBox(width: 6),
          Text(
            '$count/$total',
            style: TextStyle(
              color: accent,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
        ],
      ),
    ),
  );
}

class _MeterShell extends StatelessWidget {
  const _MeterShell({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    height: 38,
    padding: const EdgeInsets.symmetric(horizontal: 8),
    alignment: Alignment.center,
    decoration: const ShapeDecoration(
      shape: StadiumBorder(side: BorderSide(width: 1.5, color: Colors.white)),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white, Color(0xfff8faff), Color(0xffe0e9ff)],
      ),
      shadows: [
        BoxShadow(color: Color(0x4023418a), offset: Offset(0, 2)),
        BoxShadow(
          color: Color(0x2223418a),
          blurRadius: 7,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: child,
  );
}

class _Heart extends StatelessWidget {
  const _Heart({required this.size, required this.filled});
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Transform.translate(
        offset: const Offset(0, 1.3),
        child: Icon(
          Icons.favorite_rounded,
          size: size,
          color: filled ? const Color(0xffbe1a52) : Colors.white,
        ),
      ),
      ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback:
            (rect) => RadialGradient(
              center: const Alignment(-.4, -.52),
              radius: .93,
              colors:
                  filled
                      ? const [
                        Color(0xffffb3ca),
                        Color(0xffff457b),
                        Color(0xffdc1044),
                      ]
                      : const [
                        Color(0xff98a6d3),
                        Color(0xffbfcaeb),
                        Color(0xffdce3fb),
                      ],
            ).createShader(rect),
        child: Icon(Icons.favorite_rounded, size: size, color: Colors.white),
      ),
      if (filled)
        Positioned(
          left: size * .19,
          top: size * .235,
          child: Transform.rotate(
            angle: -.6,
            child: Container(
              width: size * .18,
              height: size * .1,
              decoration: const ShapeDecoration(
                color: Colors.white,
                shape: StadiumBorder(),
              ),
            ),
          ),
        ),
    ],
  );
}
