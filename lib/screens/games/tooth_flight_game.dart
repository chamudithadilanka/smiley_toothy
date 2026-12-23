import 'package:flutter/material.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'dart:math';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';

class ToothFlightGame extends StatefulWidget {
  const ToothFlightGame({super.key});

  @override
  State<ToothFlightGame> createState() => _ToothFlightGameState();
}

class DirtySpot {
  late Offset position;
  double size = 20;
  bool cleaned = false;

  DirtySpot(Offset pos) {
    position = pos;
  }

  bool isHitBy(Offset tapPos) {
    return (position - tapPos).distance < size;
  }
}

class ToothWidget {
  int id;
  List<DirtySpot> dirtySpots = [];
  int cleanPercentage = 0;
  bool isComplete = false;

  ToothWidget(this.id) {
    _generateDirtySpots();
  }

  void _generateDirtySpots() {
    dirtySpots.clear();
    final random = Random();
    final spotCount = random.nextInt(3) + 4; // 4-6 dirty spots per tooth

    for (int i = 0; i < spotCount; i++) {
      dirtySpots.add(
        DirtySpot(
          Offset(
            random.nextDouble() * 80 + 10,
            random.nextDouble() * 100 + 10,
          ),
        ),
      );
    }
  }

  void updateCleanPercentage() {
    final cleanedCount = dirtySpots.where((s) => s.cleaned).length;
    cleanPercentage = ((cleanedCount / dirtySpots.length) * 100).toInt();
    isComplete = cleanPercentage >= 100;
  }
}

class _ToothFlightGameState extends State<ToothFlightGame>
    with TickerProviderStateMixin {
  late AnimationController _scoreController;
  
  List<ToothWidget> teeth = [];
  int score = 0;
  int teethCleaned = 0;
  int targetTeeth = 8;
  bool gameComplete = false;
  String message = localization.t('game_clean');
  int totalDirtySpots = 0;
  int totalCleanedSpots = 0;

  @override
  void initState() {
    super.initState();
    _scoreController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _initializeTeeth();
  }

  void _initializeTeeth() {
    teeth.clear();
    totalDirtySpots = 0;
    totalCleanedSpots = 0;
    teethCleaned = 0;
    score = 0;

    for (int i = 0; i < targetTeeth; i++) {
      final tooth = ToothWidget(i);
      teeth.add(tooth);
      totalDirtySpots += tooth.dirtySpots.length;
    }
  }

  void _onToothTap(int toothIndex, Offset tapPos) {
    if (gameComplete) return;

    final tooth = teeth[toothIndex];
    bool hitAnySpot = false;

    for (var spot in tooth.dirtySpots) {
      if (!spot.cleaned && spot.isHitBy(tapPos)) {
        spot.cleaned = true;
        hitAnySpot = true;
        totalCleanedSpots++;
        score += 10;
        AppUtils.playSound('assets/sounds/click.mp3');
        break;
      }
    }

    if (hitAnySpot) {
      tooth.updateCleanPercentage();

      if (tooth.isComplete) {
        teethCleaned++;
        AppUtils.playSound('assets/sounds/success.mp3');

        if (teethCleaned >= targetTeeth) {
          _completeGame();
        }
      }

      setState(() {});
    }
  }

  void _completeGame() {
    gameComplete = true;
    message = localization.t('champion');
    score += 200; // Bonus points
    _scoreController.forward();
    AppUtils.playSound('assets/sounds/success.mp3');
  }

  void _resetGame() {
    setState(() {
      gameComplete = false;
      message = localization.t('game_clean');
    });
    _scoreController.reset();
    _initializeTeeth();
  }

  @override
  void dispose() {
    _scoreController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final sw = size.width;
    final sh = size.height;
    final progress = totalDirtySpots > 0 
        ? (totalCleanedSpots / totalDirtySpots).clamp(0.0, 1.0)
        : 0.0;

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
                          localization.t('cleaner'),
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
                          localization.t('score'),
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
                          localization.t('teeth'),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: sw * 0.04,
                          ),
                        ),
                        SizedBox(height: sw * 0.02),
                        Text(
                          '$teethCleaned/$targetTeeth',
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

              SizedBox(height: sh * 0.02),

              // Progress Bar
              Padding(
                padding: EdgeInsets.symmetric(horizontal: sw * 0.05),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      localization.t('overall_progress'),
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

              SizedBox(height: sh * 0.03),

              // Teeth Grid
              Expanded(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: sw * 0.05),
                    child: Column(
                      children: [
                        // Top Row (Upper Teeth)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: List.generate(4, (index) {
                            return _buildToothDisplay(
                              size,
                              teeth[index],
                              index,
                            );
                          }),
                        ),
                        SizedBox(height: sh * 0.03),
                        // Bottom Row (Lower Teeth)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: List.generate(4, (index) {
                            return _buildToothDisplay(
                              size,
                              teeth[index + 4],
                              index + 4,
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              SizedBox(height: sh * 0.02),

              // Message
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: sw * 0.05),
                  child: Text(
                    message,
                    style: TextStyle(
                      color: kMainLoadingIndicatorYellowdark,
                      fontSize: sw * (gameComplete ? 0.05 : 0.04),
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

              SizedBox(height: sh * 0.02),

              // Buttons
              Padding(
                padding: EdgeInsets.all(sw * 0.05),
                child: Wrap(alignment: WrapAlignment.spaceEvenly, runSpacing: 8, spacing: 8,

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
                          localization.t('exit'),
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
                            localization.t('play_again'),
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

  Widget _buildToothDisplay(Size size, ToothWidget tooth, int toothIndex) {
    final sw = size.width;
    final toothWidth = sw * 0.18;
    final toothHeight = toothWidth * 1.4;

    return GestureDetector(
      onTapDown: (details) {
        _onToothTap(toothIndex, details.localPosition);
      },
      child: Container(
        width: toothWidth,
        height: toothHeight,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: tooth.isComplete
                ? kMainLoadingIndicatorYellowdark
                : Colors.white.withValues(alpha: 0.4),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: tooth.isComplete
                  ? kMainLoadingIndicatorYellowdark.withValues(alpha: 0.3)
                  : Colors.white.withValues(alpha: 0.1),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Stack(
          children: [
            // Tooth background
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.white.withValues(alpha: 0.15),
              ),
            ),
            // Dirty spots
            ...tooth.dirtySpots.map((spot) {
              if (spot.cleaned) return SizedBox.shrink();
              return Positioned(
                left: (toothWidth * spot.position.dx / 100),
                top: (toothHeight * spot.position.dy / 120),
                child: GestureDetector(
                  onTap: () => _onToothTap(toothIndex, spot.position),
                  child: Container(
                    width: spot.size,
                    height: spot.size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.brown.withValues(alpha: 0.8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.brown.withValues(alpha: 0.6),
                          blurRadius: 5,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        '🦠',
                        style: TextStyle(fontSize: spot.size * 0.8),
                      ),
                    ),
                  ),
                ),
              );
            }),
            // Tooth emoji and progress
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    tooth.isComplete ? '✨' : '🦷',
                    style: TextStyle(fontSize: toothWidth * 0.6),
                  ),
                  SizedBox(height: sw * 0.01),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: sw * 0.02,
                      vertical: sw * 0.005,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${tooth.cleanPercentage}%',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: sw * 0.03,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
