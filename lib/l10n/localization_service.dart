import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:smiley_toothy/l10n/translations.dart';

class LocalizationService extends ChangeNotifier {
  static const String _languageKey = 'app_language';
  static Box get _settings => Hive.box('settingsBox');

  static final LocalizationService _instance = LocalizationService._internal();
  factory LocalizationService() => _instance;
  LocalizationService._internal();

  String _currentLanguage = 'en';
  String get currentLanguage => _currentLanguage;

  void init() {
    _currentLanguage = _settings.get(_languageKey, defaultValue: 'en') as String;
  }

  void setLanguage(String languageCode) {
    _currentLanguage = languageCode;
    _settings.put(_languageKey, languageCode);
    notifyListeners();
  }

  String t(String key) {
    return AppTranslations.translate(key, _currentLanguage);
  }

  /// Get text style with proper font for current language
  TextStyle textStyle({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    switch (_currentLanguage) {
      case 'si':
        return GoogleFonts.notoSansSinhala(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
          letterSpacing: letterSpacing,
        );
      case 'ta':
        return GoogleFonts.notoSansTamil(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
          letterSpacing: letterSpacing,
        );
      default:
        return GoogleFonts.poppins(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
          letterSpacing: letterSpacing,
        );
    }
  }
}

// Global instance
final localization = LocalizationService();

// Extension for easy access in widgets
extension LocalizationExtension on BuildContext {
  String tr(String key) => localization.t(key);
}
