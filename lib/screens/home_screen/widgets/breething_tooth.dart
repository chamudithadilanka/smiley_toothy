import 'package:smiley_toothy/color_theme/profile_look.dart';
import 'dart:math';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'dart:async';
import 'animated_tooth.dart';
import 'package:flutter/material.dart';
import 'package:smiley_toothy/custom_widgets/tooth_outfit.dart';
import '../../tooth_care/care_builder.dart';
import '../../tooth_care/bedtime_scene.dart';
import '../../tooth_care/pet_room.dart';
import '../../tooth_care/tooth_wash_screen.dart';
import '../../../service/tooth_care.dart';
import '../../../service/tooth_rewards.dart';

class BreathingTooth extends StatefulWidget {
  final ProfileLook look;
  final double diameter;
  const BreathingTooth({
    super.key,
    this.diameter = 260,
    this.look = ProfileLook.classic,
    this.openCalendar,
  });
  final VoidCallback? openCalendar;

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

    _bubbleOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _bubbleController,
        curve: const Interval(0, 0.5, curve: Curves.easeIn),
      ),
    );

    _bubbleSlide = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _bubbleController, curve: Curves.easeOutBack),
    );

    // ── Shimmer ──
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );

    _shimmer = Tween<double>(begin: -1.5, end: 2.5).animate(
      CurvedAnimation(parent: _shimmerController, curve: Curves.easeInOut),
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

  _MoodConfig _getMoodConfig(ToothStatus status) {
    switch (status) {
      case ToothStatus.happy:
        return _MoodConfig(
          messages: [
            localization.t('wash_clean'),
            localization.t('tooth_great'),
            localization.t('tooth_smile'),
            localization.t('tooth_star'),
          ],
          icon: Icons.emoji_events_rounded,
        );

      case ToothStatus.crash:
        return _MoodConfig(
          messages: [
            localization.t('tooth_missed'),
            localization.t('tooth_plaque'),
            localization.t('tooth_now'),
          ],
          icon: Icons.notification_important_rounded,
        );

      case ToothStatus.sad:
        return _MoodConfig(
          messages: [
            localization.t('tooth_plaque'),
            localization.t('tooth_ready'),
            localization.t('wash_mood'),
          ],
          icon: Icons.favorite_rounded,
        );

      case ToothStatus.normal:
        return _MoodConfig(
          messages: [
            localization.t('tooth_ready'),
            localization.t('tooth_keep'),
            localization.t('tooth_healthy'),
          ],
          icon: Icons.auto_awesome_rounded,
        );
    }
  }

  void _onToothTap(ToothStatus status) {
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

  @override
  Widget build(BuildContext context) => CareBuilder(builder: _companion);

  void _visit(ToothCare care) {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    if (!care.asleep) _onToothTap(care.mood);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder:
            (_) =>
                PetRoom(look: widget.look, openCalendar: widget.openCalendar),
      ),
    );
  }

  Widget _companion(ToothCare care) {
    final status = care.mood;
    final pending = care.pending;
    if (care.asleep) {
      return SizedBox.square(
        dimension: widget.diameter,
        child: Transform.scale(
          scale: 1.12,
          child: ListenableBuilder(
            listenable: ToothRewards.changes,
            builder: (_, _) => BedtimeScene(
              asleep: true,
              sheet: ToothRewards.read().sheet,
              label: localization.t('care_dream'),
              onToggle: () => _visit(care),
            ),
          ),
        ),
      );
    }
    final config = _getMoodConfig(status);
    final bubbleHeight = (widget.diameter * .17).clamp(36.0, 46.0);
    final message =
        pending != null
            ? localization.t('wash_invite')
            : care.bothDone && status == ToothStatus.happy
            ? localization.t('tooth_both')
            : config.messages[_messageIndex % config.messages.length];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: widget.diameter,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: Semantics(
                    label: localization.t('care_play'),
                    button: true,
                    child: AnimatedTooth(
                      status: status,
                      frame: ToothFrame.dashboard,
                      plaque: care.plaque,
                      look: widget.look,
                      showEvolutionStars: false,
                      onTap: () => _visit(care),
                    ),
                  ),
                ),
              ),
              if (widget.look != ProfileLook.classic)
                Positioned.fill(
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          for (final (x, y, size) in const [
                            (1.1, -.89, 25.0),
                            (1.22, -.65, 11.0),
                            (-1.14, .8, 21.0),
                            (-1.25, .59, 10.0),
                          ])
                            Align(
                              alignment: Alignment(x, y),
                              child: Transform.rotate(
                                angle: x * .21,
                                child: Icon(
                                  widget.look.pink && size > 15
                                      ? Icons.favorite_rounded
                                      : Icons.auto_awesome_rounded,
                                  color:
                                      size > 15
                                          ? widget.look.nameColor
                                          : Colors.white,
                                  size: size,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),

              if (showBubble)
                Positioned(
                  top: widget.diameter * .95,
                  left: -16,
                  right: -16,
                  height: bubbleHeight,
                  child: SlideTransition(
                    position: _bubbleSlide,
                    child: FadeTransition(
                      opacity: _bubbleOpacity,
                      child: ScaleTransition(
                        scale: _bubbleScale,
                        child: _PremiumBubble(
                          message: message,
                          color: widget.look.primary,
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
        ),
        if (pending != null) ...[
          SizedBox(height: bubbleHeight),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: widget.look.primary,
              foregroundColor: Colors.white,
              elevation: 4,
            ),
            onPressed: () => openToothWash(context, pending),
            icon: const Icon(Icons.auto_awesome_rounded, size: 18),
            label: Text(
              localization.t('wash_title'),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ],
    );
  }
}

class _PremiumBubble extends StatelessWidget {
  const _PremiumBubble({
    required this.message,
    required this.color,
    required this.icon,
    required this.shimmer,
    required this.shimmerCtrl,
  });
  final String message;
  final Color color;
  final IconData icon;
  final Animation<double> shimmer;
  final AnimationController shimmerCtrl;

  @override
  Widget build(BuildContext context) => Center(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Semantics(
        label: localization.t('tooth_says'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Transform.translate(
              offset: const Offset(0, 1),
              child: CustomPaint(
                size: const Size(16, 8),
                painter: const _TailPainter(),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: .25),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, color: color, size: 17),
                          const SizedBox(width: 7),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 250),
                            child: Text(
                              message,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: color,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: AnimatedBuilder(
                          animation: shimmerCtrl,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  color.withValues(alpha: .1),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                          builder:
                              (_, child) => FractionalTranslation(
                                translation: Offset(shimmer.value, 0),
                                child: child,
                              ),
                        ),
                      ),
                    ),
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

class _TailPainter extends CustomPainter {
  const _TailPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final path =
        Path()
          ..moveTo(0, size.height)
          ..lineTo(size.width / 2, 0)
          ..lineTo(size.width, size.height)
          ..close();
    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_TailPainter oldDelegate) => false;
}

class _MoodConfig {
  const _MoodConfig({required this.messages, required this.icon});
  final List<String> messages;
  final IconData icon;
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
