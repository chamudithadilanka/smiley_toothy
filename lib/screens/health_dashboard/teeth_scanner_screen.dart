import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/custom_widgets/animate_on_open.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';

class TeethScannerScreen extends StatefulWidget {
  const TeethScannerScreen({super.key});

  @override
  State<TeethScannerScreen> createState() => _TeethScannerScreenState();
}

class _TeethScannerScreenState extends State<TeethScannerScreen>
    with TickerProviderStateMixin {
  File? _imageFile;
  bool _isAnalyzing = false;
  bool _analysisComplete = false;
  Map<String, dynamic>? _analysisResult;

  late AnimationController _scanController;
  late Animation<double> _scanAnimation;

  @override
  void initState() {
    super.initState();
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    _scanAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _scanController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _scanController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        setState(() {
          _imageFile = File(pickedFile.path);
          _analysisComplete = false;
          _analysisResult = null;
        });
        _startAnalysis();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error picking image: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _startAnalysis() async {
    setState(() => _isAnalyzing = true);
    _scanController.repeat();

    // Simulate AI analysis (in real app, this would call a ML model)
    await Future.delayed(const Duration(seconds: 3));

    _scanController.stop();

    if (!mounted) return;

    // Generate mock analysis result based on random factors
    final random = DateTime.now().millisecond % 100;
    setState(() {
      _isAnalyzing = false;
      _analysisComplete = true;
      _analysisResult = _generateAnalysisResult(random);
    });
  }

  Map<String, dynamic> _generateAnalysisResult(int seed) {
    // Simulate different health conditions
    final overallHealth = (60 + (seed % 40)).toDouble();
    final gumHealth = (50 + ((seed + 10) % 50)).toDouble();
    final toothAlignment = (55 + ((seed + 20) % 45)).toDouble();
    final plaqueLevel = (20 + (seed % 60)).toDouble();

    List<String> issues = [];
    List<String> suggestions = [];

    if (plaqueLevel > 50) {
      issues.add('Moderate plaque buildup detected');
      suggestions.add('Brush for 2 minutes, twice daily');
    }
    if (gumHealth < 60) {
      issues.add('Gums may need attention');
      suggestions.add('Massage gums gently while brushing');
    }
    if (toothAlignment < 70) {
      issues.add('Minor alignment irregularities');
      suggestions.add('Consider consulting an orthodontist');
    }

    if (issues.isEmpty) {
      issues.add('No major issues detected');
      suggestions.add('Continue your excellent oral hygiene routine');
    }

    suggestions.add('Schedule a dental checkup every 6 months');

    return {
      'overall_health': overallHealth,
      'gum_health': gumHealth,
      'tooth_alignment': toothAlignment,
      'plaque_level': plaqueLevel,
      'issues': issues,
      'suggestions': suggestions,
      'risk_level': overallHealth >= 70 ? 'low' : overallHealth >= 50 ? 'medium' : 'high',
    };
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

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
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: sw * 0.05,
              vertical: sh * 0.02,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                _buildHeader(sw, sh),
                SizedBox(height: sh * 0.03),

                // Camera Preview / Image
                _buildImageArea(sw, sh),
                SizedBox(height: sh * 0.03),

                // Action Buttons
                if (!_analysisComplete) _buildActionButtons(sw, sh),

                // Analysis Results
                if (_analysisComplete && _analysisResult != null)
                  _buildAnalysisResults(sw, sh),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(double sw, double sh) {
    return AnimateOnOpen(
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: EdgeInsets.all(sw * 0.02),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.arrow_back_rounded,
                color: Colors.white,
                size: sw * 0.06,
              ),
            ),
          ),
          SizedBox(width: sw * 0.04),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  localization.t('ai_teeth_scanner'),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: sw * 0.06,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  localization.t('scan_teeth_desc'),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: sw * 0.035,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageArea(double sw, double sh) {
    return AnimateOnOpen(
      delay: const Duration(milliseconds: 200),
      child: Column(
        children: [
          // Teeth guide instruction
          if (_imageFile == null && !_analysisComplete)
            Container(
              margin: EdgeInsets.only(bottom: sh * 0.015),
              padding: EdgeInsets.symmetric(
                horizontal: sw * 0.04,
                vertical: sh * 0.012,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: kMainLoadingIndicatorYellowdark.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: kMainLoadingIndicatorYellowdark,
                    size: sw * 0.045,
                  ),
                  SizedBox(width: sw * 0.03),
                  Expanded(
                    child: Text(
                      'Photograph your front teeth (upper & lower) for AI analysis',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: sw * 0.03,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Image container
          Container(
            width: double.infinity,
            height: sh * 0.35,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _isAnalyzing
                    ? kMainLoadingIndicatorYellowdark
                    : Colors.white.withValues(alpha: 0.2),
                width: _isAnalyzing ? 3 : 1.5,
              ),
            ),
            child: _imageFile != null
                ? Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.file(
                          _imageFile!,
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      // Front teeth guide overlay
                      if (!_isAnalyzing && !_analysisComplete)
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: CustomPaint(
                              painter: _TeethGuidePainter(),
                            ),
                          ),
                        ),
                      if (_isAnalyzing)
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AnimatedBuilder(
                                  animation: _scanAnimation,
                                  builder: (context, child) {
                                    return Transform.rotate(
                                      angle: _scanAnimation.value * 2 * 3.14159,
                                      child: Icon(
                                        Icons.sync,
                                        color: kMainLoadingIndicatorYellowdark,
                                        size: sw * 0.12,
                                      ),
                                    );
                                  },
                                ),
                                SizedBox(height: sh * 0.02),
                                Text(
                                  localization.t('analyzing'),
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: sw * 0.04,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: sh * 0.01),
                                Text(
                                  localization.t('ai_examining'),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    fontSize: sw * 0.03,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  )
                : _buildCameraGuide(sw, sh),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraGuide(double sw, double sh) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Teeth icon with guide
        Container(
          width: sw * 0.35,
          height: sh * 0.15,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
              width: 1.5,
              strokeAlign: BorderSide.strokeAlignInside,
            ),
          ),
          child: CustomPaint(
            painter: _TeethGuidePainter(),
          ),
        ),
        SizedBox(height: sh * 0.015),
        Text(
          'Position front teeth in frame',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: sw * 0.035,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: sh * 0.005),
        Text(
          'Show upper and lower teeth together',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.4),
            fontSize: sw * 0.028,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(double sw, double sh) {
    return AnimateOnOpen(
      delay: const Duration(milliseconds: 400),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => _pickImage(ImageSource.camera),
              child: Container(
                padding: EdgeInsets.symmetric(vertical: sh * 0.018),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      kMainLoadingIndicatorYellowdark,
                      kMainLoadingIndicatorYellowdark.withValues(alpha: 0.8),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: kMainLoadingIndicatorYellowdark.withValues(alpha: 0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.camera_alt, color: Colors.black, size: sw * 0.05),
                    SizedBox(width: sw * 0.02),
                    Text(
                      localization.t('camera'),
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                        fontSize: sw * 0.04,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(width: sw * 0.03),
          Expanded(
            child: GestureDetector(
              onTap: () => _pickImage(ImageSource.gallery),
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
                    Icon(Icons.photo_library, color: Colors.white, size: sw * 0.05),
                    SizedBox(width: sw * 0.02),
                    Text(
                      localization.t('gallery'),
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: sw * 0.04,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalysisResults(double sw, double sh) {
    final result = _analysisResult!;
    final riskLevel = result['risk_level'] as String;
    final riskColor = riskLevel == 'low'
        ? Colors.green
        : riskLevel == 'medium'
            ? Colors.orange
            : Colors.red;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Overall Score
        AnimateOnOpen(
          delay: Duration.zero,
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(sw * 0.05),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  riskColor.withValues(alpha: 0.3),
                  riskColor.withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: riskColor, width: 2),
            ),
            child: Column(
              children: [
                Text(
                  '${(result['overall_health'] as double).toInt()}%',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: sw * 0.12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  localization.t('overall_dental_health'),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: sw * 0.04,
                  ),
                ),
                SizedBox(height: sh * 0.01),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: sw * 0.04,
                    vertical: sh * 0.008,
                  ),
                  decoration: BoxDecoration(
                    color: riskColor.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Risk: ${riskLevel.toUpperCase()}',
                    style: TextStyle(
                      color: riskColor,
                      fontWeight: FontWeight.bold,
                      fontSize: sw * 0.035,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: sh * 0.03),

        // Detailed Scores
        _buildDetailScore(sw, 'Gum Health', result['gum_health'] as double),
        _buildDetailScore(sw, 'Tooth Alignment', result['tooth_alignment'] as double),
        _buildDetailScore(sw, 'Plaque Level', 100 - (result['plaque_level'] as double)),
        SizedBox(height: sh * 0.03),

        // Issues
        if ((result['issues'] as List).isNotEmpty) ...[
          Text(
            localization.t('issues_detected'),
            style: TextStyle(
              color: Colors.white,
              fontSize: sw * 0.045,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: sh * 0.015),
          ...(result['issues'] as List<String>).map((issue) => Container(
            margin: EdgeInsets.only(bottom: sw * 0.02),
            padding: EdgeInsets.all(sw * 0.035),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange, size: sw * 0.05),
                SizedBox(width: sw * 0.03),
                Expanded(
                  child: Text(
                    issue,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: sw * 0.035,
                    ),
                  ),
                ),
              ],
            ),
          )),
        ],

        // Suggestions
        if ((result['suggestions'] as List).isNotEmpty) ...[
          SizedBox(height: sh * 0.02),
          Text(
            localization.t('suggestions'),
            style: TextStyle(
              color: Colors.white,
              fontSize: sw * 0.045,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: sh * 0.015),
          ...(result['suggestions'] as List<String>).map((s) => Container(
            margin: EdgeInsets.only(bottom: sw * 0.02),
            padding: EdgeInsets.all(sw * 0.035),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle_outline, color: Colors.green, size: sw * 0.05),
                SizedBox(width: sw * 0.03),
                Expanded(
                  child: Text(
                    s,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: sw * 0.035,
                    ),
                  ),
                ),
              ],
            ),
          )),
        ],

        // Scan Again
        SizedBox(height: sh * 0.03),
        GestureDetector(
          onTap: () {
            setState(() {
              _imageFile = null;
              _analysisComplete = false;
              _analysisResult = null;
            });
          },
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: sh * 0.018),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: Text(
              localization.t('scan_again'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: sw * 0.04,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailScore(double sw, String label, double score) {
    final color = score >= 70 ? Colors.green : score >= 50 ? Colors.orange : Colors.red;

    return Padding(
      padding: EdgeInsets.only(bottom: sw * 0.03),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: sw * 0.035,
                ),
              ),
              Text(
                '${score.toInt()}%',
                style: TextStyle(
                  color: color,
                  fontSize: sw * 0.035,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: sw * 0.015),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: score / 100,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom painter that draws a front teeth outline guide
class _TeethGuidePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final centerX = size.width / 2;
    final centerY = size.height / 2;

    // Draw upper teeth row (arc shape)
    final upperPath = Path();
    upperPath.moveTo(centerX - size.width * 0.3, centerY - size.height * 0.1);
    upperPath.quadraticBezierTo(
      centerX,
      centerY - size.height * 0.3,
      centerX + size.width * 0.3,
      centerY - size.height * 0.1,
    );
    canvas.drawPath(upperPath, paint);

    // Draw lower teeth row (inverted arc)
    final lowerPath = Path();
    lowerPath.moveTo(centerX - size.width * 0.3, centerY + size.height * 0.1);
    lowerPath.quadraticBezierTo(
      centerX,
      centerY + size.height * 0.3,
      centerX + size.width * 0.3,
      centerY + size.height * 0.1,
    );
    canvas.drawPath(lowerPath, paint);

    // Draw center line (teeth meeting point)
    final centerPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(centerX - size.width * 0.25, centerY),
      Offset(centerX + size.width * 0.25, centerY),
      centerPaint,
    );

    // Draw individual teeth indicators
    final teethPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Upper teeth (6 front teeth)
    for (int i = 0; i < 6; i++) {
      final x = centerX - size.width * 0.2 + (i * size.width * 0.08);
      final topY = centerY - size.height * 0.15 - (i == 2 || i == 3 ? size.height * 0.05 : 0);

      canvas.drawRect(
        Rect.fromLTWH(x, topY, size.width * 0.06, size.height * 0.08),
        teethPaint,
      );
    }

    // Lower teeth (6 front teeth)
    for (int i = 0; i < 6; i++) {
      final x = centerX - size.width * 0.2 + (i * size.width * 0.08);
      final topY = centerY + size.height * 0.05 + (i == 2 || i == 3 ? size.height * 0.02 : 0);

      canvas.drawRect(
        Rect.fromLTWH(x, topY, size.width * 0.06, size.height * 0.08),
        teethPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
