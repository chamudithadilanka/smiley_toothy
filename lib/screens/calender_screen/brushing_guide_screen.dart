part of 'schedule_details_screen.dart';

class _BrushingGuideScreen extends StatefulWidget {
  const _BrushingGuideScreen({
    required this.steps,
    required this.night,
    required this.onComplete,
    required this.schedule,
  });
  final List<BrushStep> steps;
  final bool night;
  final Future<bool> Function(int elapsed) onComplete;
  final ScheduleModel schedule;

  @override
  State<_BrushingGuideScreen> createState() => _BrushingGuideScreenState();
}

class _BrushingGuideScreenState extends State<_BrushingGuideScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _tts = FlutterTts();
  late final Future<void> _voiceReady;
  late final AnimationController _timeline;
  int _index = 0;
  int _elapsed = 0;
  int _voiceRequest = 0;
  int _activeSeconds = 0;
  bool _muted = false;
  bool _manualPause = false;
  bool _background = false;
  bool _overlay = false;
  bool _done = false;
  bool _saving = false;
  bool _failed = false;
  bool _leaving = false;
  Timer? _washTimer;

  int get _total => widget.steps.last.end;
  BrushStep get _step => widget.steps[_index];
  bool get _paused => _manualPause || _background || _overlay;
  bool get _stopped => _paused || _done || _saving || _failed || _leaving;
  Color get _accent => routineBlue(widget.night);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _voiceReady = _configureVoice();
    // One clock covers the whole session. The step, ring and remaining time
    // always refer to the same instant, including after manual navigation.
    _timeline =
        AnimationController(
            vsync: this,
            duration: Duration(seconds: _total),
            animationBehavior: AnimationBehavior.preserve,
          )
          ..addListener(_tick)
          ..forward();
    _speak();
  }

  Future<void> _configureVoice() async {
    try {
      await _tts.setLanguage(localization.speechLocale);
      await _tts.setSpeechRate(0.48);
    } catch (_) {
      // The visual guide works even without a speech engine.
    }
  }

  Future<void> _silence() async {
    _voiceRequest++;
    try {
      await _tts.stop();
    } catch (_) {}
  }

  Future<void> _speak({bool replay = false, String? cue}) async {
    if (_muted || _stopped && !replay) return;
    final request = ++_voiceRequest;
    await _voiceReady;
    if (!mounted || request != _voiceRequest) return;
    try {
      await _tts.stop();
      if (!mounted || request != _voiceRequest) return;
      await _tts.speak(cue ?? _step.action.tip);
    } catch (_) {
      // Some devices do not support the selected language.
    }
  }

  void _tick() {
    final seconds = (_timeline.value * _total * 1000000).round() ~/ 1000000;
    if (seconds == _elapsed || _stopped) return;
    _activeSeconds += seconds - _elapsed;
    if (seconds >= _total) {
      _finish();
      return;
    }
    final next = widget.steps.indexWhere((s) => seconds < s.end);
    final changed = next != _index;
    final cue = changed || _muted ? null : _newTarget(seconds);
    setState(() {
      _elapsed = seconds;
      _index = next;
    });
    if (!_muted) {
      if (changed) {
        AppUtils.playSound(AppConstants.soundStepDone);
        _speak();
      } else if (cue != null) {
        _speak(cue: cue);
      } else if (_step.end - seconds <= 3) {
        AppUtils.playSound('assets/sounds/count_down_sec.mp3');
      }
    }
  }

  // Short spoken cues let users follow jaw changes without watching the phone.
  String? _newTarget(int seconds) {
    final action = _step.action;
    if (!action.showsMouth ||
        seconds - _step.start < 5 ||
        _step.end - seconds < 3) {
      return null;
    }
    MouthPass at(int s) =>
        MouthPass.at(action, (s - _step.start) / _step.seconds);
    final previous = at(_elapsed);
    final current = at(seconds);
    if (current.action != previous.action) return current.action.tip;
    return previous.label == current.label ? null : current.label;
  }

  void _sync() {
    if (_stopped) {
      _timeline.stop();
      _silence();
      AppUtils.stopAllSounds();
    } else if (!_timeline.isAnimating) {
      _timeline.forward();
      _speak();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted || _done || _leaving) return;
    setState(() => _background = state != AppLifecycleState.resumed);
    _sync();
  }

  void _jump(int index) {
    if (_done || _saving || _leaving || index < 0) return;
    if (index >= widget.steps.length) {
      _finish();
      return;
    }
    _timeline.stop();
    _silence();
    setState(() {
      _index = index;
      _elapsed = _step.start;
      _timeline.value = _elapsed / _total;
    });
    _sync();
  }

  Future<void> _finish() async {
    if (_done || _saving || _leaving) return;
    _timeline.stop();
    _silence();
    setState(() {
      _saving = true;
      _failed = false;
      _elapsed = _total;
      _timeline.value = 1;
    });
    final saved = await widget.onComplete(_activeSeconds);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _done = saved;
      _failed = !saved;
    });
    if (saved && !_muted) {
      AppUtils.playSound(AppConstants.soundCompletedSchedule);
    }
    final slot = widget.schedule;
    if (saved && ToothCare.eligible(slot)) {
      // Let the completion animation land before replacing the timer.
      _washTimer = Timer(const Duration(milliseconds: 1100), () {
        if (!mounted ||
            _leaving ||
            ModalRoute.of(context)?.isCurrent != true ||
            !ToothCare.eligible(slot)) {
          return;
        }
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => ToothWashScreen(slot: slot),
          ),
        );
      });
    }
  }

  void _leave() {
    if (_leaving || _saving) return;
    _leaving = true;
    _timeline.stop();
    _silence();
    Navigator.of(context).pop();
  }

  Future<void> _confirmExit() async {
    if (_overlay || _saving || _leaving) return;
    if (_done) {
      _leave();
      return;
    }
    setState(() => _overlay = true);
    _sync();
    final leave = await showDialog<bool>(
      context: context,
      builder:
          (dialog) => AlertDialog(
            title: Text(localization.t('exit_brushing')),
            content: Text(localization.t('exit_brushing_desc')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(localization.t('exit')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: Text(localization.t('stay')),
              ),
            ],
          ),
    );
    if (!mounted) return;
    if (leave == true) {
      _leave();
      return;
    }
    setState(() => _overlay = false);
    _sync();
  }

  Future<void> _chooseStep() async {
    if (_overlay || _saving || _done) return;
    setState(() => _overlay = true);
    _sync();
    final index = await showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.78,
        maxWidth: 620,
      ),
      backgroundColor: Colors.white,
      builder:
          (sheet) => SafeArea(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    localization.t('brush_guide'),
                    style: const TextStyle(
                      color: routineInk,
                      fontWeight: FontWeight.w700,
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final (i, step) in widget.steps.indexed)
                    _StepRow(
                      step: step,
                      done: i < _index,
                      current: i == _index,
                      onTap: () => Navigator.pop(sheet, i),
                    ),
                ],
              ),
            ),
          ),
    );
    if (!mounted) return;
    setState(() => _overlay = false);
    if (index != null && index != _index) {
      _jump(index);
    } else {
      _sync();
    }
  }

  @override
  void dispose() {
    _washTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _timeline.dispose();
    _silence();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final sceneHeight = (MediaQuery.sizeOf(context).height * 0.335).clamp(
      180.0,
      324.0,
    );
    final last = _index == widget.steps.length - 1;
    final progress = _timeline.drive(
      CurveTween(curve: Interval(_step.start / _total, _step.end / _total)),
    );
    return PopScope(
      canPop: _done,
      onPopInvokedWithResult: (popped, result) {
        if (!popped) _confirmExit();
      },
      child: Scaffold(
        backgroundColor: routinePaper,
        appBar: _routineBar(
          context,
          widget.night,
          localization.t('brush_guide'),
          back: _confirmExit,
          trailing:
              _done
                  ? null
                  : IconButton(
                    tooltip: localization.t(
                      _muted ? 'unmute_guide' : 'mute_guide',
                    ),
                    icon: Icon(
                      _muted
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                    ),
                    onPressed: () {
                      setState(() => _muted = !_muted);
                      if (_muted) {
                        _silence();
                        AppUtils.stopAllSounds();
                      } else {
                        _speak();
                      }
                    },
                  ),
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: SingleChildScrollView(
            child: Column(
              children: [
                if (!_done)
                  ColoredBox(
                    color: skyColor(widget.night),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 6,
                      ),
                      child: Row(
                        children: [
                          for (var i = 0; i < widget.steps.length; i++)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                child: AnimatedContainer(
                                  duration:
                                      reduced
                                          ? Duration.zero
                                          : const Duration(milliseconds: 220),
                                  height: 5,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(9),
                                    color:
                                        i < _index
                                            ? Colors.white
                                            : Colors.white24,
                                  ),
                                  child:
                                      i == _index
                                          ? AnimatedBuilder(
                                            animation: progress,
                                            builder:
                                                (
                                                  _,
                                                  _,
                                                ) => LinearProgressIndicator(
                                                  value: progress.value,
                                                  backgroundColor: const Color(
                                                    0x55ffdf71,
                                                  ),
                                                  color: const Color(
                                                    0xffffdf71,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(9),
                                                ),
                                          )
                                          : null,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                SizedBox(
                  height: sceneHeight,
                  width: double.infinity,
                  child: BrushingScene(
                    night: widget.night,
                    action: _done ? null : _step.action,
                    stepSeconds: _step.seconds,
                    paused: !_done && _stopped,
                    done: _done,
                    progress: _done ? null : progress,
                  ),
                ),
                _Content(
                  child: Column(
                    children: [
                      if (_done) ...[
                        const SizedBox(height: 20),
                        const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xff00977b),
                          size: 54,
                        ),
                        Text(
                          localization.t('all_done'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: routineInk,
                            fontSize: 30,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          localization.t('great_job'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 17,
                            color: routineMuted,
                          ),
                        ),
                      ] else if (_failed)
                        Text(
                          localization.t('save_failed'),
                          style: const TextStyle(
                            color: routineInk,
                            fontSize: 17,
                          ),
                        )
                      else ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${_step.end - _elapsed}',
                              style: const TextStyle(
                                color: routineInk,
                                fontSize: 46,
                                height: 1.16,
                                fontWeight: FontWeight.w800,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                localization.t('seconds'),
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  color: routineMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          localization.format('step_position', {
                            'step': _index + 1,
                            'total': widget.steps.length,
                          }),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: _accent,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 10),
                        AnimatedSwitcher(
                          duration:
                              reduced
                                  ? Duration.zero
                                  : const Duration(milliseconds: 260),
                          child: Column(
                            key: ValueKey(_index),
                            children: [
                              Text(
                                _step.action.label,
                                semanticsLabel: _step.action.label,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: routineInk,
                                  fontSize: 23,
                                  fontWeight: FontWeight.w800,
                                  height: 1.22,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _step.action.tip,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: routineMuted,
                                  fontSize: 16,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 6,
                          children: [
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor: _accent,
                                backgroundColor: _accent.withValues(
                                  alpha: 0.08,
                                ),
                              ),
                              onPressed:
                                  _muted ? null : () => _speak(replay: true),
                              icon: const Icon(Icons.replay_rounded),
                              label: Text(localization.t('listen_again')),
                            ),
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor: _accent,
                                backgroundColor: _accent.withValues(
                                  alpha: 0.08,
                                ),
                              ),
                              onPressed: _chooseStep,
                              icon: const Icon(
                                Icons.format_list_numbered_rounded,
                              ),
                              label: Text(localization.t('all_steps')),
                            ),
                          ],
                        ),
                        if (!last)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              '${localization.t("next_step")}  ·  ${widget.steps[_index + 1].action.label}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14,
                                color: routineMuted,
                              ),
                            ),
                          ),
                      ],
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: _Dock(
          child:
              _done || _failed
                  ? _ActionButton(
                    label: localization.t(_done ? 'back_to_routine' : 'save'),
                    icon: _done ? Icons.check_rounded : Icons.save_rounded,
                    color: _accent,
                    onPressed: _done ? _leave : _finish,
                  )
                  : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _Info(
                          Icons.timer_outlined,
                          '${localization.t("time_left")}  ${brushTime(_total - _elapsed)}',
                          _accent,
                        ),
                      ),
                      Row(
                        children: [
                          IconButton.filledTonal(
                            style: IconButton.styleFrom(
                              backgroundColor: _accent.withValues(alpha: 0.1),
                              foregroundColor: _accent,
                            ),
                            tooltip: localization.t('back'),
                            onPressed:
                                _index == 0 || _saving
                                    ? null
                                    : () => _jump(_index - 1),
                            icon: const Icon(Icons.skip_previous_rounded),
                            iconSize: 29,
                            constraints: const BoxConstraints.tightFor(
                              width: 48,
                              height: 48,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _ActionButton(
                              label: localization.t(
                                _manualPause ? 'resume' : 'pause',
                              ),
                              icon:
                                  _manualPause
                                      ? Icons.play_arrow_rounded
                                      : Icons.pause_rounded,
                              color: _accent,
                              onPressed:
                                  _saving
                                      ? null
                                      : () {
                                        setState(
                                          () => _manualPause = !_manualPause,
                                        );
                                        _sync();
                                      },
                            ),
                          ),
                          const SizedBox(width: 10),
                          IconButton.filledTonal(
                            style: IconButton.styleFrom(
                              backgroundColor: _accent.withValues(alpha: 0.1),
                              foregroundColor: _accent,
                            ),
                            tooltip: localization.t(last ? 'done' : 'next'),
                            onPressed: _saving ? null : () => _jump(_index + 1),
                            icon: Icon(
                              last
                                  ? Icons.check_rounded
                                  : Icons.skip_next_rounded,
                            ),
                            iconSize: 29,
                            constraints: const BoxConstraints.tightFor(
                              width: 48,
                              height: 48,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
        ),
      ),
    );
  }
}
