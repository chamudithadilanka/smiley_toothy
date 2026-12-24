import 'dart:math';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'dart:async';
import 'animated_tooth.dart';
import 'package:flutter/material.dart';
import '../../tooth_care/care_builder.dart';
import '../../tooth_care/tooth_wash_screen.dart';
import '../../../service/tooth_care.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/core/constants/app_constants.dart';

class BreathingTooth extends StatefulWidget {
  const BreathingTooth({super.key});

  @override
  State<BreathingTooth> createState() => _BreathingToothState();
}

class _BreathingToothState extends State<BreathingTooth>
    with TickerProviderStateMixin {
  // ── Bubble entrance animation ──
  late final AnimationController _bubbleController;
  late final Animation<double> _bubbleScale;
  late final Animation<double> _bubbleOpacity;
  late final Animation<Offset> _bubbleSlide;

  // ── Shimmer animation ──
  late final AnimationController _shimmerController;
  late final Animation<double> _shimmer;

  Timer? _messageCycleTimer;
  Timer? _bubbleHideTimer;

  bool showBubble = true;
  int _messageIndex = 0;

  final Random random = Random();

  List<_EmojiParticle> particles = [];

  @override
  void initState() {
    super.initState();

    // ── Bubble animation ──
    _bubbleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _bubbleScale = CurvedAnimation(
      parent: _bubbleController,
      curve: Curves.elasticOut,
    );

    _bubbleOpacity = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(
      CurvedAnimation(
        parent: _bubbleController,
        curve: const Interval(0, 0.5, curve: Curves.easeIn),
      ),
    );

    _bubbleSlide = Tween<Offset>(
      begin: const Offset(0.3, -0.2),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _bubbleController,
        curve: Curves.easeOutBack,
      ),
    );

    // ── Shimmer ──
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );

    _shimmer = Tween<double>(
      begin: -1.5,
      end: 2.5,
    ).animate(
      CurvedAnimation(
        parent: _shimmerController,
        curve: Curves.easeInOut,
      ),
    );

  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    if (_messageCycleTimer == null) {
      _showBubbleWithMessage();
    } else if (reducedMotion) {
      _shimmerController.reset();
      particles = [];
    } else if (showBubble && !_shimmerController.isAnimating) {
      _shimmerController.repeat();
    }
  }

  void _showBubbleWithMessage() {
    if (!mounted) return;

    // Update message before showing
    setState(() {
      _messageIndex++;
      showBubble = true;
    });

    // Animate bubble in
    if (MediaQuery.disableAnimationsOf(context)) {
      _bubbleController.value = 1;
    } else {
      _shimmerController.repeat();
      _bubbleController.forward(from: 0);
    }

    // Hide bubble after 5 seconds
    _bubbleHideTimer?.cancel();
    _bubbleHideTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        // Animate bubble out
        _bubbleController.reverse().then((_) {
          if (mounted) {
            _shimmerController.reset();
            setState(() {
              showBubble = false;
            });
          }
        });
      }
    });

    // Schedule next appearance after 2 minutes
    _messageCycleTimer?.cancel();
    _messageCycleTimer = Timer(const Duration(minutes: 2), () {
      if (mounted) {
        _showBubbleWithMessage();
      }
    });
  }

  @override
  void dispose() {
    _bubbleController.dispose();
    _shimmerController.dispose();

    _messageCycleTimer?.cancel();
    _bubbleHideTimer?.cancel();

    super.dispose();
  }

  _MoodConfig _getMoodConfig(
      ToothStatus status,
      ) {
    switch (status) {
      case ToothStatus.happy:
        return _MoodConfig(
          messages: [
            localization.t('wash_clean'),
            localization.t('tooth_great'),
            localization.t('tooth_smile'),
            localization.t('tooth_star'),
          ],
          gradient: [
            const Color(0xFF43A047),
            const Color(0xFF66BB6A),
          ],
          glowColor: const Color(0xFF43A047),
          icon: '🏆',
        );

      case ToothStatus.crash:
        return _MoodConfig(
          messages: [
            localization.t('tooth_missed'),
            localization.t('tooth_plaque'),
            localization.t('tooth_now'),
          ],
          gradient: [
            const Color(0xFFE53935),
            const Color(0xFFEF5350),
          ],
          glowColor: const Color(0xFFE53935),
          icon: '🚨',
        );

      case ToothStatus.sad:
        return _MoodConfig(
          messages: [
            localization.t('tooth_plaque'),
            localization.t('tooth_ready'),
            localization.t('wash_mood'),
          ],
          gradient: [
            const Color(0xFF1E88E5),
            const Color(0xFF42A5F5),
          ],
          glowColor: const Color(0xFF1E88E5),
          icon: '💙',
        );

      case ToothStatus.normal:
        return _MoodConfig(
          messages: [
            localization.t('tooth_ready'),
            localization.t('tooth_keep'),
            localization.t('tooth_healthy'),
          ],
          gradient: [
            const Color(0xFF1565C0),
            const Color(0xFF1E88E5),
          ],
          glowColor: const Color(0xFF1565C0),
          icon: '💬',
        );
    }
  }

  void _onToothTap(ToothStatus status) {
    _playSoundForStatus(status);
    if (MediaQuery.disableAnimationsOf(context)) return;

    final emojis = switch (status) {
      ToothStatus.happy => const <String>[],
      ToothStatus.crash => ['😬', '💥', '⚡'],
      ToothStatus.sad => ['😢', '💧', '🥺'],
      ToothStatus.normal => ['😊', '✨', '🦷'],
    };
    // AnimatedTooth paints its own hearts for the happy face.
    if (emojis.isEmpty) return;

    setState(() {
      particles = List.generate(
        20,
        (_) => _EmojiParticle(
          emoji: emojis[random.nextInt(emojis.length)],
          endX: random.nextDouble() * 280 - 140,
          endY: random.nextDouble() * 280 - 140,
          size: random.nextDouble() * 16 + 18,
          rotation: random.nextDouble() * 2 - 1,
        ),
      );
    });
  }

  void _playSoundForStatus(ToothStatus status) {
    switch (status) {
      case ToothStatus.happy:
        AppUtils.playSound(AppConstants.soundStepDone);
        break;
      case ToothStatus.sad:
        AppUtils.playSound(AppConstants.soundSad);
        break;
      case ToothStatus.crash:
        AppUtils.playSound(AppConstants.soundCrash);
        break;
      case ToothStatus.normal:
        AppUtils.playSound(AppConstants.soundLovely);
        break;
    }
  }

  @override
  Widget build(BuildContext context) => CareBuilder(builder: _companion);

  Widget _companion(ToothCare care) {
    final status = care.mood;
    final pending = care.pending;
    final config = _getMoodConfig(status);
    final message = pending != null
        ? localization.t('wash_invite')
        : care.bothDone && status == ToothStatus.happy
            ? localization.t('tooth_both')
            : config.messages[_messageIndex % config.messages.length];

    return SizedBox(
      width: 260,
      height: 260,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: AnimatedTooth(
                status: status,
                plaque: care.plaque,
                onTap: () => pending != null
                    ? openToothWash(context, pending)
                    : _onToothTap(status),
              ),
            ),
          ),

          if (pending != null)
            Positioned(
              bottom: 0,
              left: 12,
              right: 12,
              child: Center(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xff1052d6),
                    foregroundColor: Colors.white,
                    elevation: 4,
                  ),
                  onPressed: () => openToothWash(context, pending),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: Text(localization.t('wash_title'), textAlign: TextAlign.center),
                ),
              ),
            ),
          if (showBubble)
            Positioned(
              top: -90,
              right: -70,
              child: SlideTransition(
                position: _bubbleSlide,
                child: FadeTransition(
                  opacity: _bubbleOpacity,
                  child: ScaleTransition(
                    scale: _bubbleScale,
                    child: _PremiumBubble(
                      message: message,
                      gradient: config.gradient,
                      glowColor: config.glowColor,
                      icon: config.icon,
                      shimmer: _shimmer,
                      shimmerCtrl: _shimmerController,
                    ),
                  ),
                ),
              ),
            ),
          if (particles.isNotEmpty)
            IgnorePointer(
              child: TweenAnimationBuilder<double>(
                key: ObjectKey(particles),
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 1400),
                onEnd: () => setState(() => particles = []),
                builder: (_, value, child) {
                  final distance = Curves.easeOutCubic.transform(value);
                  return Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      for (final p in particles)
                        Transform.translate(
                          offset: Offset(p.endX, p.endY) * distance,
                          child: Transform.rotate(
                            angle: p.rotation * distance,
                            child: Opacity(
                              opacity: 1 - value,
                              child: Text(
                                p.emoji,
                                style: TextStyle(fontSize: p.size),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _PremiumBubble extends StatelessWidget {
  final String message;
  final List<Color> gradient;
  final Color glowColor;
  final String icon;
  final Animation<double> shimmer;
  final AnimationController shimmerCtrl;

  const _PremiumBubble({
    required this.message,
    required this.gradient,
    required this.glowColor,
    required this.icon,
    required this.shimmer,
    required this.shimmerCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 185,
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          AnimatedBuilder(
            animation: shimmerCtrl,
            builder: (_, child) {
              return Container(
                decoration: BoxDecoration(
                  borderRadius:
                  BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color:
                      glowColor.withValues(alpha: 0.4),
                      blurRadius: 20,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius:
                  BorderRadius.circular(20),
                  child: Stack(
                    children: [
                      Container(
                        padding:
                        const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: gradient,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(icon),
                                const SizedBox(width: 5),
                                Text(
                                  localization.t('tooth_says'),
                                  style: TextStyle(
                                    color:
                                    Colors.white70,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              message,
                              style:
                              const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight:
                                FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // ── Fixed shimmer ──
                      Positioned.fill(
                        child: IgnorePointer(
                          child: Transform.translate(
                            offset: Offset(
                              shimmer.value * 220,
                              0,
                            ),
                            child: Container(
                              width: 60,
                              decoration:
                              BoxDecoration(
                                gradient:
                                LinearGradient(
                                  colors: [
                                    Colors.white
                                        .withValues(
                                        alpha: 0.0),
                                    Colors.white
                                        .withValues(
                                        alpha: 0.18),
                                    Colors.white
                                        .withValues(
                                        alpha: 0.0),
                                  ],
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
            },
          ),

          Padding(
            padding:
            const EdgeInsets.only(left: 18),
            child: CustomPaint(
              size: const Size(22, 12),
              painter:
              _TailPainter(gradient: gradient),
            ),
          ),
        ],
      ),
    );
  }
}

class _TailPainter extends CustomPainter {
  final List<Color> gradient;

  _TailPainter({
    required this.gradient,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = LinearGradient(
        colors: gradient,
      ).createShader(
        Rect.fromLTWH(
          0,
          0,
          size.width,
          size.height,
        ),
      );

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.5, size.height)
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(
      covariant CustomPainter oldDelegate,
      ) {
    return false;
  }
}

class _MoodConfig {
  final List<String> messages;
  final List<Color> gradient;
  final Color glowColor;
  final String icon;

  _MoodConfig({
    required this.messages,
    required this.gradient,
    required this.glowColor,
    required this.icon,
  });
}

class _EmojiParticle {
  final String emoji;
  final double endX;
  final double endY;
  final double size;
  final double rotation;

  _EmojiParticle({
    required this.emoji,
    required this.endX,
    required this.endY,
    required this.size,
    required this.rotation,
  });
}
