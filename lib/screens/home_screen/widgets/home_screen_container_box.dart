import 'package:flutter/material.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/core/constants/app_constants.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';

class HomeScreenContainerBoxRight extends StatefulWidget {
  const HomeScreenContainerBoxRight({super.key});

  @override
  State<HomeScreenContainerBoxRight> createState() =>
      _HomeScreenContainerBoxRightState();
}

class _HomeScreenContainerBoxRightState
    extends State<HomeScreenContainerBoxRight> {
  // ── Get days remaining ──
  int get _daysRemaining => HivService.brushDaysRemaining();
  bool get _isExpired => HivService.isBrushExpired();
  bool get _hasStarted => HivService.getBrushStartDate() != null;

  // ── Progress 0.0 → 1.0 (fills as days pass) ──
  double get _progress {
    if (!_hasStarted) return 0.0;
    final used = 90 - _daysRemaining;
    return (used / 90).clamp(0.0, 1.0);
  }

  // ── Color based on days left ──
  Color get _progressColor {
    if (_daysRemaining > 30) return Colors.greenAccent.shade400;
    if (_daysRemaining > 10) return Colors.orangeAccent;
    return Colors.redAccent;
  }

  void _onStartNewBrush() {
    showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(localization.t('brush_prompt')),
            content: Text(
              _hasStarted
                  ? localization.t('brush_reset')
                  : localization.t('brush_begin'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(localization.t('cancel')),
              ),
              ElevatedButton(
                onPressed: () {
                  HivService.startNewBrush();
                  Navigator.pop(context);
                  setState(() {});
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  localization.t('yes_start'),
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final sw = size.width;
    final sh = size.height;

    return Container(
      width: sw * 0.430,
      // height: sh * 0.120,
      decoration: BoxDecoration(
        border: Border.all(
          // Red border when expired
          color: _isExpired ? Colors.redAccent : kMainLoadingWhitContainerColor,
          width: _isExpired ? 2.5 : 3,
        ),
        borderRadius: BorderRadius.circular(10),
        color: kMainLoadingWhitContainerColor.withValues(alpha: 0.1),
        boxShadow: [
          BoxShadow(
            color:
                _isExpired
                    ? Colors.red.withValues(alpha: 0.3)
                    : kMainLoadingWhitContainerColor.withValues(alpha: 0.15),
            blurRadius: 25,
            spreadRadius: 5,
            offset: const Offset(1, 1),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(sw * 0.02),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Title ──
            Text(
              _isExpired ? localization.t('replace_now') : localization.t('expires'),
              style: TextStyle(
                color:
                    _isExpired
                        ? Colors.redAccent
                        : kMainLoadingWhitContainerColor,
                fontWeight: FontWeight.w600,
                fontSize: sw * 0.030,
              ),
            ),

            // ── Content row ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Days display OR start button ──
                      if (!_hasStarted)
                        // Not started yet — show start button
                        GestureDetector(
                          onTap: _onStartNewBrush,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.greenAccent.shade400,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              localization.t('plus_start'),
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: sw * 0.030,
                              ),
                            ),
                          ),
                        )
                      else if (_isExpired)
                        // Expired — show get new brush button
                        GestureDetector(
                          onTap: _onStartNewBrush,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.redAccent,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              localization.t('get_new'),
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: sw * 0.028,
                              ),
                            ),
                          ),
                        )
                      else
                        // Active — show days remaining
                        RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: '$_daysRemaining',
                                style: TextStyle(
                                  color: _progressColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: sw * 0.066,
                                ),
                              ),
                              TextSpan(
                                text: localization.t('day_suffix'),
                                style: TextStyle(
                                  color: kMainLoadingWhitContainerColor
                                      .withValues(alpha: 0.8),
                                  fontSize: sw * 0.035,
                                ),
                              ),
                            ],
                          ),
                        ),

                      const SizedBox(height: 4),

                      // ── Progress bar ──
                      if (_hasStarted)
                        SizedBox(
                          height: 6,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: _progress,
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.2,
                              ),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                _progressColor,
                              ),
                            ),
                          ),
                        ),

                      // ── "New Brush" tap hint when active ──
                      if (_hasStarted && !_isExpired) ...[const SizedBox(height: 4),
                        GestureDetector(
                          onTap: _onStartNewBrush,
                          child: Text(
                            localization.t('tap_replace'),
                            style: TextStyle(
                              color: kMainLoadingWhitContainerColor.withValues(
                                alpha: 0.5,
                              ),
                              fontSize: sw * 0.022,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // ── Brush image ──
                GestureDetector(
                  onTap: () => AppUtils.playSound(AppConstants.soundSuccess),
                  child: Image.asset(
                    "assets/image/brush.png",
                    width: sw * 0.18,
                    height: sh * 0.06,
                    fit: BoxFit.contain,
                    color:
                        _isExpired
                            ? Colors.redAccent.withValues(alpha: 0.7)
                            : null,
                  ),
                ),
              ],
            ),
            SizedBox(height: sh * 0.0001),
          ],
        ),
      ),
    );
  }
}
