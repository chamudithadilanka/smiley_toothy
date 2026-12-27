import 'package:flutter/material.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';

class CustomButtonRegister extends StatefulWidget {
  final VoidCallback onPress;
  final String? label;
  final bool isLoading;
  final Color foreground;

  const CustomButtonRegister({
    super.key,
    required this.onPress,
    this.label,
    this.isLoading = false,
    this.foreground = const Color(0xFF0038A8),
  });

  @override
  State<CustomButtonRegister> createState() => _CustomButtonRegisterState();
}

class _CustomButtonRegisterState extends State<CustomButtonRegister>
    with SingleTickerProviderStateMixin {
  late AnimationController _pressController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
      lowerBound: 0.0,
      upperBound: 1.0,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _pressController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return GestureDetector(
      onTapDown: widget.isLoading ? null : (_) => _pressController.forward(),
      onTapUp: widget.isLoading ? null : (_) => _pressController.reverse(),
      onTapCancel: () => _pressController.reverse(),
      onTap: widget.isLoading ? null : widget.onPress,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(scale: _scaleAnimation.value, child: child);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          constraints: BoxConstraints(
            minHeight: (screenHeight * .065).clamp(52, 64),
          ),
          decoration: BoxDecoration(
            gradient:
                widget.isLoading
                    ? LinearGradient(
                      colors: [
                        kMainLoadingIndicatorYellowdark.withValues(alpha: 0.6),
                        kMianLoadingIndicatorYellowNormal.withValues(
                          alpha: 0.6,
                        ),
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    )
                    : LinearGradient(
                      colors: [
                        kMainLoadingIndicatorYellowdark,
                        kMianLoadingIndicatorYellowNormal,
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: kMainLoadingIndicatorYellowdark.withValues(
                  alpha: widget.isLoading ? 0.15 : 0.3,
                ),
                blurRadius: widget.isLoading ? 6 : 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              disabledBackgroundColor: Colors.transparent,
              disabledForegroundColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: widget.isLoading ? null : widget.onPress,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.3),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              child:
                  widget.isLoading
                      ? SizedBox(
                        key: const ValueKey('loading'),
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            widget.foreground.withValues(alpha: 0.8),
                          ),
                        ),
                      )
                      : Text(
                        widget.label ?? localization.t('get_started'),
                        key: const ValueKey('label'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          color: widget.foreground,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
            ),
          ),
        ),
      ),
    );
  }
}
