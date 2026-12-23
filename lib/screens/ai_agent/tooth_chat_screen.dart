import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/models/schedule_model.dart';

enum ToothMood { happy, sad, crash, normal }

/// Convert a requested brush time to the format used by stored schedules.
String? chatBrushTime(String message) {
  final text = message.toLowerCase();
  if (!RegExp(r'schedule|brush|time|දත් මදි|දත් මැද|කාලසටහන|මතක් කරන්න|වේලාව').hasMatch(text)) {
    return null;
  }
  final match = RegExp(r'(?:^|[^0-9])(\d{1,2})[:.](\d{2})(?!\d)\s*(am|pm)?').firstMatch(text);
  if (match == null) return null;
  var hour = int.parse(match[1]!);
  final minute = match[2]!;
  if (hour > 23 || int.parse(minute) > 59) return null;
  final pm = RegExp(r'ප\.?\s*ව\.|සවස|හවස|රෑ|රාත්‍රි|රාත්‍රී').hasMatch(text);
  final am = RegExp(r'පෙ\.?\s*ව\.|උදේ|උදෑසන').hasMatch(text);
  final period = match[3] ?? (pm ? 'pm' : am ? 'am' : null);
  if (period != null && (hour < 1 || hour > 12)) return null;
  if (period != null) hour = hour % 12 + (period == 'pm' ? 12 : 0);
  return '${hour % 12 == 0 ? 12 : hour % 12}:$minute ${hour < 12 ? "AM" : "PM"}';
}

class ToothChatScreen extends StatefulWidget {
  const ToothChatScreen({super.key});

  @override
  State<ToothChatScreen> createState() => _ToothChatScreenState();
}

class _ToothChatScreenState extends State<ToothChatScreen>
    with TickerProviderStateMixin {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _isLoading = false;

  // ── Voice Agent ──
  final SpeechToText _speechToText = SpeechToText();
  final FlutterTts _flutterTts = FlutterTts();
  bool _isListening = false;
  bool _isSpeaking = false;
  String _lastWords = '';
  bool _speechEnabled = false;
  bool _isVoiceMode = false; // Voice-to-voice mode toggle

  // ── API CONFIG ──
  static const _apiKey = String.fromEnvironment('OPENROUTER_API_KEY');
  static const String _model = 'nvidia/nemotron-3-nano-omni-30b-a3b-reasoning:free';

  // ── Animation Controllers ──
  late AnimationController _toothBobController;
  late Animation<double> _toothBob;
  late AnimationController _pulseController;
  late AnimationController _glowController;
  late AnimationController _sparkleController;
  late AnimationController _slideInController;
  late AnimationController _shakeController;
  late AnimationController _floatController;
  late AnimationController _rippleController;
  late AnimationController _breatheController;
  late AnimationController _rotateController;
  late AnimationController _waveController;
  late AnimationController _confettiController;
  late AnimationController _headerSlideController;

  late Animation<double> _pulseScale;
  late Animation<double> _glowOpacity;
  late Animation<double> _sparkleRotate;
  late Animation<Offset> _slideInOffset;
  late Animation<double> _shakeOffset;
  late Animation<double> _floatOffset;
  late Animation<double> _rippleScale;
  late Animation<double> _breatheScale;
  late Animation<double> _rotateAngle;
  late Animation<double> _waveOffset;
  late Animation<Offset> _headerSlide;
  late List<_ConfettiParticle> _confettiParticles;

  final Random _random = Random();

  ToothMood get _mood {
    final dateKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final schedules = HivService.getSchedulesForDate(dateKey);
    if (schedules.isEmpty) return ToothMood.normal;

    final morning = schedules.where((s) => s.title == 'Morning').firstOrNull;
    final night = schedules.where((s) => s.title == 'Night').firstOrNull;

    if (morning == null || night == null) return ToothMood.normal;

    final morningDone = morning.isCompleted;
    final nightDone = night.isCompleted;
    final morningMissed = !morningDone && _isTimePassed(morning);
    final nightMissed = !nightDone && _isTimePassed(night);

    if (morningDone && nightDone) return ToothMood.happy;
    if (morningMissed && nightMissed) return ToothMood.crash;
    if (morningMissed || nightMissed) return ToothMood.sad;
    return ToothMood.normal;
  }

  bool _isTimePassed(ScheduleModel s) {
    try {
      final raw = s.time.trim();
      final spIdx = raw.lastIndexOf(' ');
      final timePart = spIdx != -1 ? raw.substring(0, spIdx).trim() : raw;
      final period =
          spIdx != -1 ? raw.substring(spIdx + 1).trim().toUpperCase() : '';
      final colIdx = timePart.indexOf(':');
      int h = int.parse(
        colIdx != -1 ? timePart.substring(0, colIdx) : timePart,
      );
      int m = int.parse(colIdx != -1 ? timePart.substring(colIdx + 1) : '0');
      if (period == 'PM' && h != 12) h += 12;
      if (period == 'AM' && h == 12) h = 0;
      final now = DateTime.now();
      final scheduled = DateTime(now.year, now.month, now.day, h, m);
      return now.isAfter(scheduled);
    } on FormatException catch (e) {
      debugPrint('Error parsing time: ${s.time} - $e');
      return false;
    } catch (e) {
      debugPrint('Unexpected error in _isTimePassed: $e');
      return false;
    }
  }

  _MoodConfig get _moodConfig {
    switch (_mood) {
      case ToothMood.happy:
        return _MoodConfig(
          image: 'assets/image/happy.png',
          name: 'Sparkle',
          emoji: '😁',
          color: const Color(0xFF2E7D32),
          accentColor: const Color(0xFF4CAF50),
          bgColor: const Color(0xFFF1F8F1),
          moodLabel: localization.t('happy_mood'),
          moodBadge: localization.t('happy_badge'),
          greeting:
              localization.t('happy_hello'),
          personality:
              '''You are Sparkle, an extremely happy and energetic tooth character emoji assistant. You celebrate every brushing win, use lots of emojis, and give enthusiastic dental advice.''',
        );
      case ToothMood.sad:
        return _MoodConfig(
          image: 'assets/image/sad.png',
          name: 'Denty',
          emoji: '😢',
          color: const Color(0xFF1565C0),
          accentColor: const Color(0xFF42A5F5),
          bgColor: const Color(0xFFF0F6FF),
          moodLabel: localization.t('sad_mood'),
          moodBadge: localization.t('sad_badge'),
          greeting:
              localization.t('sad_hello'),
          personality:
              '''You are Denty, a sad and slightly gloomy tooth character. You gently remind users about their missed brushing and give caring dental advice.''',
        );
      case ToothMood.crash:
        return _MoodConfig(
          image: 'assets/image/crash.png',
          name: 'Grumpy',
          emoji: '😤',
          color: const Color(0xFFC62828),
          accentColor: const Color(0xFFEF5350),
          bgColor: const Color(0xFFFFF5F5),
          moodLabel: localization.t('angry_mood'),
          moodBadge: localization.t('angry_badge'),
          greeting:
              localization.t('angry_hello'),
          personality:
              '''You are Grumpy, a dramatically angry and frustrated tooth character. You are upset about missed brushing but still give helpful dental advice.''',
        );
      case ToothMood.normal:
        return _MoodConfig(
          image: 'assets/image/normal.png',
          name: 'Chomper',
          emoji: '😊',
          color: const Color(0xFF0277BD),
          accentColor: const Color(0xFF4DC8F5),
          bgColor: const Color(0xFFF0FAFF),
          moodLabel: localization.t('ready_mood'),
          moodBadge: localization.t('ready_badge'),
          greeting:
              localization.t('ready_hello'),
          personality:
              '''You are Chomper, a friendly and motivating tooth character. You give helpful dental tips and encourage good oral hygiene habits.''',
        );
    }
  }

  @override
  void initState() {
    super.initState();

    _toothBobController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _toothBob = Tween<double>(begin: -7, end: 7).animate(
      CurvedAnimation(parent: _toothBobController, curve: Curves.easeInOut),
    );

    _headerSlideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _headerSlide = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _headerSlideController,
        curve: Curves.easeOutCubic,
      ),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _pulseScale = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.elasticOut),
    );

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _glowOpacity = Tween<double>(begin: 0.2, end: 0.6).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );

    _sparkleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
    _sparkleRotate = Tween<double>(begin: 0, end: 2 * pi).animate(
      CurvedAnimation(parent: _sparkleController, curve: Curves.linear),
    );

    _slideInController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _slideInOffset = Tween<Offset>(
      begin: const Offset(0.5, 0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _slideInController, curve: Curves.easeOutCubic),
    );

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _shakeOffset = Tween<double>(begin: 0, end: 8).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn),
    );

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    _floatOffset = Tween<double>(begin: 0, end: -15).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );

    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _rippleScale = Tween<double>(begin: 0.5, end: 2.0).animate(
      CurvedAnimation(parent: _rippleController, curve: Curves.easeOut),
    );

    _breatheController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _breatheScale = Tween<double>(begin: 0.98, end: 1.02).animate(
      CurvedAnimation(parent: _breatheController, curve: Curves.easeInOut),
    );

    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();
    _rotateAngle = Tween<double>(begin: 0, end: 2 * pi).animate(
      CurvedAnimation(parent: _rotateController, curve: Curves.linear),
    );

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat();
    _waveOffset = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _waveController, curve: Curves.easeInOut),
    );

    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );
    _confettiParticles = _generateConfetti();

    // Initialize voice agent
    _initVoice();

    _headerSlideController.forward();

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) _rippleController.forward(from: 0);
    });

    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) {
        _pulseController.forward(from: 0);
        _triggerMoodAnimation();
      }
    });

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() {
          _messages.add(
            _ChatMessage(text: _moodConfig.greeting, isUser: false),
          );
        });
        _slideInController.forward(from: 0);
      }
    });
  }

  void _triggerMoodAnimation() {
    switch (_mood) {
      case ToothMood.happy:
        _confettiController.forward(from: 0);
        _sparkleController.reset();
        break;
      case ToothMood.crash:
        _shakeController
            .forward(from: 0)
            .then((_) => _shakeController.reverse());
        break;
      case ToothMood.sad:
        _shakeController
            .forward(from: 0)
            .then((_) => _shakeController.reverse());
        break;
      default:
        break;
    }
  }

  List<_ConfettiParticle> _generateConfetti() {
    final colors = [
      Colors.red,
      Colors.blue,
      Colors.yellow,
      Colors.green,
      Colors.pink,
      Colors.purple,
    ];
    return List.generate(30, (index) {
      return _ConfettiParticle(
        color: colors[_random.nextInt(colors.length)],
        startX: _random.nextDouble() * 200 + 50,
        endX: _random.nextDouble() * 300 - 100,
        startY: 0.0,
        endY: _random.nextDouble() * 300 + 100,
        size: _random.nextDouble() * 8 + 4,
        rotation: _random.nextDouble() * 360,
        delay: _random.nextDouble(),
      );
    });
  }

  @override
  void dispose() {
    _speechToText.stop();
    _flutterTts.stop();
    _toothBobController.dispose();
    _pulseController.dispose();
    _glowController.dispose();
    _sparkleController.dispose();
    _slideInController.dispose();
    _shakeController.dispose();
    _floatController.dispose();
    _rippleController.dispose();
    _breatheController.dispose();
    _rotateController.dispose();
    _waveController.dispose();
    _confettiController.dispose();
    _headerSlideController.dispose();
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 200), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ── Voice Agent Methods ──
  Future<void> _initVoice() async {
    try {
      _speechEnabled = await _speechToText.initialize(
        onError: (error) {
          debugPrint('Speech error: $error');
          if (_isVoiceMode && mounted) {
            setState(() => _isListening = false);
          }
        },
        onStatus: (status) {
          debugPrint('Speech status: $status');
          if (status == 'notListening' && _isVoiceMode && !_isSpeaking && mounted) {
            // Auto-restart listening in voice mode
            Future.delayed(const Duration(milliseconds: 500), () {
              if (_isVoiceMode && mounted && !_isSpeaking && !_isLoading) {
                _startListening();
              }
            });
          }
        },
      );

      if (!_speechEnabled && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(localization.t('microphone_needed')),
            backgroundColor: Colors.orange,
          ),
        );
      }

      // Configure TTS
      await _flutterTts.setLanguage(localization.speechLocale);
      await _flutterTts.setSpeechRate(0.5);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);

      _flutterTts.setCompletionHandler(() {
        if (mounted) {
          setState(() => _isSpeaking = false);
          // In voice mode, auto-start listening after AI finishes speaking
          if (_isVoiceMode && !_isLoading) {
            Future.delayed(const Duration(milliseconds: 300), () {
              if (_isVoiceMode && mounted && !_isSpeaking) {
                _startListening();
              }
            });
          }
        }
      });
    } catch (e) {
      debugPrint('Voice init error: $e');
    }
  }

  Future<void> _startListening() async {
    if (!_speechEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(localization.t('voice_unavailable')),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    await _speechToText.listen(
      onResult: (result) {
        if (mounted) {
          setState(() {
            _lastWords = result.recognizedWords;
          });
          if (result.finalResult && _lastWords.trim().isNotEmpty) {
            _inputController.text = _lastWords;
            if (_isVoiceMode) {
              // In voice mode, auto-send after speech recognition
              _sendMessage(_lastWords);
            }
          }
        }
      },
      listenOptions: SpeechListenOptions(
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        localeId: localization.speechLocale.replaceAll('-', '_'),
      ),

    );

    setState(() => _isListening = true);
  }

  Future<void> _stopListening() async {
    await _speechToText.stop();
    setState(() => _isListening = false);
  }

  Future<void> _speakText(String text) async {
    try {
      await _flutterTts.stop();
      setState(() => _isSpeaking = true);
      await _flutterTts.speak(text);
    } catch (e) {
      debugPrint('TTS error: $e');
      setState(() => _isSpeaking = false);
    }
  }

  void _toggleVoiceMode() {
    setState(() {
      _isVoiceMode = !_isVoiceMode;
      if (_isVoiceMode) {
        _startListening();
      } else {
        _stopListening();
      }
    });
  }

  Future<void> _sendMessage(String userText) async {
    final text = userText.trim();
    if (text.isEmpty || _isLoading) return;
    if (_apiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localization.t('chat_unavailable'))),
      );
      return;
    }

    setState(() {
      _messages.add(_ChatMessage(text: text, isUser: true));
      _isLoading = true;
    });
    _inputController.clear();
    _scrollToBottom();
    _rippleController.forward(from: 0);

    try {
      final messages = <Map<String, String>>[
        {"role": "system", "content": localization.currentLanguage == 'si' ? '${_moodConfig.personality} Reply in natural Sinhala using Sinhala script.' : _moodConfig.personality},
      ];

      for (final msg in _messages) {
        if (msg.text == _moodConfig.greeting && !msg.isUser) continue;
        messages.add({
          "role": msg.isUser ? "user" : "assistant",
          "content": msg.text,
        });
      }

      final response = await http.post(
        Uri.parse('https://openrouter.ai/api/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
          'HTTP-Referer': 'https://smiley-toothy.app',
          'X-Title': 'Smiley Toothy',
        },
        body: jsonEncode({
          'model': _model,
          'messages': messages,
          'max_tokens': 250,
          'temperature': 0.8,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data is! Map || data['choices'] is! List || data['choices'].isEmpty) {
          _handleError(localization.t('chat_response'));
          return;
        }

        final choice = data['choices'][0];
        if (choice is! Map || choice['message'] is! Map) {
          _handleError(localization.t('chat_choice'));
          return;
        }

        final replyText = choice['message']['content'] ?? localization.t('chat_unknown');

        if (mounted) {
          setState(() {
            _messages.add(_ChatMessage(text: replyText, isUser: false));
            _isLoading = false;
          });
          _scrollToBottom();
          _slideInController.forward(from: 0);
          if (_mood == ToothMood.happy) {
            _confettiController.forward(from: 0);
          }
          // Speak the AI response
          _speakText(replyText);
        }

        _tryCreateScheduleFromMessage(text);
      } else {
        debugPrint('Chat request failed (${response.statusCode})');

        _handleError(localization.format('chat_api', {'code': response.statusCode}));
      }
    } on SocketException catch (_) {
      _handleError(localization.t('chat_offline'));
    } on FormatException catch (_) {
      _handleError(localization.t('chat_format'));
    } catch (_) {
      _handleError(localization.t('chat_failed'));

    }
  }

  void _handleError(String msg) {
    if (mounted) {
      setState(() {
        _messages.add(
          _ChatMessage(
            text: localization.format('chat_retry', {'message': msg}),
            isUser: false,
          ),
        );
        _isLoading = false;
      });
    }
  }

  void _tryCreateScheduleFromMessage(String userMessage) {
    final time = chatBrushTime(userMessage);
    if (time == null) return;
    final schedule = ScheduleModel(
      title: 'Custom',
      time: time,
      durationMinutes: 2,
      isEnabled: true,
      dateKey: DateFormat('yyyy-MM-dd').format(DateTime.now()),
      isCompleted: false,
    );
    HivService.saveSchedule(schedule);
    if (mounted) {
      setState(() {
        _messages.add(_ChatMessage(
          text: localization.format('chat_scheduled', {'time': localization.time(time)}),
          isUser: false,
        ));
      });
    }

  }

  List<Map<String, String>> get _quickQuestions => [
    {'icon': '🦷', 'text': localization.t('ask_how')},
    {'icon': '⏱️', 'text': localization.t('ask_duration')},
    {'icon': '🪥', 'text': localization.t('ask_method')},
    {'icon': '🍎', 'text': localization.t('ask_food')},
    {'icon': '🍬', 'text': localization.t('ask_avoid')},
    {'icon': '💧', 'text': localization.t('ask_water')},
    {'icon': '🌙', 'text': localization.t('ask_night')},
    {'icon': '😬', 'text': localization.t('ask_decay')},
  ];

  @override
  Widget build(BuildContext context) {
    final config = _moodConfig;
    final screenSize = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: config.bgColor,
      body: Stack(
        children: [
          // ── Animated Wave Background ──
          AnimatedBuilder(
            animation: _waveController,
            builder: (_, __) {
              return CustomPaint(
                painter: _WavePainter(
                  waveOffset: _waveOffset.value,
                  color: config.accentColor.withValues(alpha: 0.07),
                ),
                size: Size.infinite,
              );
            },
          ),

          // ── Floating Particles ──
          AnimatedBuilder(
            animation: _floatController,
            builder: (_, __) {
              return IgnorePointer(
                child: Stack(
                  children: List.generate(8, (i) {
                    return Positioned(
                      left: screenSize.width * (0.05 + (i * 0.12)),
                      top:
                          120 +
                          (_floatOffset.value * (i % 2 == 0 ? 1 : -1)) +
                          (i * 40.0),
                      child: Opacity(
                        opacity: 0.12,
                        child: Text(
                          ['✨', '🦷', '💫', '⭐', '🌟', '💎'][i % 6],
                          style: const TextStyle(fontSize: 22),
                        ),
                      ),
                    );
                  }),
                ),
              );
            },
          ),

          // ── Confetti Animation ──
          if (_confettiController.isAnimating)
            AnimatedBuilder(
              animation: _confettiController,
              builder: (_, __) {
                return IgnorePointer(
                  child: Stack(
                    children: _confettiParticles.map((p) {
                      final progress =
                          (_confettiController.value - p.delay).clamp(
                            0.0,
                            1.0,
                          );
                      if (progress <= 0) return const SizedBox.shrink();
                      return Positioned(
                        left: p.startX + (p.endX - p.startX) * progress,
                        top: p.startY + p.endY * progress,
                        child: Transform.rotate(
                          angle: p.rotation * progress,
                          child: Container(
                            width: p.size,
                            height: p.size,
                            decoration: BoxDecoration(
                              color: p.color,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                );
              },
            ),

          // ── Main Content ──
          Column(
            children: [
              // ── Animated Header ──
              SlideTransition(
                position: _headerSlide,
                child: _buildHeader(config),
              ),

              // ── Quick Questions ──
              if (_messages.length <= 1)
                FadeTransition(
                  opacity: _slideInController,
                  child: _buildQuickQuestions(config),
                ),

              if (_messages.length <= 1) const SizedBox(height: 8),

              // ── Chat Messages ──
              Expanded(
                child: AnimatedBuilder(
                  animation: _slideInController,
                  builder: (_, __) {
                    return ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      itemCount: _messages.length + (_isLoading ? 1 : 0),
                      itemBuilder: (_, i) {
                        if (i == _messages.length) {
                          return _TypingIndicator(
                            color: config.accentColor,
                            rotateAngle: _rotateAngle,
                          );
                        }
                        return SlideTransition(
                          position: _slideInOffset,
                          child: _ChatBubble(
                            message: _messages[i],
                            color: config.accentColor,
                            toothImage: config.image,
                            toothEmoji: config.emoji,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),

              // ── Input Bar ──
              _buildInputBar(config),
            ],
          ),
        ],
      ),
    );
  }

  // ── Header ──
  Widget _buildHeader(_MoodConfig config) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [config.color, config.accentColor],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
        boxShadow: [
          BoxShadow(
            color: config.color.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ── Top bar: back button + title + badge ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  // Back button
                  Material(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => Navigator.of(context).pop(),
                      child: const Padding(
                        padding: EdgeInsets.all(10),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Title & status
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              config.emoji,
                              style: const TextStyle(fontSize: 18),
                            ),
                            const SizedBox(width: 6),
                            Flexible(child: Text(
                              config.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.3,
                              ),
                            )),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: Color(0xFF69FF47),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Flexible(child: Text(
                              localization.t('online'),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            )),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Mood badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      config.moodBadge,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // ── Animated Tooth Avatar ──
            AnimatedBuilder(
              animation: _rippleController,
              builder: (_, __) {
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    // Ripple ring
                    Container(
                      width: 110 + (40 * _rippleScale.value),
                      height: 110 + (40 * _rippleScale.value),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(
                            alpha: 0.25 * (1 - _rippleScale.value / 2),
                          ),
                          width: 2,
                        ),
                      ),
                    ),
                    // Pulse → Breathe → Glow + Tooth
                    AnimatedBuilder(
                      animation: _pulseController,
                      builder: (_, __) {
                        return Transform.scale(
                          scale: _pulseScale.value,
                          child: AnimatedBuilder(
                            animation: _breatheController,
                            builder: (_, __) {
                              return Transform.scale(
                                scale: _breatheScale.value,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // Glow
                                    AnimatedBuilder(
                                      animation: _glowController,
                                      builder: (_, __) {
                                        return Container(
                                          width: 90,
                                          height: 90,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.white.withValues(
                                                  alpha: _glowOpacity.value,
                                                ),
                                                blurRadius: 28,
                                                spreadRadius: 8,
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                    // Tooth image with bob & shake
                                    AnimatedBuilder(
                                      animation: Listenable.merge([
                                        _toothBobController,
                                        _shakeController,
                                      ]),
                                      builder: (_, __) {
                                        return Transform.translate(
                                          offset: Offset(
                                            _shakeController.isAnimating
                                                ? sin(_shakeOffset.value) * 3
                                                : 0,
                                            _toothBob.value +
                                                (_floatController.isAnimating
                                                    ? sin(_floatOffset.value) *
                                                        2
                                                    : 0),
                                          ),
                                          child: AnimatedBuilder(
                                            animation: _sparkleController,
                                            builder: (_, __) {
                                              return Stack(
                                                alignment: Alignment.center,
                                                children: [
                                                  if (_mood == ToothMood.happy)
                                                    Positioned(
                                                      left: -18,
                                                      top: -18,
                                                      child: Transform.rotate(
                                                        angle:
                                                            _sparkleRotate
                                                                .value,
                                                        child: const Text(
                                                          '✨',
                                                          style: TextStyle(
                                                            fontSize: 22,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  Container(
                                                    width: 90,
                                                    height: 90,
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      color: Colors.white
                                                          .withValues(
                                                            alpha: 0.18,
                                                          ),
                                                    ),
                                                    child: ClipOval(
                                                      child: Image.asset(
                                                        config.image,
                                                        width: 80,
                                                        height: 80,
                                                        fit: BoxFit.contain,
                                                      ),
                                                    ),
                                                  ),
                                                  if (_mood == ToothMood.happy)
                                                    Positioned(
                                                      right: -18,
                                                      bottom: -18,
                                                      child: Transform.rotate(
                                                        angle:
                                                            -_sparkleRotate
                                                                .value,
                                                        child: const Text(
                                                          '⭐',
                                                          style: TextStyle(
                                                            fontSize: 18,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              );
                                            },
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 12),

            // ── Mood Label ──
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                config.moodLabel,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.95),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            const SizedBox(height: 18),
          ],
        ),
      ),
    );
  }

  // ── Quick Questions ──
  Widget _buildQuickQuestions(_MoodConfig config) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 18, top: 14, bottom: 8),
          child: Row(
            children: [
              Icon(
                Icons.lightbulb_outline_rounded,
                color: config.accentColor,
                size: 15,
              ),
              const SizedBox(width: 5),
              Text(
                localization.t('quick_questions'),
                style: TextStyle(
                  color: config.color,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _quickQuestions.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final q = _quickQuestions[i];
              return GestureDetector(
                onTap: () => _sendMessage(q['text']!),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: config.accentColor.withValues(alpha: 0.45),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: config.accentColor.withValues(alpha: 0.08),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    '${q['icon']} ${q['text']}',
                    style: TextStyle(
                      color: config.color,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ── Input Bar ──
  Widget _buildInputBar(_MoodConfig config) {
    final sw = MediaQuery.of(context).size.width;

    // Voice-to-voice mode - big microphone button
    if (_isVoiceMode) {
      return Container(
        margin: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Voice mode status
            Container(
              padding: EdgeInsets.symmetric(horizontal: sw * 0.04, vertical: 8),
              decoration: BoxDecoration(
                color: _isListening
                    ? Colors.red.withValues(alpha: 0.1)
                    : _isSpeaking
                        ? config.accentColor.withValues(alpha: 0.1)
                        : Colors.grey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: _isListening
                        ? AlwaysStoppedAnimation(1.0)
                        : const AlwaysStoppedAnimation(0.0),
                    builder: (context, child) {
                      return Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _isListening
                              ? Colors.red
                              : _isSpeaking
                                  ? config.accentColor
                                  : Colors.grey,
                          shape: BoxShape.circle,
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _isListening
                        ? localization.t('listening')
                        : _isSpeaking
                            ? localization.format('speaking', {'name': config.name})
                            : localization.t('voice_start'),
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16),
            // Big microphone button
            GestureDetector(
              onTap: _isListening ? _stopListening : _startListening,
              child: AnimatedBuilder(
                animation: _isListening
                    ? AlwaysStoppedAnimation(1.0)
                    : const AlwaysStoppedAnimation(0.0),
                builder: (context, child) {
                  return Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: _isListening
                            ? [Colors.red, Colors.red.shade700]
                            : [config.color, config.accentColor],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (_isListening ? Colors.red : config.accentColor)
                              .withValues(alpha: _isListening ? 0.6 : 0.4),
                          blurRadius: _isListening ? 25 : 15,
                          spreadRadius: _isListening ? 5 : 3,
                        ),
                      ],
                    ),
                    child: Icon(
                      _isListening ? Icons.mic : Icons.mic_none,
                      color: Colors.white,
                      size: 36,
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 12),
            // Toggle voice mode button
            GestureDetector(
              onTap: _toggleVoiceMode,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.keyboard,
                      color: Colors.grey.shade600,
                      size: 18,
                    ),
                    SizedBox(width: 6),
                    Text(
                      localization.t('typing_mode'),
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Text input mode
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 500),
      builder: (_, double value, __) {
        return Transform.translate(
          offset: Offset(0, 50 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: Container(
              margin: const EdgeInsets.fromLTRB(14, 8, 14, 24),
              padding: const EdgeInsets.only(
                left: 18,
                right: 8,
                top: 6,
                bottom: 6,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: config.color.withValues(alpha: 0.12),
                    blurRadius: 18,
                    offset: const Offset(0, 4),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
                border: Border.all(
                  color: config.accentColor.withValues(alpha: 0.2),
                  width: 1.2,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _inputController,
                          decoration: InputDecoration(
                            hintText: localization.format('ask_anything', {'name': config.name}),
                            hintStyle: TextStyle(
                              color: Colors.grey.shade400,
                              fontSize: 14,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 8,
                            ),
                          ),
                          textCapitalization: TextCapitalization.sentences,
                          onSubmitted: _sendMessage,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      // Voice button
                      GestureDetector(
                        onTap: _isListening ? _stopListening : _startListening,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: _isListening
                                ? Colors.red.withValues(alpha: 0.8)
                                : Colors.grey.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                            boxShadow: _isListening
                                ? [
                                    BoxShadow(
                                      color: Colors.red.withValues(alpha: 0.5),
                                      blurRadius: 10,
                                      spreadRadius: 2,
                                    ),
                                  ]
                                : [],
                          ),
                          child: AnimatedBuilder(
                            animation: _isListening
                                ? AlwaysStoppedAnimation(1.0)
                                : const AlwaysStoppedAnimation(0.0),
                            builder: (context, child) {
                              return Icon(
                                _isListening ? Icons.mic : Icons.mic_none,
                                color: _isListening ? Colors.white : Colors.grey.shade600,
                                size: 20,
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      // Send button
                      GestureDetector(
                        onTap: _isLoading ? null : () => _sendMessage(_inputController.text),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            gradient: _isLoading
                                ? null
                                : LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [config.color, config.accentColor],
                                  ),
                            color: _isLoading ? Colors.grey.shade300 : null,
                            shape: BoxShape.circle,
                            boxShadow: _isLoading
                                ? []
                                : [
                                    BoxShadow(
                                      color: config.accentColor.withValues(
                                        alpha: 0.4,
                                      ),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                          ),
                          child: AnimatedBuilder(
                            animation: _rotateController,
                            builder: (_, __) {
                              if (_isLoading) {
                                return Transform.rotate(
                                  angle: _rotateAngle.value,
                                  child: const Icon(
                                    Icons.hourglass_top_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                );
                              }
                              return const Icon(
                                Icons.send_rounded,
                                color: Colors.white,
                                size: 20,
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  // Voice mode toggle
                  GestureDetector(
                    onTap: _toggleVoiceMode,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.mic,
                            color: Colors.grey.shade600,
                            size: 16,
                          ),
                          SizedBox(width: 6),
                          Text(
                            localization.t('voice_mode'),
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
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
      },
    );
  }
}

// ── Animated Wave Background Painter ──
class _WavePainter extends CustomPainter {
  final double waveOffset;
  final Color color;

  _WavePainter({required this.waveOffset, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path();

    path.moveTo(0, size.height * 0.7);
    for (double x = 0; x <= size.width; x += 20) {
      final y =
          size.height * 0.7 + sin(x * 0.02 + waveOffset * 2 * 3.14) * 15;
      path.lineTo(x, y);
    }
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ── Chat Bubble ──
class _ChatBubble extends StatelessWidget {
  final _ChatMessage message;
  final Color color;
  final String toothImage;
  final String toothEmoji;

  const _ChatBubble({
    required this.message,
    required this.color,
    required this.toothImage,
    required this.toothEmoji,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            TweenAnimationBuilder(
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 300),
              builder: (_, double value, __) {
                return Transform.scale(
                  scale: value,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: ClipOval(
                      child: Image.asset(toothImage, fit: BoxFit.cover),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: TweenAnimationBuilder(
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutCubic,
              builder: (_, double value, __) {
                return Transform.scale(
                  scale: value,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isUser ? color : Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(20),
                        topRight: const Radius.circular(20),
                        bottomLeft: Radius.circular(isUser ? 20 : 4),
                        bottomRight: Radius.circular(isUser ? 4 : 20),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      message.text,
                      style: TextStyle(
                        color: isUser ? Colors.white : Colors.black87,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (isUser) const SizedBox(width: 8),
        ],
      ),
    );
  }
}

// ── Animated Typing Indicator ──
class _TypingIndicator extends StatefulWidget {
  final Color color;
  final Animation<double> rotateAngle;
  const _TypingIndicator({required this.color, required this.rotateAngle});

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 6,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                return AnimatedBuilder(
                  animation: _ctrl,
                  builder: (_, __) {
                    final t = (_ctrl.value * 3 - i).clamp(0.0, 1.0);
                    final offset = t < 0.5 ? -5 * t * 2 : -5 * (1 - t) * 2;
                    return Transform.translate(
                      offset: Offset(0, offset),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: widget.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                    );
                  },
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Data Classes ──
class _ChatMessage {
  final String text;
  final bool isUser;
  _ChatMessage({required this.text, required this.isUser});
}

class _MoodConfig {
  final String image;
  final String name;
  final String emoji;
  final Color color;
  final Color accentColor;
  final Color bgColor;
  final String moodLabel;
  final String moodBadge;
  final String greeting;
  final String personality;

  _MoodConfig({
    required this.image,
    required this.name,
    required this.emoji,
    required this.color,
    required this.accentColor,
    required this.bgColor,
    required this.moodLabel,
    required this.moodBadge,
    required this.greeting,
    required this.personality,
  });
}

class _ConfettiParticle {
  final Color color;
  final double startX;
  final double endX;
  final double startY;
  final double endY;
  final double size;
  final double rotation;
  final double delay;

  _ConfettiParticle({
    required this.color,
    required this.startX,
    required this.endX,
    required this.startY,
    required this.endY,
    required this.size,
    required this.rotation,
    required this.delay,
  });
}
