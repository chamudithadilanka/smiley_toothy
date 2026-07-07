import 'package:flutter/material.dart';
import 'dart:math';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/screens/nav_bar_with_main_screen/main_screen.dart';
import 'package:smiley_toothy/custom_widgets/premium_page_route.dart';
import '../../../service/hive_service.dart';
import '../../register_screen/register_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // Main animations
  late AnimationController _scaleController;
  late AnimationController _slideController;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;

  // Second image animations
  bool showSecondImage = false;
  late AnimationController _secImageSlideController;
  late Animation<Offset> _secImageSlideAnimation;

  // Final slide animation
  late AnimationController _finalSlideController;
  late Animation<Offset> _finalSlideAnimation;

  // New animations for enhanced effects
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;
  late AnimationController _rotationController;
  late Animation<double> _rotationAnimation;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _textController;
  late Animation<double> _textOpacity;

  List<_Particle> particles = [];
  final Random random = Random();

  Route _createSlideRoute(Widget page) {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 900),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final scaleAnimation = Tween<double>(begin: 0.7, end: 1.0).animate(
          CurvedAnimation(
            parent: animation,
            curve: Curves.elasticOut,
          ),
        );

        final fadeAnimation = Tween<double>(
          begin: 0.0,
          end: 1.0,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeIn));

        return FadeTransition(
          opacity: fadeAnimation,
          child: ScaleTransition(scale: scaleAnimation, child: child),
        );
      },
    );
  }

  void _generateParticles() {
    particles = List.generate(15, (_) {
      return _Particle(
        x: random.nextDouble() * 200 - 100,
        y: random.nextDouble() * 200 - 100,
        size: random.nextDouble() * 8 + 4,
        duration: Duration(milliseconds: random.nextInt(2000) + 1500),
        delay: Duration(milliseconds: random.nextInt(500)),
      );
    });
  }

  @override
  void initState() {
    super.initState();
    _generateParticles();

    // Scale animation for first image
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _scaleAnimation = Tween<double>(begin: 1.5, end: 2.5).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.bounceOut),
    );

    // Slide animation
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _slideAnimation = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(0.6, 0.0),
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.linear));

    // Second image slide
    _secImageSlideController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );

    _secImageSlideAnimation = Tween<Offset>(
      begin: const Offset(1.0, 0.0),
      end: const Offset(0.5, 0.0),
    ).animate(
      CurvedAnimation(
        parent: _secImageSlideController,
        curve: Curves.easeInOut,
      ),
    );

    // Final slide
    _finalSlideController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _finalSlideAnimation = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(-1.0, 0.0),
    ).animate(
      CurvedAnimation(parent: _finalSlideController, curve: Curves.easeInOut),
    );

    // Glow animation
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _glowAnimation = Tween<double>(begin: 0.3, end: 0.8).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );

    // Rotation animation
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    _rotationAnimation = Tween<double>(begin: 0, end: 2 * pi).animate(
      CurvedAnimation(parent: _rotationController, curve: Curves.linear),
    );

    // Pulse animation
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Text animation
    _textController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _textOpacity = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeInOut),
    );

    // Start sequence
    _scaleController.forward().then((_) {
      setState(() => showSecondImage = true);

      _secImageSlideController.forward().then((_) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            Navigator.pushReplacement(
              context,
              _createSlideRoute(
                HivService.isRegistered()
                    ? const MainScreenWithNavBar()
                    : const RegisterScreen(),
              ),
            );
          }
        });
      });
    });
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _slideController.dispose();
    _secImageSlideController.dispose();
    _finalSlideController.dispose();
    _glowController.dispose();
    _rotationController.dispose();
    _pulseController.dispose();
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        height: screenHeight,
        width: screenWidth,
        decoration: BoxDecoration(
          gradient: RadialGradient(
            colors: [
              kMainBackgroundBlueNormal.withOpacity(1.0),
              kMainBackgroundBlueDark,
              kMainBackgroundBlueDark,
            ],
            center: Alignment.center,
            radius: 0.90,
          ),
        ),
        child: Stack(
          children: [
            // Animated particles background
            ..._buildParticles(),

            // Main content
            Center(
              child: SlideTransition(
                position: _finalSlideAnimation,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // First image with glow and rotation
                    _buildFirstImage(screenWidth),

                    // Second image with animations
                    if (showSecondImage)
                      _buildSecondImage(screenWidth),
                  ],
                ),
              ),
            ),

            // Loading text at bottom
            Positioned(
              bottom: screenHeight * 0.1,
              left: 0,
              right: 0,
              child: _buildLoadingText(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFirstImage(double screenWidth) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Glow effect
        AnimatedBuilder(
          animation: _glowAnimation,
          builder: (context, child) {
            return Container(
              width: screenWidth * 0.35,
              height: screenWidth * 0.35,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: kMainLoadingIndicatorYellowdark
                        .withOpacity(_glowAnimation.value),
                    blurRadius: 30,
                    spreadRadius: 10,
                  ),
                ],
              ),
            );
          },
        ),

        // Rotating ring
        AnimatedBuilder(
          animation: _rotationAnimation,
          builder: (context, child) {
            return Transform.rotate(
              angle: _rotationAnimation.value,
              child: Container(
                width: screenWidth * 0.32,
                height: screenWidth * 0.32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: kMainLoadingIndicatorYellowdark.withOpacity(0.3),
                    width: 2,
                  ),
                ),
              ),
            );
          },
        ),

        // Main image with scale and pulse
        ScaleTransition(
          scale: _scaleAnimation,
          child: AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _pulseAnimation.value,
                child: child,
              );
            },
            child: Image.asset(
              'assets/image/splash_screen_image.png',
              width: screenWidth * 0.3,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSecondImage(double screenWidth) {
    return SlideTransition(
      position: _secImageSlideAnimation,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Glow for second image
          AnimatedBuilder(
            animation: _glowAnimation,
            builder: (context, child) {
              return Container(
                width: screenWidth * 0.25,
                height: screenWidth * 0.25,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.greenAccent
                          .withOpacity(_glowAnimation.value * 0.6),
                      blurRadius: 25,
                      spreadRadius: 8,
                    ),
                  ],
                ),
              );
            },
          ),

          // Second image
          Padding(
            padding: const EdgeInsets.only(left: 10.0),
            child: AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _pulseAnimation.value,
                  child: child,
                );
              },
              child: Image.asset(
                'assets/image/splash_screen_teeth.png',
                width: screenWidth * 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingText() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _textOpacity,
          builder: (context, child) {
            return Opacity(
              opacity: _textOpacity.value,
              child: child,
            );
          },
          child: Text(
            'Loading Your Smile...',
            style: TextStyle(
              color: kMainLoadingIndicatorYellowdark,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildAnimatedDots(),
      ],
    );
  }

  Widget _buildAnimatedDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        3,
        (index) => AnimatedBuilder(
          animation: _textController,
          builder: (context, child) {
            final delay = index * 0.3;
            final progress = (_textController.value - delay) % 1.0;
            final opacity = (progress < 0.5 ? progress * 2 : (1 - progress) * 2)
                .clamp(0.0, 1.0);

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Opacity(
                opacity: opacity,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: kMainLoadingIndicatorYellowdark,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildParticles() {
    return particles.asMap().entries.map((entry) {
      int index = entry.key;
      _Particle particle = entry.value;

      return Positioned(
        left: MediaQuery.of(context).size.width / 2 + particle.x,
        top: MediaQuery.of(context).size.height / 2 + particle.y,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: particle.duration,
          builder: (context, value, child) {
            return Opacity(
              opacity: 1 - value,
              child: Transform.translate(
                offset: Offset(
                  particle.x * value,
                  particle.y * value,
                ),
                child: child,
              ),
            );
          },
          child: Container(
            width: particle.size,
            height: particle.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kMainLoadingIndicatorYellowdark.withOpacity(0.6),
            ),
          ),
        ),
      );
    }).toList();
  }
}

class _Particle {
  final double x;
  final double y;
  final double size;
  final Duration duration;
  final Duration delay;

  _Particle({
    required this.x,
    required this.y,
    required this.size,
    required this.duration,
    required this.delay,
  });
}
