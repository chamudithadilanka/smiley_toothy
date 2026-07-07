import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/core/constants/app_constants.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';

import '../../../models/schedule_model.dart';

class BreathingTooth extends StatefulWidget {
  const BreathingTooth({super.key});

  @override
  State<BreathingTooth> createState() => _BreathingToothState();
}

class _BreathingToothState extends State<BreathingTooth>
    with TickerProviderStateMixin {
  // ── Breathing animation ──
  late final AnimationController _breathController;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;

  // ── Bubble entrance animation ──
  late final AnimationController _bubbleController;
  late final Animation<double> _bubbleScale;
  late final Animation<double> _bubbleOpacity;
  late final Animation<Offset> _bubbleSlide;

  // ── Shimmer animation ──
  late final AnimationController _shimmerController;
  late final Animation<double> _shimmer;

  Timer? _refreshTimer;
  Timer? _messageCycleTimer;
  Timer? _bubbleHideTimer;  // New timer to hide bubble

  bool showEmojis = false;
  bool showBubble = true;  // Track bubble visibility
  int _messageIndex = 0;

  final Random random = Random();

  List<_EmojiParticle> particles = [];

  @override
  void initState() {
    super.initState();

    // ── Breath ──
    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _scale = Tween<double>(
      begin: 0.88,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _breathController,
        curve: Curves.easeInOut,
      ),
    );

    _opacity = Tween<double>(
      begin: 0.65,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _breathController,
        curve: Curves.easeInOut,
      ),
    );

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
    )..repeat();

    _shimmer = Tween<double>(
      begin: -1.5,
      end: 2.5,
    ).animate(
      CurvedAnimation(
        parent: _shimmerController,
        curve: Curves.easeInOut,
      ),
    );

    // Start the bubble show/hide cycle
    _showBubbleWithMessage();

    _refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
          (_) {
        if (mounted) setState(() {});
      },
    );
  }

  // New method to handle bubble showing and hiding
  void _showBubbleWithMessage() {
    if (!mounted) return;

    // Update message before showing
    setState(() {
      final messages = _getMoodConfig(
        _getStatus(_getTodaySchedules()),
      ).messages;
      _messageIndex = (_messageIndex + 1) % messages.length;
      showBubble = true;
    });

    // Animate bubble in
    _bubbleController.reset();
    _bubbleController.forward();

    // Hide bubble after 5 seconds
    _bubbleHideTimer?.cancel();
    _bubbleHideTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        // Animate bubble out
        _bubbleController.reverse().then((_) {
          if (mounted) {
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
    _breathController.dispose();
    _bubbleController.dispose();
    _shimmerController.dispose();

    _refreshTimer?.cancel();
    _messageCycleTimer?.cancel();
    _bubbleHideTimer?.cancel();

    super.dispose();
  }

  List<ScheduleModel> _getTodaySchedules() {
    final dateKey =
    DateFormat('yyyy-MM-dd').format(DateTime.now());

    return HivService.getSchedulesForDate(dateKey);
  }

  bool _isTimePassed(ScheduleModel schedule) {
    try {
      final raw = schedule.time.trim();

      final spIdx = raw.lastIndexOf(' ');

      final timePart =
      spIdx != -1
          ? raw.substring(0, spIdx).trim()
          : raw;

      final period =
      spIdx != -1
          ? raw
          .substring(spIdx + 1)
          .trim()
          .toUpperCase()
          : '';

      final colIdx = timePart.indexOf(':');

      int h = int.parse(
        colIdx != -1
            ? timePart.substring(0, colIdx)
            : timePart,
      );

      int m = int.parse(
        colIdx != -1
            ? timePart.substring(colIdx + 1)
            : '0',
      );

      if (period == 'PM' && h != 12) h += 12;

      if (period == 'AM' && h == 12) h = 0;

      final now = DateTime.now();

      return now.isAfter(
        DateTime(
          now.year,
          now.month,
          now.day,
          h,
          m,
        ),
      );
    } catch (_) {
      return false;
    }
  }

  _ToothStatus _getStatus(
      List<ScheduleModel> schedules,
      ) {
    if (schedules.isEmpty) {
      return _ToothStatus.normal;
    }

    final morning = schedules.firstWhere(
          (s) => s.title == 'Morning',
      orElse: () => schedules.first,
    );

    final night = schedules.firstWhere(
          (s) => s.title == 'Night',
      orElse: () => schedules.first,
    );

    final mDone = morning.isCompleted;
    final nDone = night.isCompleted;

    final mMissed =
        !mDone && _isTimePassed(morning);

    final nMissed =
        !nDone && _isTimePassed(night);

    if (mDone && nDone) {
      return _ToothStatus.happy;
    }

    if (mMissed && nMissed) {
      return _ToothStatus.crash;
    }

    if (mMissed || nMissed) {
      return _ToothStatus.sad;
    }

    return _ToothStatus.normal;
  }

  _MoodConfig _getMoodConfig(
      _ToothStatus status,
      ) {
    switch (status) {
      case _ToothStatus.happy:
        return _MoodConfig(
          messages: [
            "🎉 Both sessions done!",
            "✨ Amazing brushing today!",
            "💖 Sparkling smile!",
            "🌟 Superstar!",
          ],
          gradient: [
            const Color(0xFF43A047),
            const Color(0xFF66BB6A),
          ],
          glowColor: const Color(0xFF43A047),
          icon: '🏆',
        );

      case _ToothStatus.crash:
        return _MoodConfig(
          messages: [
            "😤 You missed all brushing!",
            "💢 Plaque attack!",
            "⚡ Emergency brush time!",
          ],
          gradient: [
            const Color(0xFFE53935),
            const Color(0xFFEF5350),
          ],
          glowColor: const Color(0xFFE53935),
          icon: '🚨',
        );

      case _ToothStatus.sad:
        return _MoodConfig(
          messages: [
            "😢 One session missed",
            "🥺 Don't forget next time",
            "💙 You can still recover!",
          ],
          gradient: [
            const Color(0xFF1E88E5),
            const Color(0xFF42A5F5),
          ],
          glowColor: const Color(0xFF1E88E5),
          icon: '💙',
        );

      case _ToothStatus.normal:
        return _MoodConfig(
          messages: [
            "😊 Ready to brush?",
            "🦷 Keep smiling!",
            "✨ Healthy teeth matter!",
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

  String _imageFromStatus(
      _ToothStatus status,
      ) {
    switch (status) {
      case _ToothStatus.happy:
        return 'assets/image/happy.png';

      case _ToothStatus.crash:
        return 'assets/image/crash.png';

      case _ToothStatus.sad:
        return 'assets/image/sad.png';

      case _ToothStatus.normal:
        return 'assets/image/normal.png';
    }
  }

  List<String> _emojisFromStatus(
      _ToothStatus status,
      ) {
    switch (status) {
      case _ToothStatus.happy:
        return ['❤️', '✨', '🎉'];

      case _ToothStatus.crash:
        return ['😬', '💥', '⚡'];

      case _ToothStatus.sad:
        return ['😢', '💧', '🥺'];

      case _ToothStatus.normal:
        return ['😊', '✨', '🦷'];
    }
  }

  void _playEmojiSpray(
      _ToothStatus status,
      ) {
    _playSoundForStatus(status);
    
    final emojis = _emojisFromStatus(status);

    particles = List.generate(
      20,
          (_) => _EmojiParticle(
        emoji:
        emojis[random.nextInt(emojis.length)],
        endX: random.nextDouble() * 280 - 140,
        endY: random.nextDouble() * 280 - 140,
        size: random.nextDouble() * 16 + 18,
        rotation: random.nextDouble() * 2 - 1,
      ),
    );

    setState(() => showEmojis = true);

    Future.delayed(
      const Duration(milliseconds: 2500),
          () {
        if (mounted) {
          setState(() => showEmojis = false);
        }
      },
    );
  }

  void _playSoundForStatus(_ToothStatus status) {
    switch (status) {
      case _ToothStatus.happy:
        AppUtils.playSound(AppConstants.soundHappy);
        break;
      case _ToothStatus.sad:
        AppUtils.playSound(AppConstants.soundSad);
        break;
      case _ToothStatus.crash:
        AppUtils.playSound(AppConstants.soundCrash);
        break;
      case _ToothStatus.normal:
        AppUtils.playSound(AppConstants.soundLovely);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final schedules = _getTodaySchedules();

    final status = _getStatus(schedules);

    final config = _getMoodConfig(status);

    final imagePath = _imageFromStatus(status);

    final message =
    config.messages[
    _messageIndex % config.messages.length];

    return GestureDetector(
      onTap: () => _playEmojiSpray(status),
      child: SizedBox(
        width: 260,
        height: 260,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            AnimatedBuilder(
              animation: _breathController,
              builder: (_, child) {
                return Opacity(
                  opacity: _opacity.value,
                  child: Transform.scale(
                    scale: _scale.value,
                    child: child,
                  ),
                );
              },
              child: AnimatedSwitcher(
                duration:
                const Duration(milliseconds: 600),
                child: Image.asset(
                  imagePath,
                  key: ValueKey(imagePath),
                  fit: BoxFit.contain,
                ),
              ),
            ),

            // Only show bubble if showBubble is true
            if (showBubble)
              Positioned(
                top: -90,
                right: -70,
                child: AnimatedBuilder(
                  animation: _bubbleController,
                  builder: (_, child) {
                    return SlideTransition(
                      position: _bubbleSlide,
                      child: FadeTransition(
                        opacity: _bubbleOpacity,
                        child: ScaleTransition(
                          scale: _bubbleScale,
                          child: child,
                        ),
                      ),
                    );
                  },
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

            if (showEmojis)
              ...particles.map(
                    (p) => TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration:
                  const Duration(milliseconds: 2000),
                  builder: (_, value, __) {
                    return Positioned(
                      left: 115 + p.endX * value,
                      top: 115 + p.endY * value,
                      child: Opacity(
                        opacity: 1 - value,
                        child: Transform.rotate(
                          angle: p.rotation * value,
                          child: Text(
                            p.emoji,
                            style: TextStyle(
                              fontSize: p.size,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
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
                                  'Tooth Says',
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

enum _ToothStatus {
  normal,
  happy,
  sad,
  crash,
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