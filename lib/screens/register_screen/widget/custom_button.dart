import 'package:flutter/material.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';

class CustomButtonRegister extends StatelessWidget {
  final VoidCallback onPress;
  const CustomButtonRegister({super.key, required this.onPress});

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    return Container(
      height: screenHeight * 0.065,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            kMainLoadingIndicatorYellowdark,
            kMianLoadingIndicatorYellowNormal,
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16), // Match text field border radius
        boxShadow: [
          BoxShadow(
            color: kMainLoadingIndicatorYellowdark.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: onPress,
        child: const Text(
          "Get Started", // More active CTA than "Submit"
          style: TextStyle(
            fontSize: 18,
            color: Color(0xFF0038A8), // Deep blue text for contrast and theme consistency
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
      ),
    );
  }
}
