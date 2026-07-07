import 'dart:async';
import 'package:flutter/material.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/core/constants/app_constants.dart';

class ScheduleDetailsScreen extends StatefulWidget {
  final ScheduleModel schedule;
  final VoidCallback? onChanged;

  const ScheduleDetailsScreen({super.key, required this.schedule, this.onChanged});

  @override
  State<ScheduleDetailsScreen> createState() => _ScheduleDetailsScreenState();
}

class _ScheduleDetailsScreenState extends State<ScheduleDetailsScreen>
    with TickerProviderStateMixin {
  late AnimationController _imageController;
  late AnimationController _pulseController;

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
      final period = spaceIdx != -1 ? raw.substring(spaceIdx + 1).trim().toUpperCase() : '';
      final colonIdx = timePart.indexOf(':');
      int hour = int.parse(colonIdx != -1 ? timePart.substring(0, colonIdx) : timePart);
      int minute = int.parse(colonIdx != -1 ? timePart.substring(colonIdx + 1) : '0');
      if (period == 'PM' && hour != 12) hour += 12;
      if (period == 'AM' && hour == 12) hour = 0;
      final now = DateTime.now();
      final scheduled = DateTime(now.year, now.month, now.day, hour.clamp(0, 23), minute.clamp(0, 59));
      final todayKey = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      if (widget.schedule.dateKey != todayKey) return true;
      return now.isAfter(scheduled);
    } catch (_) {
      return false;
    }
  }

  List<Map<String, dynamic>> get _steps => _isMorning
      ? [
          {'label': '🚿 Rinse your mouth with water', 'seconds': 10},
          {'label': '🪥 Apply a pea-sized toothpaste', 'seconds': 10},
          {'label': '↔️ Brush outer surfaces (left)', 'seconds': 20},
          {'label': '↔️ Brush outer surfaces (right)', 'seconds': 20},
          {'label': '↔️ Brush inner surfaces', 'seconds': 20},
          {'label': '⬆️ Brush chewing surfaces', 'seconds': 20},
          {'label': '👅 Brush your tongue', 'seconds': 10},
          {'label': '💧 Rinse thoroughly', 'seconds': 10},
        ]
      : _isNight
          ? [
              {'label': '🍽️ Finished eating for the day?', 'seconds': 5},
              {'label': '🪥 Apply toothpaste to brush', 'seconds': 10},
              {'label': '↔️ Brush outer surfaces (left)', 'seconds': 20},
              {'label': '↔️ Brush outer surfaces (right)', 'seconds': 20},
              {'label': '↔️ Brush inner surfaces', 'seconds': 20},
              {'label': '⬆️ Brush chewing surfaces', 'seconds': 15},
              {'label': '🧵 Floss between each tooth', 'seconds': 20},
              {'label': '👅 Brush your tongue', 'seconds': 5},
              {'label': '💧 Rinse — do not eat after!', 'seconds': 5},
            ]
          : [
              {'label': '🪥 Apply toothpaste to brush', 'seconds': 20},
              {'label': '↔️ Brush all surfaces gently', 'seconds': 80},
              {'label': '💧 Rinse thoroughly', 'seconds': 20},
            ];

  late List<bool> _stepsCompleted;

  String get _imagePath => _isMorning
      ? 'assets/image/sun.png'
      : _isNight
          ? 'assets/image/moon.png'
          : 'assets/image/sun.png';

  Color get _primaryColor => _isCompleted
      ? Colors.green
      : _isMorning
          ? const Color(0xFF4DC8F5)
          : const Color(0xFF6C63FF);

  List<Color> get _bgColors => _isMorning
      ? [kMainBackgroundBlueNormal, kMainBackgroundBlueDark]
      : [Colors.indigo.shade900, Colors.blue.shade900];

  Color get _textColor => Colors.white;

  Color get _subTextColor => _isMorning ? Colors.blue.shade200 : Colors.blue.shade200;

  Color _stepCountdownColor(int secs) {
    if (_isCompleted) return Colors.green;
    if (secs <= 5) return Colors.red;
    if (secs <= 10) return Colors.orange;
    return kMainLoadingIndicatorYellowdark;
  }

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

    _imageController = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    )..forward();

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    )..repeat(reverse: true);
  }

  void _startSession() {
    if (_isRunning || _isCompleted || _isMissed) return;
    setState(() => _isRunning = true);
    _runStepTimer();
    _runTotalTimer();
  }

  void _runStepTimer() {
    _stepTimer?.cancel();
    _stepTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      AppUtils.playSound('assets/sounds/count_down_sec.mp3');
      setState(() {
        if (_stepRemaining > 0) {
          _stepRemaining--;
        } else {
          _advanceStep();
        }
      });
    });
  }

  void _runTotalTimer() {
    _totalTimer?.cancel();
    _totalTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_totalRemaining > 0) {
          _totalRemaining--;
        } else {
          _finishSession();
        }
      });
    });
  }

  void _advanceStep() {
    _stepsCompleted[_currentStep] = true;
    AppUtils.playSound(AppConstants.soundStepDone);
    if (_currentStep < _steps.length - 1) {
      _currentStep++;
      _stepRemaining = _steps[_currentStep]['seconds'] as int;
    } else {
      _finishSession();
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
    AppUtils.playSound(AppConstants.soundCompletedSchedule);
    _showCompletionDialog();
  }

  Future<void> _changeTime() async {
    // Morning: 5 AM–11 AM, Night: 6 PM–11 PM
    final initialHour = _isMorning ? 7 : 21;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initialHour, minute: 0),
      helpText: _isMorning ? 'Select Morning Time' : 'Select Night Time',
      builder: (context, child) => MediaQuery(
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

    final formatted = picked.format(context);
    setState(() => widget.schedule.time = formatted);
    HivService.updateSchedule(widget.schedule);
    widget.onChanged?.call();
  }

  void _showCompletionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.green.shade900,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          '🎉 All Done!',
          style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        content: Text(
          '${widget.schedule.title} brushing completed!\nGreat job keeping your teeth clean 🦷',
          style: const TextStyle(color: Colors.white70, fontSize: 15),
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text(
              'Done ✅',
              style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 16),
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
    final stepProgress = _isCompleted
        ? 1.0
        : stepSecs == 0
            ? 0.0
            : (stepElapsed / stepSecs).clamp(0.0, 1.0);
    final totalElapsed = _totalDuration - _totalRemaining;
    final totalProgress = _isCompleted
        ? 1.0
        : (totalElapsed / _totalDuration).clamp(0.0, 1.0);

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
            child: Column(
              children: [
                // ── Header ──
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: sw * 0.04, vertical: sh * 0.015),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Icon(Icons.arrow_back, color: _textColor, size: sw * 0.07),
                      ),
                      SizedBox(width: sw * 0.03),
                      Expanded(
                        child: Text(
                          '${widget.schedule.title} Routine',
                          style: TextStyle(
                            fontSize: sw * 0.058,
                            fontWeight: FontWeight.bold,
                            color: _textColor,
                          ),
                        ),
                      ),
                      // Total timer badge
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        padding: EdgeInsets.symmetric(horizontal: sw * 0.03, vertical: sh * 0.006),
                        decoration: BoxDecoration(
                          color: _totalCountdownColor().withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _totalCountdownColor(), width: 2),
                        ),
                        child: Text(
                          _isCompleted ? '02:00' : _fmt(_totalRemaining),
                          style: TextStyle(
                            color: _totalCountdownColor(),
                            fontWeight: FontWeight.bold,
                            fontSize: sw * 0.04,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Total progress bar ──
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: sw * 0.04),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 300),
                        style: TextStyle(
                          color: _isCompleted ? Colors.greenAccent : _subTextColor,
                          fontSize: sw * 0.034,
                          fontWeight: _isCompleted ? FontWeight.bold : FontWeight.normal,
                        ),
                        child: Text(
                          _isCompleted
                              ? '✅  100% Completed!'
                              : 'Total Progress  ${(totalProgress * 100).toInt()}%',
                        ),
                      ),
                      SizedBox(height: sh * 0.006),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.0, end: totalProgress),
                          duration: const Duration(milliseconds: 400),
                          builder: (_, value, __) => LinearProgressIndicator(
                            value: value,
                            minHeight: sh * 0.018,
                            backgroundColor: Colors.white.withValues(alpha: 0.25),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              _isCompleted ? Colors.greenAccent : _totalCountdownColor(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: sh * 0.015),

                // ── Animated Image ──
                ScaleTransition(
                  scale: Tween<double>(begin: 0.6, end: 1.0).animate(
                    CurvedAnimation(parent: _imageController, curve: Curves.elasticOut),
                  ),
                  child: FadeTransition(
                    opacity: _imageController,
                    child: Image.asset(
                      _imagePath,
                      width: sw * 0.35,
                      height: sw * 0.35,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),

                SizedBox(height: sh * 0.01),

                // ── Countdown circle ──
                AnimatedBuilder(
                  animation: _pulseController,
                  builder: (_, __) {
                    final isUrgent = _stepRemaining <= 5 && _isRunning;
                    return Transform.scale(
                      scale: isUrgent ? 1.0 + (_pulseController.value * 0.07) : 1.0,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        width: sw * 0.36,
                        height: sw * 0.36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              _stepCountdownColor(_stepRemaining).withValues(alpha: 0.35),
                              _stepCountdownColor(_stepRemaining).withValues(alpha: 0.05),
                            ],
                          ),
                          border: Border.all(
                            color: _stepCountdownColor(_stepRemaining),
                            width: isUrgent ? 3.5 : 2.5,
                          ),
                        ),
                        child: _isCompleted
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.check_circle, color: Colors.greenAccent, size: sw * 0.14),
                                  Text(
                                    'Done!',
                                    style: TextStyle(
                                      fontSize: sw * 0.045,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.greenAccent,
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '$_stepRemaining',
                                    style: TextStyle(
                                      fontSize: sw * 0.13,
                                      fontWeight: FontWeight.bold,
                                      color: _stepCountdownColor(_stepRemaining),
                                    ),
                                  ),
                                  Text(
                                    'sec  •  step ${_currentStep + 1}/${_steps.length}',
                                    style: TextStyle(
                                      fontSize: sw * 0.028,
                                      color: _stepCountdownColor(_stepRemaining),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    );
                  },
                ),

                SizedBox(height: sh * 0.015),

                // ── Action button / status banner ──
                if (_isCompleted)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    padding: EdgeInsets.symmetric(horizontal: sw * 0.08, vertical: sh * 0.016),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: Colors.greenAccent, width: 2),
                    ),
                    child: Text(
                      '✅  Brushing Completed!',
                      style: TextStyle(
                        color: Colors.greenAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: sw * 0.042,
                      ),
                    ),
                  )
                else if (_isMissed)
                  Column(
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: sw * 0.08, vertical: sh * 0.016),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: Colors.redAccent, width: 2),
                        ),
                        child: Text(
                          '❌  Brushing Missed',
                          style: TextStyle(
                            color: Colors.redAccent,
                            fontWeight: FontWeight.bold,
                            fontSize: sw * 0.042,
                          ),
                        ),
                      ),
                      SizedBox(height: sh * 0.012),
                      GestureDetector(
                        onTap: _changeTime,
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: sw * 0.08, vertical: sh * 0.014),
                          decoration: BoxDecoration(
                            color: _primaryColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(color: _primaryColor, width: 2),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.access_time, color: _primaryColor, size: sw * 0.045),
                              SizedBox(width: sw * 0.02),
                              Text(
                                'Change Time',
                                style: TextStyle(
                                  color: _primaryColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: sw * 0.042,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                else if (!_isRunning)
                  GestureDetector(
                    onTap: _startSession,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: sw * 0.1, vertical: sh * 0.016),
                      decoration: BoxDecoration(
                        color: _primaryColor,
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: _primaryColor.withValues(alpha: 0.5),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Text(
                        '▶  Start Brushing',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: sw * 0.045,
                        ),
                      ),
                    ),
                  ),

                SizedBox(height: sh * 0.02),

                // ── Steps list ──
                AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  margin: EdgeInsets.symmetric(horizontal: sw * 0.04),
                  padding: EdgeInsets.all(sw * 0.04),
                  decoration: BoxDecoration(
                    color: _isCompleted
                        ? Colors.green.withValues(alpha: 0.2)
                        : Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _isCompleted
                          ? Colors.greenAccent.withValues(alpha: 0.6)
                          : Colors.white.withValues(alpha: 0.2),
                      width: _isCompleted ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (_isCompleted)
                            Padding(
                              padding: EdgeInsets.only(right: sw * 0.02),
                              child: Icon(Icons.check_circle, color: Colors.greenAccent, size: sw * 0.055),
                            ),
                          Text(
                            'How to Brush',
                            style: TextStyle(
                              fontSize: sw * 0.048,
                              fontWeight: FontWeight.bold,
                              color: _isCompleted ? Colors.greenAccent : _textColor,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: sh * 0.012),

                      // Active step / completed banner
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Container(
                          key: ValueKey(_isCompleted ? 'done' : _currentStep),
                          width: double.infinity,
                          padding: EdgeInsets.all(sw * 0.04),
                          decoration: BoxDecoration(
                            color: _isCompleted
                                ? Colors.greenAccent.withValues(alpha: 0.15)
                                : _primaryColor.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _isCompleted ? Colors.greenAccent : _primaryColor,
                              width: 2,
                            ),
                          ),
                          child: _isCompleted
                              ? Row(
                                  children: [
                                    Icon(Icons.check_circle, color: Colors.greenAccent, size: sw * 0.06),
                                    SizedBox(width: sw * 0.03),
                                    Text(
                                      'All steps completed! 🎉',
                                      style: TextStyle(
                                        fontSize: sw * 0.04,
                                        color: Colors.greenAccent,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _steps[_currentStep]['label'] as String,
                                      style: TextStyle(
                                        fontSize: sw * 0.04,
                                        color: _textColor,
                                        fontWeight: FontWeight.w600,
                                        height: 1.4,
                                      ),
                                    ),
                                    SizedBox(height: sh * 0.008),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(6),
                                            child: LinearProgressIndicator(
                                              value: stepProgress,
                                              minHeight: sh * 0.009,
                                              backgroundColor: Colors.white.withValues(alpha: 0.25),
                                              valueColor: AlwaysStoppedAnimation<Color>(
                                                _stepCountdownColor(_stepRemaining),
                                              ),
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: sw * 0.02),
                                        Text(
                                          '${_steps[_currentStep]['seconds']}s',
                                          style: TextStyle(
                                            color: _stepCountdownColor(_stepRemaining),
                                            fontWeight: FontWeight.bold,
                                            fontSize: sw * 0.032,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                        ),
                      ),

                      SizedBox(height: sh * 0.012),

                      // All steps
                      ...List.generate(_steps.length, (i) {
                        final isActive = i == _currentStep && !_isCompleted;
                        final isDone = _stepsCompleted[i];
                        final secs = _steps[i]['seconds'] as int;

                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: EdgeInsets.only(bottom: sh * 0.007),
                          padding: EdgeInsets.symmetric(horizontal: sw * 0.03, vertical: sh * 0.009),
                          decoration: BoxDecoration(
                            color: isDone
                                ? Colors.green.withValues(alpha: 0.18)
                                : isActive
                                    ? _primaryColor.withValues(alpha: 0.2)
                                    : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isDone
                                  ? Colors.greenAccent.withValues(alpha: 0.5)
                                  : isActive
                                      ? _primaryColor
                                      : Colors.white.withValues(alpha: 0.12),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: sw * 0.07,
                                height: sw * 0.07,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isDone
                                      ? Colors.green
                                      : isActive
                                          ? _primaryColor
                                          : Colors.white.withValues(alpha: 0.15),
                                ),
                                child: Center(
                                  child: isDone
                                      ? Icon(Icons.check, color: Colors.white, size: sw * 0.04)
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
                              SizedBox(width: sw * 0.03),
                              Expanded(
                                child: Text(
                                  _steps[i]['label'] as String,
                                  style: TextStyle(
                                    fontSize: sw * 0.033,
                                    color: isDone
                                        ? Colors.greenAccent
                                        : isActive
                                            ? _textColor
                                            : _subTextColor,
                                    decoration: isDone ? TextDecoration.lineThrough : null,
                                    decorationColor: Colors.greenAccent,
                                  ),
                                ),
                              ),
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: sw * 0.018, vertical: sh * 0.003),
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
                        );
                      }),
                    ],
                  ),
                ),

                SizedBox(height: sh * 0.04),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
