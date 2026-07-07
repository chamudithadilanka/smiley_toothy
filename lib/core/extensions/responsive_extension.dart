import 'package:flutter/material.dart';

/// Extension for responsive sizing based on screen width
extension ResponsiveSizing on BuildContext {
  double get screenWidth => MediaQuery.of(this).size.width;
  double get screenHeight => MediaQuery.of(this).size.height;
  double get statusBarHeight => MediaQuery.of(this).padding.top;
  bool get isTablet => screenWidth > 600;

  /// Get responsive value based on screen width
  double responsive(double mobile, double tablet) {
    return isTablet ? tablet : mobile;
  }

  /// Get percentage of screen width
  double widthPercent(double percent) => screenWidth * (percent / 100);

  /// Get percentage of screen height
  double heightPercent(double percent) => screenHeight * (percent / 100);
}

/// Extension for common padding/margin values
extension SpacingExtension on num {
  SizedBox get verticalSpace => SizedBox(height: toDouble());
  SizedBox get horizontalSpace => SizedBox(width: toDouble());
}

/// Extension for color opacity
extension ColorExtension on Color {
  Color withOpacity(double opacity) => withValues(alpha: opacity);
}
