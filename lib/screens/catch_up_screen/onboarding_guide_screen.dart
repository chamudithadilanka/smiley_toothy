import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../custom_widgets/language_menu.dart';
import '../../custom_widgets/tooth_outfit.dart';
import '../../l10n/localization_service.dart';
import '../../service/hive_service.dart';
import '../../service/tooth_rewards.dart';
import '../home_screen/widgets/animated_tooth.dart';
import '../register_screen/register_screen.dart';
import '../tooth_care/enamel.dart';

enum _Lesson {
  hello('guide_hi', 'guide_welcome', Color(0xff17a8f8)),
  times('guide_times', 'guide_calendar', Color(0xff8176fa)),
  timer('guide_timer', 'guide_start', Color(0xff168fff)),
  wash('guide_wash', 'guide_clean', Color(0xff08c1cb)),
  rewards('guide_rewards', 'guide_shop', Color(0xff9263ef));

  const _Lesson(this.title, this.body, this.sky);
  final String title, body;
  final Color sky;
}

class OnboardingGuideScreen extends StatefulWidget {
  const OnboardingGuideScreen({super.key, this.firstLaunch = false});
  final bool firstLaunch;

  @override
  State<OnboardingGuideScreen> createState() => _OnboardingGuideScreenState();
}

class _OnboardingGuideScreenState extends State<OnboardingGuideScreen> {
  final _pages = PageController();
  int _index = 0;
  bool _leaving = false;
  bool _greeted = false;
  bool get _last => _index == _Lesson.values.length - 1;
  bool get _reduced => MediaQuery.disableAnimationsOf(context);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int page) {
    if (_leaving || !_pages.hasClients) return;
    if (_reduced) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(
        page,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  Future<void> _finish() async {
    if (_leaving) return;
    if (!widget.firstLaunch) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _leaving = true);
    try {
      await HivService.markGuideSeen();
    } catch (error) {
      // Registration can still proceed if the optional tour flag fails.
      debugPrint('Could not save guide completion: $error');
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration:
            _reduced ? Duration.zero : const Duration(milliseconds: 300),
        pageBuilder: (_, _, _) => const RegisterScreen(),
        transitionsBuilder:
            (_, animation, _, child) =>
                FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lesson = _Lesson.values[_index];
    final endLabel = widget.firstLaunch ? 'create_account' : 'done';
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _index > 0) _go(_index - 1);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          body: AnimatedContainer(
            duration:
                _reduced ? Duration.zero : const Duration(milliseconds: 360),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xff1055d7),
                  lesson.sky,
                  const Color(0xff153ecc),
                ],
                stops: const [0, .39, 1],
              ),
            ),
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 530),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            const Expanded(
                              child: LanguageMenu(
                                alignment: Alignment.centerLeft,
                              ),
                            ),
                            const SizedBox(width: 12),
                            if (!_last)
                              TextButton(
                                key: const ValueKey('guide-skip'),
                                onPressed: _leaving ? null : _finish,
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                ),
                                child: Text(
                                  context.tr(
                                    widget.firstLaunch ? 'skip' : 'done',
                                  ),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: PageView.builder(
                          controller: _pages,
                          itemCount: _Lesson.values.length,
                          onPageChanged: (i) => setState(() => _index = i),
                          itemBuilder:
                              (_, i) => _LessonPage(
                                lesson: _Lesson.values[i],
                                firstLaunch: widget.firstLaunch,
                                greeted: _greeted,
                                onHello: () => setState(() => _greeted = true),
                              ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                        child: Row(
                          children: [
                            if (_index > 0) ...[
                              IconButton.filledTonal(
                                key: const ValueKey('guide-back'),
                                tooltip: context.tr('back'),
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.white.withValues(
                                    alpha: .18,
                                  ),
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size.square(54),
                                ),
                                onPressed: () => _go(_index - 1),
                                icon: const Icon(Icons.arrow_back_rounded),
                              ),
                              const SizedBox(width: 12),
                            ],
                            Expanded(
                              child: FilledButton(
                                key: const ValueKey('guide-next'),
                                onPressed:
                                    _leaving
                                        ? null
                                        : _last
                                        ? _finish
                                        : () => _go(_index + 1),
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xffffdc69),
                                  foregroundColor: const Color(0xff152c69),
                                  minimumSize: const Size(0, 56),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  elevation: 3,
                                  shadowColor: const Color(0x66002584),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        context.tr(_last ? endLabel : 'next'),
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Icon(
                                      _last
                                          ? Icons.check_circle_rounded
                                          : Icons.arrow_forward_rounded,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LessonPage extends StatelessWidget {
  const _LessonPage({
    required this.lesson,
    required this.firstLaunch,
    required this.greeted,
    required this.onHello,
  });
  final _Lesson lesson;
  final bool firstLaunch;
  final bool greeted;
  final VoidCallback onHello;

  @override
  Widget build(BuildContext context) {
    final title = context.tr(
      lesson == _Lesson.hello && greeted ? 'guide_hello' : lesson.title,
    );
    final bodyKey = switch (lesson) {
      _Lesson.hello when greeted => 'guide_try',
      _Lesson.hello when !firstLaunch => 'guide_return',
      _ => lesson.body,
    };
    final body = localization.format(
      bodyKey,
      {'start': context.tr('start_brushing'), 'coins': ToothRewards.washCoins},
    );
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxHeight < 520;
        final side = math.min(box.maxWidth * .94, 360.0);
        final message = Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 16 : 23,
            vertical: compact ? 16 : 24,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            color: Colors.white,
            boxShadow: const [
              BoxShadow(
                color: Color(0x28152796),
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      context.tr('intro'),
                      style: const TextStyle(
                        color: Color(0xff2255ce),
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${lesson.index + 1} / ${_Lesson.values.length}',
                    style: const TextStyle(
                      color: Color(0xff466392),
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final step in _Lesson.values)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: 26,
                      height: 5,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color:
                            step.index <= lesson.index
                                ? const Color(0xff2464ed)
                                : const Color(0xffdce8ff),
                      ),
                    ),
                ],
              ),
              SizedBox(height: compact ? 10 : 16),
              Semantics(
                liveRegion: true,
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xff132e67),
                    fontWeight: FontWeight.w800,
                    fontSize: compact ? 22 : 26,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                body,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xff435b82),
                  fontSize: compact ? 15 : 16,
                  height: 1.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
        final scene = _GuideScene(lesson: lesson, onHello: onHello);
        if (box.maxWidth > box.maxHeight && box.maxWidth >= 450) {
          return Row(
            children: [
              Expanded(flex: 2, child: scene),
              Expanded(
                flex: 3,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: message,
                ),
              ),
            ],
          );
        }
        // Allow long translations to borrow room from the illustration,
        // then scroll the page if even the small illustration won't fit.
        return CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 142,
                      child: Center(
                        child: SizedBox.square(dimension: side, child: scene),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.topCenter,
                      children: [
                        Positioned(
                          top: -8,
                          child: Transform.rotate(
                            angle: math.pi / 4,
                            child: const SizedBox.square(
                              dimension: 22,
                              child: ColoredBox(color: Colors.white),
                            ),
                          ),
                        ),
                        message,
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _GuideScene extends StatefulWidget {
  const _GuideScene({required this.lesson, required this.onHello});
  final _Lesson lesson;
  final VoidCallback onHello;

  @override
  State<_GuideScene> createState() => _GuideSceneState();
}

// These previews must never create a schedule, spend coins or mark a real wash.
class _GuideSceneState extends State<_GuideScene> {
  int _taps = 0;

  void _tryIt() {
    if (widget.lesson == _Lesson.hello) {
      widget.onHello();
    } else {
      setState(() => _taps++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    final changed = _taps.isOdd;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final washing = lesson == _Lesson.wash;
    final happy = lesson == _Lesson.hello || lesson == _Lesson.rewards;
    Widget hero([EnamelPainter? enamel]) => PetStyle(
      hat:
          lesson == _Lesson.rewards
              ? (changed ? Headwear.cap : Headwear.crown)
              : Headwear.original,
      stage: Growth.seed,
      child: AnimatedTooth(
        key: ValueKey('guide-tooth-${lesson.index}'),
        status: happy ? ToothStatus.happy : ToothStatus.normal,
        enamel: enamel,
        frame: ToothFrame.game,
        onTap: _tryIt,
      ),
    );
    return FittedBox(
      child: SizedBox.square(
        dimension: 320,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Container(
              width: 278,
              height: 278,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white54, width: 2),
                gradient: const RadialGradient(
                  colors: [Color(0xaaffffff), Color(0x20ffffff)],
                ),
              ),
            ),
            for (final (x, y, r) in const [
              (28.0, 180.0, 13.0),
              (52.0, 71.0, 8.0),
              (250.0, 237.0, 11.0),
              (279.0, 170.0, 6.0),
              (96.0, 20.0, 5.0),
            ])
              Positioned(
                left: x,
                top: y,
                child: Container(
                  width: r * 2,
                  height: r * 2,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white54),
                    gradient: const RadialGradient(
                      center: Alignment(-.45, -.5),
                      colors: [Colors.white70, Colors.white10],
                    ),
                  ),
                ),
              ),
            const Positioned(
              left: 32,
              top: 102,
              child: Icon(
                Icons.auto_awesome_rounded,
                color: Color(0xffffe282),
                size: 28,
              ),
            ),
            const Positioned(
              right: 29,
              top: 194,
              child: Icon(
                Icons.auto_awesome_rounded,
                color: Color(0xfffff8d5),
                size: 24,
              ),
            ),
            Positioned(
              bottom: 12,
              child: Container(
                width: 162,
                height: 16,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(50),
                  gradient: const RadialGradient(
                    radius: 5,
                    colors: [Color(0x45213a89), Color(0x00213a89)],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Semantics(
                button: true,
                label: context.tr(lesson.title),
                child:
                    lesson == _Lesson.rewards
                        ? Transform.scale(scale: .82, child: hero())
                        : washing
                        ? TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: changed ? 1 : 0),
                          duration:
                              reduced
                                  ? Duration.zero
                                  : const Duration(milliseconds: 1450),
                          builder:
                              (_, progress, _) => hero(
                                EnamelPainter(
                                  0,
                                  residue: List.filled(
                                    spots.length,
                                    (1 - progress * 2).clamp(0.0, 1.0),
                                  ),
                                  rinse: (progress * 2 - 1).clamp(0.0, 1.0),
                                ),
                              ),
                        )
                        : hero(),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: Stack(
                    children: [
                      if (lesson == _Lesson.times) ...[
                        Positioned(
                          left: 8,
                          top: 25,
                          child: Image.asset(
                            changed
                                ? 'assets/image/moon.png'
                                : 'assets/image/sun.png',
                            width: 80,
                          ),
                        ),
                        Positioned(
                          right: 7,
                          top: 38,
                          child: Image.asset(
                            changed
                                ? 'assets/image/sun.png'
                                : 'assets/image/moon.png',
                            width: 76,
                          ),
                        ),
                        const _Charm(
                          x: 124,
                          y: 238,
                          icon: Icons.calendar_month_rounded,
                          color: Color(0xff3463ea),
                        ),
                      ],
                      if (lesson == _Lesson.timer) ...[
                        const _Charm(
                          x: 18,
                          y: 205,
                          icon: Icons.timer_rounded,
                          color: Color(0xff00b583),
                        ),
                        Positioned(
                          right: 3,
                          top: 41,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Text(
                              '0${2 + _taps % 4}:00',
                              textScaler: TextScaler.noScaling,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 22,
                                color: Color(0xff1452c2),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 26,
                          right: 21,
                          child: Image.asset(
                            'assets/image/brush.png',
                            width: 96,
                            height: 96,
                          ),
                        ),
                      ],
                      if (washing) ...[
                        const _Charm(
                          x: 21,
                          y: 25,
                          icon: Icons.shower_rounded,
                          color: Color(0xff1299df),
                        ),
                        Positioned(
                          bottom: 31,
                          right: 22,
                          child: Image.asset(
                            'assets/image/brush.png',
                            width: 112,
                            height: 112,
                          ),
                        ),
                      ],
                      if (lesson == _Lesson.rewards) ...[
                        const _Charm(
                          x: 16,
                          y: 194,
                          icon: Icons.monetization_on_rounded,
                          color: Color(0xffffae00),
                        ),
                        const _Charm(
                          x: 232,
                          y: 219,
                          icon: Icons.shopping_bag_rounded,
                          color: Color(0xfff55389),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Charm extends StatelessWidget {
  const _Charm({
    required this.x,
    required this.y,
    required this.icon,
    required this.color,
  });
  final double x, y;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Positioned(
    left: x,
    top: y,
    child: Container(
      width: 66,
      height: 66,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x30123894),
            blurRadius: 14,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Icon(icon, size: 44, color: color),
    ),
  );
}
