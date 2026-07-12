import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/service/dental_health_service.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/core/constants/app_constants.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';

class ScheduleDetailsScreen extends StatefulWidget {
  final ScheduleModel schedule;
  final VoidCallback? onChanged;

  const ScheduleDetailsScreen({
    super.key,
    required this.schedule,
    this.onChanged,
  });

  @override
  State<ScheduleDetailsScreen> createState() => _ScheduleDetailsScreenState();
}

class _ScheduleDetailsScreenState extends State<ScheduleDetailsScreen>
    with TickerProviderStateMixin {
  late AnimationController _imageController;
  late AnimationController _pulseController;
  late AnimationController _stepEntranceController;
  late List<AnimationController> _stepCompletionControllers;

  final ScrollController _scrollController = ScrollController();
  final List<GlobalKey> _stepKeys = [];

  Timer? _stepTimer;
  Timer? _totalTimer;

  static const int _totalDuration = 120;
  int _totalRemaining = 120;
  int _stepRemaining = 0;
  int _currentStep = 0;
  bool _isRunning = false;
  bool _isCompleted = false;

  bool get _isMorning => widget.schedule.title == 'Morning';
  bool get _isNight => widget.schedule.title == 'Night';

  bool get _isMissed {
    if (widget.schedule.isCompleted) return false;
    try {
      final raw = widget.schedule.time.trim();
      final spaceIdx = raw.lastIndexOf(' ');
      final timePart = spaceIdx != -1 ? raw.substring(0, spaceIdx).trim() : raw;
      final period =
          spaceIdx != -1
              ? raw.substring(spaceIdx + 1).trim().toUpperCase()
              : '';
      final colonIdx = timePart.indexOf(':');
      int hour = int.parse(
        colonIdx != -1 ? timePart.substring(0, colonIdx) : timePart,
      );
      int minute = int.parse(
        colonIdx != -1 ? timePart.substring(colonIdx + 1) : '0',
      );
      if (period == 'PM' && hour != 12) hour += 12;
      if (period == 'AM' && hour == 12) hour = 0;
      final now = DateTime.now();
      final scheduled = DateTime(
        now.year,
        now.month,
        now.day,
        hour.clamp(0, 23),
        minute.clamp(0, 59),
      );
      final todayKey =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      if (widget.schedule.dateKey != todayKey) return true;
      return now.isAfter(scheduled);
    } catch (_) {
      return false;
    }
  }

  List<Map<String, dynamic>> get _steps =>
      _isMorning
          ? [
            {
              'emoji': '💧',
              'label': localization.t('step_rinse'),
              'detail':
                  'Swish a little water around your mouth to loosen food and plaque before you start brushing.',
              'voiceText':
                  'Start by rinsing your mouth with water to loosen food and plaque.',
              'seconds': 10,
            },
            {
              'emoji': '🪥',
              'label': localization.t('step_toothpaste'),
              'detail':
                  'Place a small pea-sized amount on the brush head. A little is enough for a full clean mouth.',
              'voiceText':
                  'Next, add a pea-sized amount of toothpaste to your brush.',
              'seconds': 10,
            },
            {
              'emoji': '↔️',
              'label': localization.t('step_outer_left'),
              'detail':
                  'Tilt the brush at a 45-degree angle and clean the outer left teeth with small circles.',
              'voiceText':
                  'Brush the outer left surfaces with gentle circles and light pressure.',
              'seconds': 20,
            },
            {
              'emoji': '↔️',
              'label': localization.t('step_outer_right'),
              'detail':
                  'Move to the outer right side and continue the same gentle sweeping motion.',
              'voiceText':
                  'Now brush the outer right surfaces using the same gentle circle motion.',
              'seconds': 20,
            },
            {
              'emoji': '🦷',
              'label': localization.t('step_inner'),
              'detail':
                  'Turn the brush toward the gumline and clean the inside of each tooth slowly and carefully.',
              'voiceText':
                  'Clean the inner surfaces by brushing at the gum line with slow, careful strokes.',
              'seconds': 20,
            },
            {
              'emoji': '⬆️',
              'label': localization.t('step_chewing'),
              'detail':
                  'Tap across the top chewing surfaces in short back-and-forth motions to lift trapped bits of food.',
              'voiceText':
                  'Brush the chewing surfaces with short back and forth strokes to remove food bits.',
              'seconds': 20,
            },
            {
              'emoji': '👅',
              'label': localization.t('step_tongue'),
              'detail':
                  'Gently brush your tongue from back to front to help freshen breath and reduce germs.',
              'voiceText':
                  'Finish by gently brushing your tongue from back to front.',
              'seconds': 10,
            },
            {
              'emoji': '💧',
              'label': localization.t('step_rinse_thoroughly'),
              'detail':
                  'Spit out the toothpaste foam and rinse your mouth well until it feels clean and fresh.',
              'voiceText': 'Rinse your mouth thoroughly and spit out the foam.',
              'seconds': 10,
            },
          ]
          : _isNight
          ? [
            {
              'emoji': '🍽️',
              'label': localization.t('step_finished_eating'),
              'detail':
                  'Take a moment, then begin your night routine and keep the brushing session calm and focused.',
              'voiceText':
                  'Finished eating for the day? Great, start your night brushing routine now.',
              'seconds': 5,
            },
            {
              'emoji': '🪥',
              'label': localization.t('step_toothpaste'),
              'detail':
                  'Put a thin layer of fluoride toothpaste on the brush head and get ready for a gentle clean.',
              'voiceText': 'Apply a thin layer of toothpaste to your brush.',
              'seconds': 10,
            },
            {
              'emoji': '↔️',
              'label': localization.t('step_outer_left'),
              'detail':
                  'Work slowly over the left outer teeth, using small circles and a soft grip.',
              'voiceText':
                  'Brush the outer left surfaces with small circles and light pressure.',
              'seconds': 20,
            },
            {
              'emoji': '↔️',
              'label': localization.t('step_outer_right'),
              'detail':
                  'Repeat the same motion on the right side so the whole mouth feels evenly clean.',
              'voiceText':
                  'Now clean the outer right surfaces with the same gentle motion.',
              'seconds': 20,
            },
            {
              'emoji': '🦷',
              'label': localization.t('step_inner'),
              'detail':
                  'Reach the inner teeth carefully and sweep the brush gently across them from back to front.',
              'voiceText':
                  'Brush the inner surfaces carefully from back to front.',
              'seconds': 20,
            },
            {
              'emoji': '⬆️',
              'label': localization.t('step_chewing'),
              'detail':
                  'Use short strokes on the top teeth to clear any sticky residue before you floss.',
              'voiceText':
                  'Brush the chewing surfaces with short strokes before flossing.',
              'seconds': 15,
            },
            {
              'emoji': '🧵',
              'label': localization.t('step_floss'),
              'detail':
                  'Slide floss gently between your teeth to clean the spaces your brush cannot reach.',
              'voiceText':
                  'Floss between each tooth gently to clean the tight spaces.',
              'seconds': 20,
            },
            {
              'emoji': '👅',
              'label': localization.t('step_tongue'),
              'detail':
                  'Brush the tongue gently for a fresher breath and a cleaner finish.',
              'voiceText': 'Brush your tongue gently to finish the routine.',
              'seconds': 5,
            },
            {
              'emoji': '💧',
              'label': localization.t('step_rinse_thoroughly'),
              'detail':
                  'Rinse well and do not eat anything right after brushing so the fluoride keeps working.',
              'voiceText':
                  'Rinse thoroughly and avoid eating right after brushing.',
              'seconds': 5,
            },
          ]
          : [
            {
              'emoji': '🪥',
              'label': 'Apply toothpaste to brush',
              'detail':
                  'Use a small amount of toothpaste so you can brush every surface without rushing.',
              'voiceText': 'Apply a small amount of toothpaste to your brush.',
              'seconds': 20,
            },
            {
              'emoji': '↔️',
              'label': 'Brush all surfaces gently',
              'detail':
                  'Keep the brush at a gentle angle and sweep across all teeth and gumlines smoothly.',
              'voiceText':
                  'Brush all surfaces gently with smooth, even strokes.',
              'seconds': 80,
            },
            {
              'emoji': '💧',
              'label': 'Rinse thoroughly',
              'detail':
                  'Spit out the foam and rinse well so your mouth feels clean and refreshed.',
              'voiceText': 'Rinse thoroughly and spit out the foam.',
              'seconds': 20,
            },
          ];

  late List<bool> _stepsCompleted;

  String get _imagePath =>
      _isMorning
          ? 'assets/image/sun.png'
          : _isNight
          ? 'assets/image/moon.png'
          : 'assets/image/sun.png';

  Color get _primaryColor =>
      _isCompleted
          ? Colors.green
          : _isMorning
          ? const Color(0xFF4DC8F5)
          : const Color(0xFF6C63FF);

  List<Color> get _bgColors =>
      _isMorning
          ? [kMainBackgroundBlueNormal, kMainBackgroundBlueDark]
          : [Colors.indigo.shade900, Colors.blue.shade900];

  Color get _textColor => Colors.white;

  Color get _subTextColor =>
      _isMorning ? Colors.blue.shade200 : Colors.blue.shade200;

  Color _totalCountdownColor() {
    if (_isCompleted) return Colors.green;
    if (_totalRemaining <= 20) return Colors.red;
    if (_totalRemaining <= 40) return Colors.orange;
    return _primaryColor;
  }

  String _fmt(int secs) {
    final m = secs ~/ 60;
    final s = secs % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _stepsCompleted = List.filled(_steps.length, false);
    _stepRemaining = _steps[0]['seconds'] as int;

    // If already completed from Hive, show green state immediately
    if (widget.schedule.isCompleted) {
      _isCompleted = true;
      _totalRemaining = 0;
      _stepRemaining = 0;
      for (int i = 0; i < _stepsCompleted.length; i++) {
        _stepsCompleted[i] = true;
      }
    }

    // Initialize GlobalKeys for each step
    for (int i = 0; i < _steps.length; i++) {
      _stepKeys.add(GlobalKey());
    }

    _imageController = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    )..forward();

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    )..repeat(reverse: true);

    // Staggered entrance animation for step cards
    _stepEntranceController = AnimationController(
      duration: Duration(milliseconds: 400 + _steps.length * 80),
      vsync: this,
    )..forward();

    // Per-step completion animation controllers
    _stepCompletionControllers = List.generate(
      _steps.length,
      (i) => AnimationController(
        duration: const Duration(milliseconds: 500),
        vsync: this,
      ),
    );

    // If already completed, set all completion animations to max
    if (_isCompleted) {
      for (final c in _stepCompletionControllers) {
        c.value = 1.0;
      }
    }
  }

  void _startSession() {
    if (_isRunning || _isCompleted || _isMissed) return;
    setState(() => _isRunning = true);

    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder:
            (_) => _BrushingGuideScreen(
              schedule: widget.schedule,
              steps: _steps,
              onComplete: _finishSession,
            ),
      ),
    );
  }

  void _scrollToStep(int stepIndex) {
    if (stepIndex < 0 || stepIndex >= _stepKeys.length) return;
    final key = _stepKeys[stepIndex];
    final context = key.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
        alignment: 0.3,
      );
    }
  }

  void _finishSession() {
    _stepTimer?.cancel();
    _totalTimer?.cancel();
    for (int i = 0; i < _stepsCompleted.length; i++) {
      _stepsCompleted[i] = true;
    }
    setState(() {
      _isRunning = false;
      _isCompleted = true;
      _totalRemaining = 0;
      _stepRemaining = 0;
    });
    widget.schedule.isCompleted = true;
    HivService.updateSchedule(widget.schedule);
    widget.onChanged?.call();
    AppUtils.playSound(AppConstants.soundCompletedSchedule);

    // Record brushing for dental health ML
    DentalHealthService.recordBrushing(
      isMorning: _isMorning,
      durationSeconds: _totalDuration,
    );

    _showCompletionDialog();
  }

  Future<void> _changeTime() async {
    // Morning: 5 AM–11 AM, Night: 6 PM–11 PM
    final initialHour = _isMorning ? 7 : 21;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initialHour, minute: 0),
      helpText: _isMorning ? 'Select Morning Time' : 'Select Night Time',
      builder:
          (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
            child: child!,
          ),
    );
    if (picked == null) return;

    // Enforce range
    final h = picked.hour;
    final inRange = _isMorning ? (h >= 5 && h <= 11) : (h >= 18 && h <= 23);
    if (!inRange) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isMorning
                ? 'Morning time must be between 5:00 AM – 11:00 AM'
                : 'Night time must be between 6:00 PM – 11:00 PM',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    if (!mounted) return;
    final formatted = picked.format(context);
    setState(() => widget.schedule.time = formatted);
    HivService.updateSchedule(widget.schedule);
    widget.onChanged?.call();
  }

  void _showCompletionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (_) => AlertDialog(
            backgroundColor: Colors.green.shade900,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              '🎉 ${localization.t('all_done')}',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            content: Text(
              '${widget.schedule.title} ${localization.t('brushing_completed')}\n${localization.t('great_job')} 🦷',
              style: const TextStyle(color: Colors.white70, fontSize: 15),
              textAlign: TextAlign.center,
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                child: Text(
                  localization.t('done_check'),
                  style: TextStyle(
                    color: Colors.greenAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
    );
  }

  @override
  void dispose() {
    _imageController.dispose();
    _pulseController.dispose();
    _stepEntranceController.dispose();
    for (final c in _stepCompletionControllers) {
      c.dispose();
    }
    _scrollController.dispose();
    _stepTimer?.cancel();
    _totalTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    final stepSecs = _steps[_currentStep]['seconds'] as int;
    final stepElapsed = stepSecs - _stepRemaining;
    final stepProgress =
        _isCompleted
            ? 1.0
            : stepSecs == 0
            ? 0.0
            : (stepElapsed / stepSecs).clamp(0.0, 1.0);
    final totalElapsed = _totalDuration - _totalRemaining;
    final totalProgress =
        _isCompleted ? 1.0 : (totalElapsed / _totalDuration).clamp(0.0, 1.0);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: _bgColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.only(bottom: sh * 0.04),
            child: Column(
              children: [
                // ── Header ──
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    sw * 0.04,
                    sh * 0.015,
                    sw * 0.04,
                    0,
                  ),
                  child: Row(
                    children: [
                      _buildIconButton(
                        icon: Icons.arrow_back_rounded,
                        onTap: () => Navigator.pop(context),
                        size: sw,
                      ),
                      SizedBox(width: sw * 0.03),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isMorning ? localization.t('morning_routine') : localization.t('night_routine'),
                              style: TextStyle(
                                fontSize: sw * 0.058,
                                fontWeight: FontWeight.bold,
                                color: _textColor,
                              ),
                            ),
                            SizedBox(height: sh * 0.003),
                            Text(
                              widget.schedule.time,
                              style: TextStyle(
                                fontSize: sw * 0.035,
                                color: _subTextColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Timer badge
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        padding: EdgeInsets.symmetric(
                          horizontal: sw * 0.035,
                          vertical: sh * 0.008,
                        ),
                        decoration: BoxDecoration(
                          color: _totalCountdownColor().withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _totalCountdownColor(),
                            width: 2,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _isCompleted
                                  ? Icons.check_circle_outline
                                  : Icons.timer_outlined,
                              color: _totalCountdownColor(),
                              size: sw * 0.042,
                            ),
                            SizedBox(width: sw * 0.015),
                            Text(
                              _isCompleted ? '02:00' : _fmt(_totalRemaining),
                              style: TextStyle(
                                color: _totalCountdownColor(),
                                fontWeight: FontWeight.bold,
                                fontSize: sw * 0.038,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: sh * 0.015),

                // ── Status card ──
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: sw * 0.04),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    width: double.infinity,
                    padding: EdgeInsets.all(sw * 0.04),
                    decoration: BoxDecoration(
                      color: _isCompleted
                          ? Colors.green.withValues(alpha: 0.2)
                          : _isMissed
                              ? Colors.red.withValues(alpha: 0.12)
                              : Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _isCompleted
                            ? Colors.greenAccent.withValues(alpha: 0.5)
                            : _isMissed
                                ? Colors.redAccent.withValues(alpha: 0.4)
                                : Colors.white.withValues(alpha: 0.15),
                        width: 1.5,
                      ),
                    ),
                    child: _isCompleted
                        ? _buildCompletedStatus(sw, sh)
                        : _isMissed
                            ? _buildMissedStatus(sw, sh)
                            : _buildActiveStatus(sw, sh, totalProgress),
                  ),
                ),

                SizedBox(height: sh * 0.02),

                // ── Animated Image + Countdown ──
                ScaleTransition(
                  scale: Tween<double>(begin: 0.6, end: 1.0).animate(
                    CurvedAnimation(
                      parent: _imageController,
                      curve: Curves.elasticOut,
                    ),
                  ),
                  child: FadeTransition(
                    opacity: _imageController,
                    child: Image.asset(
                      _imagePath,
                      width: sw * 0.58,
                      height: sw * 0.58,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),

                SizedBox(height: sh * 0.012),

                // ── Countdown circle ──
                // AnimatedBuilder(
                //   animation: _pulseController,
                //   builder: (_, __) {
                //     final isUrgent = _stepRemaining <= 5 && _isRunning;
                //     return Transform.scale(
                //       scale: isUrgent
                //           ? 1.0 + (_pulseController.value * 0.07)
                //           : 1.0,
                //       child: Container(
                //         width: sw * 0.28,
                //         height: sw * 0.28,
                //         decoration: BoxDecoration(
                //           shape: BoxShape.circle,
                //           gradient: RadialGradient(
                //             colors: [
                //               _stepCountdownColor(_stepRemaining)
                //                   .withValues(alpha: 0.3),
                //               _stepCountdownColor(_stepRemaining)
                //                   .withValues(alpha: 0.05),
                //             ],
                //           ),
                //           border: Border.all(
                //             color: _stepCountdownColor(_stepRemaining),
                //             width: isUrgent ? 3.0 : 2.0,
                //           ),
                //         ),
                //         child: _isCompleted
                //             ? Column(
                //                 mainAxisAlignment: MainAxisAlignment.center,
                //                 children: [
                //                   Icon(
                //                     Icons.check_circle,
                //                     color: Colors.greenAccent,
                //                     size: sw * 0.1,
                //                   ),
                //                   Text(
                //                     'Done!',
                //                     style: TextStyle(
                //                       fontSize: sw * 0.035,
                //                       fontWeight: FontWeight.bold,
                //                       color: Colors.greenAccent,
                //                     ),
                //                   ),
                //                 ],
                //               )
                //             : Column(
                //                 mainAxisAlignment: MainAxisAlignment.center,
                //                 children: [
                //                   Text(
                //                     '$_stepRemaining',
                //                     style: TextStyle(
                //                       fontSize: sw * 0.1,
                //                       fontWeight: FontWeight.bold,
                //                       color: _stepCountdownColor(
                //                         _stepRemaining,
                //                       ),
                //                     ),
                //                   ),
                //                   Text(
                //                     'sec',
                //                     style: TextStyle(
                //                       fontSize: sw * 0.026,
                //                       color: _stepCountdownColor(
                //                         _stepRemaining,
                //                       ),
                //                       fontWeight: FontWeight.w500,
                //                     ),
                //                   ),
                //                 ],
                //               ),
                //       ),
                //     );
                //   },
                // ),

                SizedBox(height: sh * 0.02),

                // ── Steps list ──
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: sw * 0.04),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Section header
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(sw * 0.015),
                            decoration: BoxDecoration(
                              color: _isCompleted
                                  ? Colors.greenAccent.withValues(alpha: 0.15)
                                  : _primaryColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              _isCompleted
                                  ? Icons.check_circle
                                  : Icons.list_alt_rounded,
                              color: _isCompleted
                                  ? Colors.greenAccent
                                  : _primaryColor,
                              size: sw * 0.05,
                            ),
                          ),
                          SizedBox(width: sw * 0.025),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  localization.t('brush_guide'),
                                  style: TextStyle(
                                    fontSize: sw * 0.045,
                                    fontWeight: FontWeight.bold,
                                    color: _isCompleted
                                        ? Colors.greenAccent
                                        : _textColor,
                                  ),
                                ),
                                Text(
                                  _isCompleted
                                      ? 'All ${_steps.length} steps completed'
                                      : '${_steps.length} steps total',
                                  style: TextStyle(
                                    fontSize: sw * 0.03,
                                    color: _subTextColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: sh * 0.015),

                      // Step cards with vertical progress line
                      ...List.generate(_steps.length, (i) {
                        final isActive = i == _currentStep && !_isCompleted;
                        final isDone = _stepsCompleted[i];
                        final secs = _steps[i]['seconds'] as int;
                        final isLast = i == _steps.length - 1;

                        return Row(
                          key: _stepKeys[i],
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Vertical progress line + circle
                            SizedBox(
                              width: sw * 0.09,
                              child: Column(
                                children: [
                                  // Step circle
                                  AnimatedScale(
                                    scale: isDone ? 1.1 : 1.0,
                                    duration: const Duration(milliseconds: 400),
                                    curve: Curves.elasticOut,
                                    child: Container(
                                          width: sw * 0.07,
                                          height: sw * 0.07,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: isDone
                                                ? Colors.green
                                                : isActive
                                                    ? _primaryColor
                                                    : Colors.white.withValues(alpha: 0.1),
                                            border: Border.all(
                                              color: isDone
                                                  ? Colors.greenAccent
                                                  : isActive
                                                      ? _primaryColor
                                                      : Colors.white.withValues(alpha: 0.2),
                                              width: isActive ? 2.5 : 1.5,
                                            ),
                                            boxShadow: isActive
                                                ? [
                                                    BoxShadow(
                                                      color: _primaryColor.withValues(alpha: 0.5),
                                                      blurRadius: 10,
                                                      spreadRadius: 2,
                                                    ),
                                                  ]
                                                : isDone
                                                    ? [
                                                        BoxShadow(
                                                          color: Colors.green.withValues(alpha: 0.4),
                                                          blurRadius: 8,
                                                        ),
                                                      ]
                                                    : null,
                                          ),
                                          child: Center(
                                            child: isDone
                                                ? Icon(
                                                    Icons.check,
                                                    color: Colors.white,
                                                    size: sw * 0.04,
                                                  )
                                                : Text(
                                                    '${i + 1}',
                                                    style: TextStyle(
                                                      color: Colors.white,
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: sw * 0.032,
                                                    ),
                                                  ),
                                          ),
                                        ),
                                      ),
                                  // Connecting line
                                  if (!isLast)
                                    Container(
                                      width: 2,
                                      height: sh * 0.06,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: isDone
                                              ? [Colors.greenAccent, Colors.greenAccent.withValues(alpha: 0.3)]
                                              : isActive
                                                  ? [_primaryColor, _primaryColor.withValues(alpha: 0.2)]
                                                  : [Colors.white.withValues(alpha: 0.2), Colors.white.withValues(alpha: 0.05)],
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            // Step content
                            Expanded(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                margin: EdgeInsets.only(bottom: sh * 0.015),
                                padding: EdgeInsets.all(sw * 0.035),
                                decoration: BoxDecoration(
                                  color: isDone
                                      ? Colors.green.withValues(alpha: 0.15)
                                      : isActive
                                          ? _primaryColor.withValues(alpha: 0.12)
                                          : Colors.white.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: isDone
                                        ? Colors.greenAccent.withValues(alpha: 0.4)
                                        : isActive
                                            ? _primaryColor.withValues(alpha: 0.5)
                                            : Colors.white.withValues(alpha: 0.1),
                                    width: isActive ? 1.5 : 1,
                                  ),
                                  boxShadow: isActive
                                      ? [
                                          BoxShadow(
                                            color: _primaryColor.withValues(alpha: 0.15),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Step label + emoji
                                    Row(
                                      children: [
                                        Text(
                                          _steps[i]['emoji'] as String,
                                          style: TextStyle(fontSize: sw * 0.05),
                                        ),
                                        SizedBox(width: sw * 0.02),
                                        Expanded(
                                          child: Text(
                                            _steps[i]['label'] as String,
                                            style: TextStyle(
                                              fontSize: sw * 0.035,
                                              color: isDone
                                                  ? Colors.greenAccent
                                                  : isActive
                                                      ? _textColor
                                                      : _subTextColor,
                                              fontWeight: isActive
                                                  ? FontWeight.w600
                                                  : FontWeight.w500,
                                              decoration: isDone
                                                  ? TextDecoration.lineThrough
                                                  : null,
                                              decorationColor: Colors.greenAccent,
                                            ),
                                          ),
                                        ),
                                        // Duration badge
                                        Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: sw * 0.022,
                                            vertical: sh * 0.004,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isDone
                                                ? Colors.green.withValues(alpha: 0.25)
                                                : isActive
                                                    ? _primaryColor.withValues(alpha: 0.3)
                                                    : Colors.white.withValues(alpha: 0.08),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            '${secs}s',
                                            style: TextStyle(
                                              color: isDone
                                                  ? Colors.greenAccent
                                                  : isActive
                                                      ? _primaryColor
                                                      : _subTextColor,
                                              fontSize: sw * 0.028,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    // Step detail (only for active)
                                    if (isActive) ...[
                                      SizedBox(height: sh * 0.01),
                                      Text(
                                        _steps[i]['detail'] as String,
                                        style: TextStyle(
                                          color: Colors.white.withValues(alpha: 0.7),
                                          fontSize: sw * 0.028,
                                          height: 1.4,
                                        ),
                                      ),
                                      SizedBox(height: sh * 0.01),
                                      // Progress bar
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: LinearProgressIndicator(
                                          value: stepProgress,
                                          minHeight: 6,
                                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                                          valueColor: AlwaysStoppedAnimation<Color>(
                                            _primaryColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),

      // ── Floating action button ──
      floatingActionButton: _isCompleted || _isMissed || _isRunning
          ? null
          : GestureDetector(
              onTap: _startSession,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: sw * 0.06,
                  vertical: sh * 0.018,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _primaryColor,
                      _primaryColor.withValues(alpha: 0.8),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: _primaryColor.withValues(alpha: 0.5),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: sw * 0.065,
                    ),
                    SizedBox(width: sw * 0.02),
                    Text(
                      localization.t('start_brushing'),
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: sw * 0.045,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required VoidCallback onTap,
    required double size,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(size * 0.02),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          icon,
          color: _textColor,
          size: size * 0.06,
        ),
      ),
    );
  }

  Widget _buildCompletedStatus(double sw, double sh) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(sw * 0.025),
          decoration: BoxDecoration(
            color: Colors.greenAccent.withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.check_circle,
            color: Colors.greenAccent,
            size: sw * 0.07,
          ),
        ),
        SizedBox(width: sw * 0.035),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                localization.t('brushing_completed'),
                style: TextStyle(
                  color: Colors.greenAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: sw * 0.045,
                ),
              ),
              SizedBox(height: sh * 0.003),
              Text(
                localization.t('great_job'),
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: sw * 0.03,
                ),
              ),
            ],
          ),
        ),
        Icon(
          Icons.emoji_events_rounded,
          color: Colors.greenAccent.withValues(alpha: 0.5),
          size: sw * 0.08,
        ),
      ],
    );
  }

  Widget _buildMissedStatus(double sw, double sh) {
    return Column(
      children: [
        Row(
          children: [
            Container(
              padding: EdgeInsets.all(sw * 0.025),
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.cancel_outlined,
                color: Colors.redAccent,
                size: sw * 0.07,
              ),
            ),
            SizedBox(width: sw * 0.035),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    localization.t('brushing_missed'),
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: sw * 0.045,
                    ),
                  ),
                  SizedBox(height: sh * 0.003),
                  Text(
                    'This session has passed its scheduled time',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: sw * 0.03,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: sh * 0.015),
        GestureDetector(
          onTap: _changeTime,
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: sh * 0.014),
            decoration: BoxDecoration(
              color: _primaryColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _primaryColor.withValues(alpha: 0.5),
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.access_time_rounded,
                  color: _primaryColor,
                  size: sw * 0.048,
                ),
                SizedBox(width: sw * 0.02),
                Text(
                  localization.t('reschedule'),
                  style: TextStyle(
                    color: _primaryColor,
                    fontWeight: FontWeight.bold,
                    fontSize: sw * 0.04,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveStatus(double sw, double sh, double totalProgress) {
    return Column(
      children: [
        Row(
          children: [
            Container(
              padding: EdgeInsets.all(sw * 0.025),
              decoration: BoxDecoration(
                color: _primaryColor.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.wb_sunny_rounded,
                color: _primaryColor,
                size: sw * 0.07,
              ),
            ),
            SizedBox(width: sw * 0.035),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ready to Start',
                    style: TextStyle(
                      color: _textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: sw * 0.045,
                    ),
                  ),
                  SizedBox(height: sh * 0.003),
                  Text(
                    '${_steps.length} steps  •  ${_fmt(_totalDuration)} total',
                    style: TextStyle(
                      color: _subTextColor,
                      fontSize: sw * 0.03,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: sh * 0.012),
        // Progress bar
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: totalProgress,
                  minHeight: sh * 0.012,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _totalCountdownColor(),
                  ),
                ),
              ),
            ),
            SizedBox(width: sw * 0.03),
            Text(
              '${(totalProgress * 100).toInt()}%',
              style: TextStyle(
                color: _subTextColor,
                fontWeight: FontWeight.bold,
                fontSize: sw * 0.032,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _BrushingGuideScreen extends StatefulWidget {
  final ScheduleModel schedule;
  final List<Map<String, dynamic>> steps;
  final VoidCallback onComplete;

  const _BrushingGuideScreen({
    required this.schedule,
    required this.steps,
    required this.onComplete,
  });

  @override
  State<_BrushingGuideScreen> createState() => _BrushingGuideScreenState();
}

class _BrushingGuideScreenState extends State<_BrushingGuideScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _imageController;
  late final AnimationController _pulseController;
  late final FlutterTts _flutterTts;

  Timer? _stepTimer;
  Timer? _totalTimer;

  int _currentStep = 0;
  int _stepRemaining = 0;
  int _totalRemaining = 0;
  bool _isCompleted = false;
  bool _isPaused = false;
  bool _autoPausedByLifecycle = false;

  bool get _isMorning => widget.schedule.title == 'Morning';

  Color get _primaryColor =>
      _isMorning ? const Color(0xFF4DC8F5) : const Color(0xFF6C63FF);

  List<Color> get _bgColors =>
      _isMorning
          ? [kMainBackgroundBlueNormal, kMainBackgroundBlueDark]
          : [Colors.indigo.shade900, Colors.blue.shade900];

  int get _totalDuration {
    return widget.steps.fold<int>(
      0,
      (sum, step) => sum + (step['seconds'] as int),
    );
  }

  Color _stepCountdownColor(int secs) {
    if (_isCompleted) return Colors.green;
    if (secs <= 5) return Colors.red;
    if (secs <= 10) return Colors.orange;
    return kMainLoadingIndicatorYellowdark;
  }

  String _fmt(int secs) {
    final m = secs ~/ 60;
    final s = secs % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _stepRemaining = widget.steps.first['seconds'] as int;
    _totalRemaining = _totalDuration;

    _imageController = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    )..forward();

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    )..repeat(reverse: true);

    _flutterTts = FlutterTts();
    _configureTts();
    _startProgress();
    _speakCurrentStep();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted || _isCompleted) return;

    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        if (!_isPaused && !_autoPausedByLifecycle) {
          setState(() => _autoPausedByLifecycle = true);
          setState(() => _isPaused = true);
          _pauseProgress();
        }
        break;
      case AppLifecycleState.resumed:
        if (_autoPausedByLifecycle) {
          setState(() {
            _autoPausedByLifecycle = false;
            _isPaused = false;
          });
          _startProgress();
          _speakCurrentStep();
        }
        break;
    }
  }

  Future<void> _configureTts() async {
    try {
      await _flutterTts.setLanguage('en-US');
      await _flutterTts.setSpeechRate(0.5);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);
    } catch (_) {
      // Ignore TTS initialization errors in test or unsupported environments.
    }
  }

  Future<void> _speakCurrentStep() async {
    final current = widget.steps[_currentStep];
    final text =
        '${current['voiceText'] ?? current['label']}. ${current['detail'] ?? ''}';
    try {
      await _flutterTts.stop();
      await _flutterTts.speak(text);
    } catch (_) {
      // Ignore speech errors when the device or test environment cannot speak.
    }
  }

  void _startProgress() {
    _stepTimer?.cancel();
    _stepTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _isPaused) return;
      AppUtils.playSound('assets/sounds/count_down_sec.mp3');
      setState(() {
        if (_stepRemaining > 0) {
          _stepRemaining--;
          return;
        }
        _advanceStep();
      });
    });

    _totalTimer?.cancel();
    _totalTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _isPaused) return;
      setState(() {
        if (_totalRemaining > 0) {
          _totalRemaining--;
        } else {
          _completeStepGuide();
        }
      });
    });
  }

  void _pauseProgress() {
    _stepTimer?.cancel();
    _totalTimer?.cancel();
    _flutterTts.stop();
    AppUtils.stopAllSounds();
  }

  void _togglePause() {
    if (_isCompleted) return;

    if (_isPaused) {
      _autoPausedByLifecycle = false;
      setState(() => _isPaused = false);
      _startProgress();
      _speakCurrentStep();
      return;
    }

    _autoPausedByLifecycle = false;
    setState(() => _isPaused = true);
    _pauseProgress();
  }

  void _jumpToStep(int index) {
    if (_isCompleted || index < 0 || index >= widget.steps.length) return;
    setState(() {
      _currentStep = index;
      _stepRemaining = widget.steps[index]['seconds'] as int;
    });
    _speakCurrentStep();
  }

  void _goToPreviousStep() {
    if (_isCompleted || _currentStep == 0) return;
    _jumpToStep(_currentStep - 1);
  }

  void _goToNextStep() {
    if (_isCompleted) return;
    if (_currentStep < widget.steps.length - 1) {
      _jumpToStep(_currentStep + 1);
    } else {
      _completeStepGuide();
    }
  }

  void _advanceStep() {
    if (_currentStep < widget.steps.length - 1) {
      _currentStep++;
      _stepRemaining = widget.steps[_currentStep]['seconds'] as int;
      AppUtils.playSound(AppConstants.soundStepDone);
      _speakCurrentStep();
    } else {
      _completeStepGuide();
    }
  }

  void _completeStepGuide() {
    _stepTimer?.cancel();
    _totalTimer?.cancel();
    _flutterTts.stop();
    setState(() {
      _isCompleted = true;
      _isPaused = false;
      _stepRemaining = 0;
      _totalRemaining = 0;
    });

    AppUtils.playSound(AppConstants.soundCompletedSchedule);
  }

  void _exitGuide() {
    if (!mounted) return;
    _pauseProgress();
    _flutterTts.stop();
    AppUtils.stopAllSounds();
    Navigator.of(context).pop();
    widget.onComplete();
  }

  void _exitEarly() {
    if (!mounted) return;
    _pauseProgress();
    _flutterTts.stop();
    AppUtils.stopAllSounds();
    Navigator.of(context).pop();
  }

  void _confirmExit() {
    if (_isCompleted) {
      _exitGuide();
      return;
    }
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.indigo.shade900,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          localization.t('exit_brushing'),
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        content: Text(
          localization.t('exit_brushing_desc'),
          style: TextStyle(color: Colors.white70, fontSize: 15),
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              localization.t('stay'),
              style: TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _exitEarly();
            },
            child: Text(
              localization.t('exit'),
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _flutterTts.stop();
    _imageController.dispose();
    _pulseController.dispose();
    _stepTimer?.cancel();
    _totalTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    final currentStep = widget.steps[_currentStep];
    final stepSeconds = currentStep['seconds'] as int;
    final stepProgress =
        _isCompleted
            ? 1.0
            : (stepSeconds == 0
                ? 0.0
                : ((_stepRemaining == stepSeconds
                        ? 0.0
                        : (stepSeconds - _stepRemaining) / stepSeconds))
                    .clamp(0.0, 1.0));
    final totalProgress =
        _isCompleted
            ? 1.0
            : (_totalDuration == 0
                ? 0.0
                : (1 - (_totalRemaining / _totalDuration)).clamp(0.0, 1.0));
    final stepEmoji = currentStep['emoji'] as String;
    final stepDetail = currentStep['detail'] as String;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _confirmExit();
        }
      },
      child: Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: _bgColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: sw * 0.05),
                    child: Column(
                      children: [
                        SizedBox(height: sh * 0.02),
                        
                        Row(
                          children: [
                            GestureDetector(
                              onTap: _confirmExit,
                              child: Icon(
                                Icons.close_rounded,
                                color: Colors.white,
                                size: sw * 0.075,
                              ),
                            ),
                            Expanded(
                              child: Center(
                                child: Text(
                                  localization.t('brush_guide'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: sw * 0.055,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: sw * 0.03,
                                vertical: sh * 0.006,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Text(
                                '${localization.t('step_of')} ${_currentStep + 1} ${localization.t('of')} ${widget.steps.length}',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: sw * 0.033,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: sh * 0.02),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: LinearProgressIndicator(
                            value: totalProgress,
                            minHeight: sh * 0.014,
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.18,
                            ),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              _primaryColor,
                            ),
                          ),
                        ),
                        SizedBox(height: sh * 0.02),
                        // ScaleTransition(
                        //   scale: Tween<double>(begin: 0.8, end: 1.0).animate(
                        //     CurvedAnimation(
                        //       parent: _imageController,
                        //       curve: Curves.elasticOut,
                        //     ),
                        //   ),
                        //   child: FadeTransition(
                        //     opacity: _imageController,
                        //     child: AnimatedSwitcher(
                        //       duration: const Duration(milliseconds: 300),
                        //       child: Container(
                        //         key: ValueKey(currentStep['label']),
                        //         width: sw * 0.28,
                        //         height: sw * 0.28,
                        //         alignment: Alignment.center,
                        //         decoration: BoxDecoration(
                        //           color: Colors.white.withValues(alpha: 0.16),
                        //           shape: BoxShape.circle,
                        //           border: Border.all(
                        //             color: Colors.white.withValues(alpha: 0.25),
                        //             width: 1.3,
                        //           ),
                        //         ),
                        //         child: Text(
                        //           stepEmoji,
                        //           style: TextStyle(fontSize: sw * 0.15),
                        //         ),
                        //       ),
                        //     ),
                        //   ),
                        // ),
                        // SizedBox(height: sh * 0.015),
                        // AnimatedBuilder(
                        //   animation: _pulseController,
                        //   builder: (_, __) {
                        //     final isUrgent =
                        //         _stepRemaining <= 5 && !_isCompleted;
                        //     return Transform.scale(
                        //       scale:
                        //           isUrgent
                        //               ? 1.0 + (_pulseController.value * 0.05)
                        //               : 1.0,
                        //       child: AnimatedContainer(
                        //         duration: const Duration(milliseconds: 350),
                        //         width: sw * 0.34,
                        //         height: sw * 0.34,
                        //         decoration: BoxDecoration(
                        //           shape: BoxShape.circle,
                        //           gradient: RadialGradient(
                        //             colors: [
                        //               _stepCountdownColor(
                        //                 _stepRemaining,
                        //               ).withValues(alpha: 0.35),
                        //               _stepCountdownColor(
                        //                 _stepRemaining,
                        //               ).withValues(alpha: 0.06),
                        //             ],
                        //           ),
                        //           border: Border.all(
                        //             color: _stepCountdownColor(_stepRemaining),
                        //             width: isUrgent ? 3.0 : 2.0,
                        //           ),
                        //         ),
                        //         child: Column(
                        //           mainAxisAlignment: MainAxisAlignment.center,
                        //           children: [
                                    
                        //             Text(
                        //               _isCompleted ? 'Done' : '$_stepRemaining',
                        //               style: TextStyle(
                        //                 fontSize: sw * 0.11,
                        //                 fontWeight: FontWeight.bold,
                        //                 color: _stepCountdownColor(
                        //                   _stepRemaining,
                        //                 ),
                        //               ),
                        //             ),
                        //             Text(
                        //               _isCompleted ? 'All set!' : 'seconds',
                        //               style: TextStyle(
                        //                 color: _stepCountdownColor(
                        //                   _stepRemaining,
                        //                 ),
                        //                 fontSize: sw * 0.03,
                        //                 fontWeight: FontWeight.w600,
                        //               ),
                        //             ),
                        //           ],
                        //         ),
                        //       ),
                        //     );
                        //   },
                        // ),
                        SizedBox(height: sh * 0.02),
                          // ── Active Step Detail Card ──
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 400),
                          transitionBuilder: (child, animation) {
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, 0.05),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              ),
                            );
                          },
                          child: Container(
                            key: ValueKey(_isCompleted ? 'done' : _currentStep),
                            width: double.infinity,
                            padding: EdgeInsets.all(sw * 0.05),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: _isCompleted
                                    ? [
                                        Colors.green.withValues(alpha: 0.25),
                                        Colors.green.withValues(alpha: 0.1),
                                      ]
                                    : [
                                        Colors.white.withValues(alpha: 0.15),
                                        Colors.white.withValues(alpha: 0.08),
                                      ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _isCompleted
                                    ? Colors.greenAccent.withValues(alpha: 0.4)
                                    : Colors.white.withValues(alpha: 0.2),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: (_isCompleted ? Colors.green : _primaryColor)
                                      .withValues(alpha: 0.15),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: _isCompleted
                                ? _buildCompletedCard(sw, sh)
                                : _buildActiveStepCard(sw, sh, currentStep, stepDetail, stepProgress),
                          ),
                        ),

                        SizedBox(height: sh * 0.025),

                        // ── Action Buttons ──
                        if (_isCompleted)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 400),
                            width: double.infinity,
                            child: GestureDetector(
                              onTap: _exitGuide,
                              child: Container(
                                padding: EdgeInsets.symmetric(vertical: sh * 0.02),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.green,
                                      Colors.green.withValues(alpha: 0.8),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(18),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.green.withValues(alpha: 0.4),
                                      blurRadius: 16,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.check_circle_rounded,
                                      color: Colors.white,
                                      size: sw * 0.06,
                                    ),
                                    SizedBox(width: sw * 0.025),
                                    Text(
                                      'Complete & ${localization.t('back_to_routine')}',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: sw * 0.042,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        else
                          Row(
                            children: [
                              // Listen again button
                              Expanded(
                                flex: 2,
                                child: GestureDetector(
                                  onTap: _speakCurrentStep,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 300),
                                    padding: EdgeInsets.symmetric(vertical: sh * 0.018),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          _primaryColor,
                                          _primaryColor.withValues(alpha: 0.8),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: [
                                        BoxShadow(
                                          color: _primaryColor.withValues(alpha: 0.4),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.volume_up_rounded,
                                          color: Colors.white,
                                          size: sw * 0.05,
                                        ),
                                        SizedBox(width: sw * 0.02),
                                        Text(
                                          localization.t('listen_again'),
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: sw * 0.038,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: sw * 0.03),
                              // Next step button
                              Expanded(
                                flex: 1,
                                child: GestureDetector(
                                  onTap: _goToNextStep,
                                  child: Container(
                                    padding: EdgeInsets.symmetric(vertical: sh * 0.018),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: Colors.white.withValues(alpha: 0.3),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          localization.t('skip'),
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                            fontSize: sw * 0.035,
                                          ),
                                        ),
                                        SizedBox(width: sw * 0.015),
                                        Icon(
                                          Icons.skip_next_rounded,
                                          color: Colors.white,
                                          size: sw * 0.045,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                           SizedBox(height: sw * 0.04),
                           
                        Row(
                          children: [
                            Expanded(
                              child: TextButton.icon(
                                onPressed: _togglePause,
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  backgroundColor:
                                      _isPaused
                                          ? Colors.green.withValues(alpha: 0.24)
                                          : Colors.white.withValues(
                                            alpha: 0.12,
                                          ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                icon: Icon(
                                  _isPaused
                                      ? Icons.play_arrow_rounded
                                      : Icons.pause_rounded,
                                ),
                                label: Text(_isPaused ? localization.t('resume') : localization.t('pause')),
                              ),
                            ),
                            SizedBox(width: sw * 0.02),
                            Expanded(
                              child: TextButton.icon(
                                onPressed: _goToPreviousStep,
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  backgroundColor: Colors.white.withValues(
                                    alpha: 0.12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                icon: const Icon(Icons.skip_previous_rounded),
                                label: Text(localization.t('back')),
                              ),
                            ),
                            SizedBox(width: sw * 0.02),
                            Expanded(
                              child: TextButton.icon(
                                onPressed: _goToNextStep,
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  backgroundColor: Colors.white.withValues(
                                    alpha: 0.12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                icon: const Icon(Icons.skip_next_rounded),
                                label: Text(localization.t('next')),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: sh * 0.02),
                        // Vertical step progress list
                        ...List.generate(widget.steps.length, (index) {
                          final isCurrent = index == _currentStep && !_isCompleted;
                          final isDone = _isCompleted || index < _currentStep;
                          final isLast = index == widget.steps.length - 1;
                          final step = widget.steps[index];

                          return GestureDetector(
                            onTap: () => _jumpToStep(index),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Vertical progress line + circle
                                SizedBox(
                                  width: sw * 0.08,
                                  child: Column(
                                    children: [
                                      // Step circle
                                      AnimatedContainer(
                                        duration: const Duration(milliseconds: 400),
                                        width: sw * 0.065,
                                        height: sw * 0.065,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: isDone
                                              ? Colors.green
                                              : isCurrent
                                                  ? _primaryColor
                                                  : Colors.white.withValues(alpha: 0.1),
                                          border: Border.all(
                                            color: isDone
                                                ? Colors.greenAccent
                                                : isCurrent
                                                    ? Colors.white.withValues(alpha: 0.6)
                                                    : Colors.white.withValues(alpha: 0.2),
                                            width: isCurrent ? 2.5 : 1.5,
                                          ),
                                          boxShadow: isCurrent
                                              ? [
                                                  BoxShadow(
                                                    color: _primaryColor.withValues(alpha: 0.6),
                                                    blurRadius: 12,
                                                    spreadRadius: 2,
                                                  ),
                                                ]
                                              : null,
                                        ),
                                        child: Center(
                                          child: isDone
                                              ? Icon(
                                                  Icons.check,
                                                  color: Colors.white,
                                                  size: sw * 0.035,
                                                )
                                              : Text(
                                                  '${index + 1}',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: sw * 0.03,
                                                  ),
                                                ),
                                        ),
                                      ),
                                      // Connecting line
                                      if (!isLast)
                                        Container(
                                          width: 2,
                                          height: sh * 0.05,
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: isDone
                                                  ? [Colors.greenAccent, Colors.greenAccent.withValues(alpha: 0.3)]
                                                  : isCurrent
                                                      ? [_primaryColor, _primaryColor.withValues(alpha: 0.2)]
                                                      : [Colors.white.withValues(alpha: 0.15), Colors.white.withValues(alpha: 0.05)],
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                // Step content
                                Expanded(
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 300),
                                    margin: EdgeInsets.only(bottom: sh * 0.012),
                                    padding: EdgeInsets.symmetric(
                                      horizontal: sw * 0.03,
                                      vertical: sh * 0.01,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDone
                                          ? Colors.green.withValues(alpha: 0.15)
                                          : isCurrent
                                              ? _primaryColor.withValues(alpha: 0.2)
                                              : Colors.white.withValues(alpha: 0.05),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: isDone
                                            ? Colors.greenAccent.withValues(alpha: 0.3)
                                            : isCurrent
                                                ? _primaryColor.withValues(alpha: 0.5)
                                                : Colors.white.withValues(alpha: 0.1),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Text(
                                          step['emoji'] as String,
                                          style: TextStyle(fontSize: sw * 0.05),
                                        ),
                                        SizedBox(width: sw * 0.025),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                step['label'] as String,
                                                style: TextStyle(
                                                  color: isDone
                                                      ? Colors.greenAccent
                                                      : isCurrent
                                                          ? Colors.white
                                                          : Colors.white.withValues(alpha: 0.6),
                                                  fontSize: sw * 0.033,
                                                  fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w500,
                                                  decoration: isDone ? TextDecoration.lineThrough : null,
                                                  decorationColor: Colors.greenAccent,
                                                ),
                                              ),
                                              if (isCurrent) ...[
                                                SizedBox(height: sh * 0.005),
                                                Text(
                                                  '${localization.t('auto_advance')} ${_fmt(_stepRemaining)}',
                                                  style: TextStyle(
                                                    color: Colors.white.withValues(alpha: 0.6),
                                                    fontSize: sw * 0.025,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: sw * 0.02,
                                            vertical: sh * 0.004,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isDone
                                                ? Colors.green.withValues(alpha: 0.25)
                                                : isCurrent
                                                    ? _primaryColor.withValues(alpha: 0.3)
                                                    : Colors.white.withValues(alpha: 0.08),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            '${step['seconds']}s',
                                            style: TextStyle(
                                              color: isDone
                                                  ? Colors.greenAccent
                                                  : isCurrent
                                                      ? _primaryColor
                                                      : Colors.white.withValues(alpha: 0.5),
                                              fontSize: sw * 0.025,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        SizedBox(height: sh * 0.02),

                      

                        SizedBox(height: sh * 0.02),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildCompletedCard(double sw, double sh) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(sw * 0.04),
          decoration: BoxDecoration(
            color: Colors.green.withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.check_circle_rounded,
            color: Colors.greenAccent,
            size: sw * 0.12,
          ),
        ),
        SizedBox(height: sh * 0.02),
        Text(
          localization.t('all_done'),
          style: TextStyle(
            color: Colors.white,
            fontSize: sw * 0.06,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: sh * 0.01),
        Text(
          localization.t('completed_all_steps'),
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: sw * 0.035,
          ),
        ),
        SizedBox(height: sh * 0.015),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: sw * 0.04,
            vertical: sh * 0.008,
          ),
          decoration: BoxDecoration(
            color: Colors.greenAccent.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            localization.t('great_job'),
            style: TextStyle(
              color: Colors.greenAccent,
              fontSize: sw * 0.03,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveStepCard(
    double sw,
    double sh,
    Map<String, dynamic> currentStep,
    String stepDetail,
    double stepProgress,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Step header with emoji and label
        Row(
          children: [
            Text(
              currentStep['emoji'] as String,
              style: TextStyle(fontSize: sw * 0.08),
            ),
            SizedBox(width: sw * 0.03),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    localization.t('current_step'),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: sw * 0.028,
                    ),
                  ),
                  Text(
                    currentStep['label'] as String,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: sw * 0.045,
                      fontWeight: FontWeight.bold,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: sh * 0.02),

        // Step detail text
        Text(
          stepDetail,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.75),
            fontSize: sw * 0.033,
            height: 1.5,
          ),
        ),
        SizedBox(height: sh * 0.02),

        // Timer and progress row
        Row(
          children: [
            // Countdown circle
            Container(
              width: sw * 0.14,
              height: sw * 0.14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _primaryColor.withValues(alpha: 0.3),
                    _primaryColor.withValues(alpha: 0.1),
                  ],
                ),
                border: Border.all(
                  color: _primaryColor,
                  width: 2.5,
                ),
              ),
              child: Center(
                child: Text(
                  '${_stepRemaining}s',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: sw * 0.04,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            SizedBox(width: sw * 0.04),

            // Progress info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        localization.t('progress'),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: sw * 0.03,
                        ),
                      ),
                      Text(
                        '${(stepProgress * 100).toInt()}%',
                        style: TextStyle(
                          color: _primaryColor,
                          fontSize: sw * 0.035,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: sh * 0.008),
                  // Animated progress bar
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: 10,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: stepProgress,
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _primaryColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: sh * 0.015),

        // Auto-advance info
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: sw * 0.03,
            vertical: sh * 0.01,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.timer_outlined,
                color: Colors.white.withValues(alpha: 0.5),
                size: sw * 0.04,
              ),
              SizedBox(width: sw * 0.02),
              Text(
                'Auto-advances to next step in ${_fmt(_stepRemaining)}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: sw * 0.028,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
