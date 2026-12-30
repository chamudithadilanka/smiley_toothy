import 'package:flutter/material.dart';
import '../l10n/localization_service.dart';
import '../l10n/translations.dart';

class LanguageMenu extends StatelessWidget {
  const LanguageMenu({super.key, this.alignment = Alignment.centerRight});
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: PopupMenuButton<String>(
        tooltip: context.tr('select_language'),
        initialValue: localization.currentLanguage,
        onSelected: (code) async {
          try {
            await localization.setLanguage(code);
          } catch (_) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.tr('save_failed'))),
              );
            }
          }
        },
        itemBuilder:
            (_) => [
              for (final code in AppTranslations.supportedLanguages)
                PopupMenuItem(
                  value: code,
                  child: Text(AppTranslations.getLanguageName(code)),
                ),
            ],
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.language_rounded, size: 20, color: Colors.white),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  AppTranslations.getLanguageName(localization.currentLanguage),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Icon(Icons.arrow_drop_down_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
