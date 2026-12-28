/// App-wide constants for configuration and magic numbers
class AppConstants {
  // App Info
  static const String appName = 'Smiley Toothy';
  static const String appVersion = 'v1.0.0';
  static const String releaseDate = 'January 2024';
  static const String appDescription =
      'Track your toothbrush replacement schedule and maintain optimal oral hygiene';

  // Toothbrush
  static const int brushReplacementDays = 90;
  static const int warningDaysThreshold = 30;
  static const int criticalDaysThreshold = 10;

  // Animations
  static const Duration animationDuration = Duration(milliseconds: 300);
  static const Duration shortAnimationDuration = Duration(milliseconds: 150);
  static const Duration longAnimationDuration = Duration(milliseconds: 500);

  // Spacing
  static const double spacingXSmall = 4.0;
  static const double spacingSmall = 8.0;
  static const double spacingMedium = 16.0;
  static const double spacingLarge = 24.0;
  static const double spacingXLarge = 32.0;

  // Border Radius
  static const double radiusSmall = 8.0;
  static const double radiusMedium = 12.0;
  static const double radiusLarge = 20.0;
  static const double radiusXLarge = 40.0;

  // Responsive Multipliers
  static const double avatarSizeMultiplier = 0.14;
  static const double iconSizeMultiplier = 0.08;
  static const double titleFontMultiplier = 0.045;
  static const double subtitleFontMultiplier = 0.040;

  // Support Info
  static const String supportEmail = 'support@smileytoothy.com';
  static const String website = 'www.smileytoothy.com';

  // Sound Assets
  static const String soundSuccess = 'assets/sounds/success.mp3';
  static const String soundError = 'assets/sounds/error.mp3';
  static const String soundClick = 'assets/sounds/click.mp3';
  static const String soundNotification = 'assets/sounds/notification.mp3';
  static const String soundCompleted = 'assets/sounds/completed.mp3';
  static const String soundCompletedSchedule = 'assets/sounds/completed_schedule.mp3';
  static const String soundStepDone = 'assets/sounds/quick-ting.mp3';
  static const String soundMissed = 'assets/sounds/missed.mp3';
  static const String soundHappy = 'assets/sounds/care_giggle.wav';
  static const String soundSad = 'assets/sounds/care_sigh.wav';
  static const String soundCrash = 'assets/sounds/crash.mp3';
  static const String soundLovely = 'assets/sounds/lovely.mp3';

  // Delays for staggered animations
  static const Duration delayZero = Duration.zero;
  static const Duration delay100 = Duration(milliseconds: 100);
  static const Duration delay150 = Duration(milliseconds: 150);
  static const Duration delay200 = Duration(milliseconds: 200);
  static const Duration delay250 = Duration(milliseconds: 250);
  static const Duration delay300 = Duration(milliseconds: 300);
  static const Duration delay350 = Duration(milliseconds: 350);
  static const Duration delay400 = Duration(milliseconds: 400);
  static const Duration delay450 = Duration(milliseconds: 450);
  static const Duration delay500 = Duration(milliseconds: 500);
  static const Duration delay550 = Duration(milliseconds: 550);
  static const Duration delay600 = Duration(milliseconds: 600);
  static const Duration delay650 = Duration(milliseconds: 650);
  static const Duration delay700 = Duration(milliseconds: 700);
}
