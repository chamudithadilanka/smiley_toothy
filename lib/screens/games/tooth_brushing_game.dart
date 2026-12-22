import 'package:flutter/material.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/core/utils/dialog_theme.dart' as custom_dialog;

class ToothBrushingGame extends StatefulWidget {
  const ToothBrushingGame({super.key});

  @override
  State<ToothBrushingGame> createState() => _ToothBrushingGameState();
}

class _ToothBrushingGameState extends State<ToothBrushingGame>
    with TickerProviderStateMixin {
  late AnimationController _brushController;
  late AnimationController _scoreController;
  int score = 0;
  int brushStrokes = 0;
  int targetStrokes = 50;
  bool gameComplete = false;
  String message = 'Brush the tooth! Tap and drag';

  @override
  void initState() {
    super.initState();
    _brushController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _scoreController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _brushController.dispose();
    _scoreController.dispose();
    super.dispose();
  }

  void _onBrush() {
    if (gameComplete) return;

    brushStrokes++;
    score += 10;

    _brushController.forward().then((_) {
      _brushController.reverse();
    });

    AppUtils.playSound('assets/sounds/click.mp3');

    if (brushStrokes >= targetStrokes) {
      _completeGame();
    }

    setState(() {});
  }

  void _completeGame() {
    gameComplete = true;
    message = '🎉 Excellent! You won!';
    _scoreController.forward();
    AppUtils.playSound('assets/sounds/success.mp3');
    
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        custom_dialog.DialogTheme.showSuccessDialog(
          context: context,
          title: '🎉 Congratulations!',
          message: 'You completed the brushing game with a score of $score!\n\nGreat job keeping your teeth clean!',
          onDismiss: () {
            Navigator.pop(context);
          },
        );
      }
    });
  }

  void _resetGame() {
    setState(() {
      brushStrokes = 0;
      score = 0;
      gameComplete = false;
      message = 'Brush the tooth! Tap and drag';
    });
    _brushController.reset();
    _scoreController.reset();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final sw = size.width;
    final sh = size.height;
    final progress = (brushStrokes / targetStrokes).clamp(0.0, 1.0);

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: RadialGradient(
            colors: [
              kMainBackgroundBlueNormal,
              kMainBackgroundBlueDark,
              kMainBackgroundBlueDark,
            ],
            radius: 1.2,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: EdgeInsets.all(sw * 0.05),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Icon(
                        Icons.arrow_back,
                        color: kMainLoadingWhitContainerColor,
                        size: sw * 0.08,
                      ),
                    ),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '7-Day Streak Reward!',
                          style: TextStyle(
                            color: kMainLoadingWhitContainerColor,
                            fontSize: sw * 0.06,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: sw * 0.08),
                  ],
                ),
              ),

              // Score Display
              Container(
                margin: EdgeInsets.symmetric(horizontal: sw * 0.05),
                padding: EdgeInsets.all(sw * 0.04),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        Text(
                          'Score',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: sw * 0.04,
                          ),
                        ),
                        SizedBox(height: sw * 0.02),
                        Text(
                          '$score',
                          style: TextStyle(
                            color: kMainLoadingIndicatorYellowdark,
                            fontSize: sw * 0.08,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        Text(
                          'Strokes',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: sw * 0.04,
                          ),
                        ),
                        SizedBox(height: sw * 0.02),
                        Text(
                          '$brushStrokes/$targetStrokes',
                          style: TextStyle(
                            color: kMainLoadingIndicatorYellowdark,
                            fontSize: sw * 0.08,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              SizedBox(height: sh * 0.04),

              // Progress Bar
              Padding(
                padding: EdgeInsets.symmetric(horizontal: sw * 0.05),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Progress',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: sw * 0.04,
                      ),
                    ),
                    SizedBox(height: sw * 0.02),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: sw * 0.04,
                        backgroundColor: Colors.white.withValues(alpha: 0.1),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          kMainLoadingIndicatorYellowdark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: sh * 0.06),

              // Game Area
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Tooth with brush animation
                      GestureDetector(
                        onTap: _onBrush,
                        child: ScaleTransition(
                          scale: Tween<double>(begin: 1.0, end: 0.95).animate(
                            CurvedAnimation(
                              parent: _brushController,
                              curve: Curves.easeInOut,
                            ),
                          ),
                          child: Container(
                            width: sw * 0.5,
                            height: sw * 0.5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: gameComplete
                                  ? kMainLoadingIndicatorYellowdark
                                      .withValues(alpha: 0.3)
                                  : Colors.white.withValues(alpha: 0.15),
                              border: Border.all(
                                color: gameComplete
                                    ? kMainLoadingIndicatorYellowdark
                                    : Colors.white.withValues(alpha: 0.3),
                                width: 3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: gameComplete
                                      ? kMainLoadingIndicatorYellowdark
                                          .withValues(alpha: 0.3)
                                      : Colors.white.withValues(alpha: 0.1),
                                  blurRadius: 20,
                                  spreadRadius: 5,
                                ),
                              ],
                            ),
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    gameComplete ? '✨' : '🦷',
                                    style: TextStyle(
                                      fontSize: sw * 0.2,
                                    ),
                                  ),
                                  SizedBox(height: sw * 0.02),
                                  if (!gameComplete)
                                    Text(
                                      'Tap to Brush',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: sw * 0.04,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: sh * 0.04),

                      // Message
                      Text(
                        message,
                        style: TextStyle(
                          color: gameComplete
                              ? kMainLoadingIndicatorYellowdark
                              : Colors.white,
                          fontSize: sw * 0.05,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Buttons
              Padding(
                padding: EdgeInsets.all(sw * 0.05),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: sw * 0.08,
                          vertical: sh * 0.015,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          'Exit',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: sw * 0.04,
                          ),
                        ),
                      ),
                    ),
                    if (gameComplete)
                      GestureDetector(
                        onTap: _resetGame,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: sw * 0.08,
                            vertical: sh * 0.015,
                          ),
                          decoration: BoxDecoration(
                            color: kMainLoadingIndicatorYellowdark
                                .withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: kMainLoadingIndicatorYellowdark,
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            'Play Again',
                            style: TextStyle(
                              color: kMainLoadingIndicatorYellowdark,
                              fontWeight: FontWeight.w600,
                              fontSize: sw * 0.04,
                            ),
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
    );
  }
}
