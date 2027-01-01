import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../custom_widgets/privacy_notice.dart';
import '../../custom_widgets/routine_page.dart';
import '../../l10n/localization_service.dart';
import '../../l10n/translations.dart';
import '../../service/hive_service.dart';
import '../catch_up_screen/onboarding_guide_screen.dart';
import '../tooth_care/care_sound.dart';
import 'floating_toothy_setting.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _saving = false;

  Future<void> _confirmErase() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialog) => AlertDialog(
            scrollable: true,
            title: Text(dialog.tr('erase_local')),
            content: Text(dialog.tr('erase_confirm')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: Text(dialog.tr('cancel')),
              ),
              FilledButton(
                key: const ValueKey('confirm-erase'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xffb42338),
                ),
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(dialog.tr('delete')),
              ),
            ],
          ),
    );
    if (!mounted || confirmed != true || _saving) return;
    setState(() => _saving = true);
    try {
      const privacy = MethodChannel('smiley/privacy');
      if (await privacy.invokeMethod<bool>('clearLocalData') == true) return;
    } on PlatformException {
      // Device policy may prevent clearing storage.
    } on MissingPluginException {
      // An older Android host may still be running after a hot reload.
    }
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.tr('erase_failed'))));
  }

  Future<void> _save(Future<void> Function() write) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await write();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('save_failed'))));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _chooseLanguage(RoutinePalette palette) async {
    final code = await showRoutineSheet<String>(
      context: context,
      palette: palette,
      title: context.tr('select_language'),
      leading: palette.avatar(48),
      builder: (_) => _LanguageSheet(palette),
    );
    if (mounted && code != null) {
      await _save(() => localization.setLanguage(code));
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = RoutinePalette();
    final accent = palette.accent;
    final minutes = HivService.defaultBrushMinutes;
    final name = HivService.getUser()?.fullName.trim() ?? '';
    const title = TextStyle(
      color: routineInk,
      fontSize: 15,
      fontWeight: FontWeight.w700,
    );
    const line = Divider(
      height: 1,
      indent: 70,
      endIndent: 18,
      color: Color(0xffedf0f6),
    );
    Widget toggle(
      String key,
      IconData icon,
      Color color,
      bool enabled,
      Future<void> Function(bool) change,
    ) => SwitchListTile.adaptive(
      key: ValueKey(key),
      secondary: RoutineIcon(icon, color),
      activeTrackColor: accent,
      title: Text(context.tr(key), style: title),
      contentPadding: const EdgeInsets.fromLTRB(16, 5, 10, 5),
      value: enabled,
      onChanged: _saving ? null : (v) => _save(() => change(!v)),
    );
    return RoutinePage(
      palette: palette,
      title: context.tr('settings'),
      summary: Row(
        children: [
          palette.avatar(64),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? context.tr('app_name') : name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                Text(
                  localization.format('pet_level', {
                    'n': palette.rewards.stage.index + 1,
                  }),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      children: [
        RoutinePanel(
          child: ListTile(
            key: const ValueKey('settings-language'),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 5,
            ),
            leading: RoutineIcon(Icons.translate_rounded, accent),
            title: Text(context.tr('language'), style: title),
            subtitle: Text(
              AppTranslations.getLanguageName(localization.currentLanguage),
            ),
            trailing: Icon(Icons.expand_more_rounded, color: accent),
            onTap: _saving ? null : () => _chooseLanguage(palette),
          ),
        ),
        const SizedBox(height: 16),
        RoutinePanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const RoutineIcon(
                          Icons.timer_rounded,
                          Color(0xff008377),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            context.tr('timer_default'),
                            style: title,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      localization.format('timer_default_hint', {
                        'date': localization.date(
                          HivService.nextUnscheduledDay(DateTime.now()),
                          'd MMM',
                        ),
                      }),
                      style: const TextStyle(
                        color: routineMuted,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final n in <int?>[null, 2, 3, 4, 5])
                          ChoiceChip(
                            key: ValueKey('timer-${n ?? 'auto'}'),
                            selected: n == minutes,
                            selectedColor: accent,
                            showCheckmark: false,
                            backgroundColor: palette.paper,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                            side: BorderSide.none,
                            labelStyle: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: n == minutes ? Colors.white : accent,
                            ),
                            label: Text(
                              n == null ? context.tr('timer_auto') : '$n',
                            ),
                            onSelected:
                                _saving
                                    ? null
                                    : (_) => _save(
                                      () =>
                                          HivService.setDefaultBrushMinutes(n),
                                    ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              line,
              toggle(
                'guide_voice',
                Icons.record_voice_over_rounded,
                const Color(0xff7554c2),
                !HivService.guideMuted,
                HivService.setGuideMuted,
              ),
              line,
              toggle(
                'care_sounds',
                Icons.music_note_rounded,
                const Color(0xffce5b2e),
                !CareSound.muted,
                HivService.setCareMuted,
              ),
            ],
          ),
        ),
        FloatingToothySetting(accent: accent),
        const SizedBox(height: 16),
        RoutinePanel(
          child: Column(
            children: [
              ListTile(
                leading: RoutineIcon(Icons.auto_stories_rounded, accent),
                title: Text(context.tr('intro'), style: title),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap:
                    () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const OnboardingGuideScreen(),
                      ),
                    ),
              ),
              line,
              ExpansionTile(
                shape: const Border(),
                collapsedShape: const Border(),
                leading: const RoutineIcon(
                  Icons.shield_outlined,
                  Color(0xff008377),
                ),
                title: Text(context.tr('privacy'), style: title),
                childrenPadding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
                children: [
                  DefaultTextStyle.merge(
                    style: const TextStyle(color: routineMuted, height: 1.55),
                    child: const PrivacyNotice(),
                  ),
                ],
              ),
              if (!kIsWeb &&
                  defaultTargetPlatform == TargetPlatform.android) ...[
                line,
                ListTile(
                  key: const ValueKey('erase-local-data'),
                  leading: const RoutineIcon(
                    Icons.delete_outline_rounded,
                    Color(0xffb42338),
                  ),
                  title: Text(
                    context.tr('erase_local'),
                    style: title.copyWith(color: const Color(0xffb42338)),
                  ),
                  onTap: _saving ? null : _confirmErase,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _LanguageSheet extends StatelessWidget {
  const _LanguageSheet(this.palette);

  final RoutinePalette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
      child: Column(
        children: [
          for (final code in AppTranslations.supportedLanguages)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: _option(context, code),
            ),
        ],
      ),
    );
  }

  Widget _option(BuildContext context, String code) {
    final selected = code == localization.currentLanguage;
    final accent = palette.accent;
    final glyph = switch (code) {
      'en' => 'Aa',
      'si' => 'අ',
      'ta' => 'அ',
      _ => code.toUpperCase(),
    };
    return Semantics(
      key: ValueKey('language-$code'),
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        color: selected ? palette.paper : Colors.white,
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: selected ? accent : const Color(0xffe2e7f1),
            width: selected ? 1.6 : 1,
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            if (ModalRoute.isCurrentOf(context) == true) {
              Navigator.pop(context, code);
            }
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 11, 16, 11),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    alignment: Alignment.center,
                    height: 40,
                    width: 40,
                    decoration: BoxDecoration(
                      gradient: selected ? palette.gradient : null,
                      color: selected ? null : palette.paper,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        glyph,
                        style: TextStyle(
                          color: selected ? Colors.white : accent,
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    AppTranslations.getLanguageName(code),
                    style: TextStyle(
                      color: selected ? accent : routineInk,
                      fontSize: 16,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected ? accent : const Color(0xffa5b1c7),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
