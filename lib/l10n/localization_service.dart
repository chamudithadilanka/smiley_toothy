import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:smiley_toothy/l10n/translations.dart';

class LocalizationService extends ChangeNotifier {
  static const String _languageKey = 'app_language';
  static Box get _settings => Hive.box('settingsBox');

  static final LocalizationService _instance = LocalizationService._internal();
  factory LocalizationService() => _instance;
  LocalizationService._internal() {
    // Also initialize dates for screens built outside the root MaterialApp.
    initializeDateFormatting();
  }

  String _currentLanguage = 'en';
  String get currentLanguage => _currentLanguage;

  void init() {
    final saved = _settings.get(_languageKey);
    _currentLanguage =
        saved is String && AppTranslations.supportedLanguages.contains(saved)
            ? saved
            : 'en';
  }

  Future<void> setLanguage(String languageCode) async {
    if (languageCode == _currentLanguage ||
        !AppTranslations.supportedLanguages.contains(languageCode)) {
      return;
    }
    final previous = _currentLanguage;
    _currentLanguage = languageCode;
    notifyListeners();
    try {
      await _settings.put(_languageKey, languageCode);
    } catch (_) {
      if (_currentLanguage == languageCode) {
        _currentLanguage = previous;
        notifyListeners();
      }
      rethrow;
    }
  }

  String t(String key) {
    return AppTranslations.translate(key, _currentLanguage);
  }

  String format(String key, Map<String, Object> values) =>
      t(key).replaceAllMapped(
        RegExp(r'\{(\w+)\}'),
        (match) => values[match[1]]?.toString() ?? match[0]!,
      );

  // Keep persisted schedule times independent of the display language.
  String time(String stored) {
    if (_currentLanguage == 'en') return stored;
    return stored.replaceAllMapped(
      RegExp(r'(\d{1,2}:\d\d)\s*(AM|PM)', caseSensitive: false),
      (match) {
        final am = match[2]!.toUpperCase() == 'AM';
        final period =
            _currentLanguage == 'si'
                ? (am ? 'පෙ.ව.' : 'ප.ව.')
                : (am ? 'மு.ப.' : 'பி.ப.');
        return '$period ${match[1]}';
      },
    );
  }

  String date(DateTime date, String pattern) =>
      DateFormat(pattern, _currentLanguage).format(date);

  String weekday(int sundayFirst, {bool compact = false}) {
    final names = switch (_currentLanguage) {
      'si' => const ['ඉරි', 'සඳු', 'අඟ', 'බදා', 'බ්‍රහ', 'සිකු', 'සෙන'],
      'ta' => const ['ஞா', 'தி', 'செ', 'பு', 'வி', 'வெ', 'ச'],
      _ =>
        compact
            ? const ['S', 'M', 'T', 'W', 'T', 'F', 'S']
            : const ['sun', 'mon', 'tue', 'wed', 'thur', 'fri', 'sat'],
    };
    return names[sundayFirst % 7];
  }

  String session(String title) => switch (title) {
    'Morning' => t('session_am'),
    'Night' => t('session_pm'),
    'Custom' => t('custom'),
    _ => title,
  };

  String get speechLocale => switch (_currentLanguage) {
    'si' => 'si-LK',
    'ta' => 'ta-IN',
    _ => 'en-US',
  };

  TextStyle textStyle({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamilyFallback: const [
        'Noto Sans Sinhala',
        'Iskoola Pota',
        'Noto Sans Tamil',
      ],
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }
}

// Global instance
final localization = LocalizationService();

// Extension for easy access in widgets
extension LocalizationExtension on BuildContext {
  String tr(String key) {
    Localizations.localeOf(this);
    return localization.t(key);
  }
}
