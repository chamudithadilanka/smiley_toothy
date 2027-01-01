import 'package:smiley_toothy/color_theme/profile_look.dart';
import 'package:smiley_toothy/color_theme/smile_palette.dart';
import 'package:smiley_toothy/service/tooth_rewards.dart';
import 'package:smiley_toothy/screens/shop/tooth_shop_screen.dart';
import 'package:smiley_toothy/custom_widgets/tooth_outfit.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smiley_toothy/l10n/translations.dart';
import 'package:smiley_toothy/models/user_model.dart';
import 'package:smiley_toothy/notifications/notifications.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/screens/register_screen/register_screen.dart';
import '../catch_up_screen/onboarding_guide_screen.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/animated_tooth.dart';
import 'package:smiley_toothy/screens/health_dashboard/health_dashboard_screen.dart';


part 'profile_header.dart';
part 'profile_editor.dart';

const _blue = Color(0xff155ee2);
const _ink = Color(0xff122e55);
const _muted = Color(0xff516985);
const _danger = Color(0xffbc2846);
const _teal = Color(0xff007a70);

Duration _motion(BuildContext context, int milliseconds) =>
    MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(milliseconds: milliseconds);

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with WidgetsBindingObserver {
  late final _changes = Listenable.merge([
    localization,
    HivService.profileChanges,
  ]);
  bool _busy = false;
  Timer? _nextDay;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _changes.addListener(_refresh);
    _scheduleRefresh();
  }

  void _scheduleRefresh() {
    _nextDay?.cancel();
    final start = HivService.getBrushStartDate();
    if (start == null || HivService.isBrushExpired()) return;
    // The shared tracker counts full 24-hour periods from the start time.
    final now = DateTime.now();
    final next = start.add(Duration(days: now.difference(start).inDays + 1));
    _nextDay = Timer(next.difference(now), _refresh);
  }

  void _refresh() {
    _scheduleRefresh();
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    _nextDay?.cancel();
    _changes.removeListener(_refresh);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _message(String key) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(localization.t(key))));
  }

  Future<void> _save(
    Future<void> Function() write, {
    bool logout = false,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await write();
    } catch (_) {
      if (mounted) _message('save_failed');
      return;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (mounted && logout) _register();
  }

  void _register() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
      (_) => false,
    );
  }

  Future<bool> _confirm({required bool logout}) async {
    final action = localization.t(logout ? 'logout' : 'new_brush');
    return await showDialog<bool>(
          context: context,
          builder:
              (ctx) => AlertDialog(
                scrollable: true,
                backgroundColor: Colors.white,
                title: Text(action),
                content: Text(
                  logout
                      ? "${localization.t('logout_confirm')}\n\n${localization.t('profile_logout_note')}"
                      : localization.t('new_brush_confirm'),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(localization.t('cancel')),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: logout ? _danger : _blue,
                    ),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(action),
                  ),
                ],
              ),
        ) ??
        false;
  }

  Future<void> _logout() async {
    if (await _confirm(logout: true) && mounted) {
      await _save(() async {
        await HivService.logout();
        await Notifications.stopBrushing();
      }, logout: true);
    }
  }

  Future<void> _startBrush() async {
    if (HivService.getBrushStartDate() != null &&
        !await _confirm(logout: false)) {
      return;
    }
    if (mounted) await _save(HivService.startNewBrush);
  }

  Future<void> _chooseAvatar() async {
    final index = await _sheet<int>(const _AvatarPicker());
    if (mounted && index != null && index != HivService.getAvatarIndex()) {
      await _save(() => HivService.saveAvatarIndex(index));
    }
  }

  Future<void> _edit(UserModel user) async {
    final saved = await _sheet<bool>(_ProfileEditor(user: user));
    if (mounted && saved == true) _message('profile_saved');
  }

  Future<T?> _sheet<T>(Widget child) => showModalBottomSheet<T>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    constraints: const BoxConstraints(maxWidth: 580),
    builder:
        (ctx) => SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              MediaQuery.viewInsetsOf(ctx).bottom + 24,
            ),
            child: PetStyle(
              hat: ToothRewards.read().hat,
              stage: ToothRewards.read().stage,
              child: child,
            ),
          ),
        ),
  );

  @override
  Widget build(BuildContext context) {
    final user = HivService.getUser();
    final t = localization.t;
    final rewards = ToothRewards.read();
    final panels = [
      if (user != null) ShopLink(look: ProfileLook.from(user.gender)),
      if (user != null) _Details(user: user, edit: () => _edit(user)),
      if (user != null) _Tracker(onPressed: _startBrush),
      if (user != null)
        _Panel(
          child: InkWell(
            onTap:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MyProgressScreen(look: ProfileLook.from(user.gender)),
                  ),
                ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const _Badge(Icons.insights_rounded, _teal),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Heading(t('my_progress')),
                        const SizedBox(height: 4),
                        Text(
                          t('progress_intro'),
                          style: const TextStyle(fontSize: 12, color: _muted),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: _muted),
                ],
              ),
            ),
          ),
        ),
      _Languages(
        onChanged: (lang) => _save(() => localization.setLanguage(lang)),
      ),
      _Panel(
        child: ListTile(
          key: const ValueKey('replay-guide'),
          leading: const _Badge(Icons.auto_stories_rounded, _blue),
          title: _Heading(t('intro')),
          trailing: const Icon(Icons.chevron_right_rounded, color: _muted),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const OnboardingGuideScreen()),
          ),
        ),
      ),
      if (user != null)
        TextButton.icon(
          style: TextButton.styleFrom(
            foregroundColor: _danger,
            backgroundColor: const Color(0xffffebf0),
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          onPressed: _logout,
          icon: const Icon(Icons.logout_rounded),
          label: Text(
            t('logout'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        )
      else
        FilledButton(onPressed: _register, child: Text(t('create_account'))),
    ];
    return Scaffold(
      backgroundColor: ProfileLook.from(user?.gender).paper,
      body: AbsorbPointer(
        absorbing: _busy,
        child: SingleChildScrollView(
          child: Column(
            children: [
              PetStyle(
                hat: rewards.hat,
                stage: rewards.stage,
                child: _Header(user: user, onAvatar: _chooseAvatar),
              ),
              SafeArea(
                top: false,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < panels.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: _Reveal(index: i, child: panels[i]),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Reveal extends StatelessWidget {
  const _Reveal({required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      child: child,
      builder: (context, value, child) {
        final delay = math.min(index * 0.08, 0.4);
        final t = Interval(
          delay,
          0.60 + delay,
          curve: Curves.easeOutCubic,
        ).transform(value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 22 * (1 - t)),
            child: child,
          ),
        );
      },
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shadowColor: const Color(0x25153a8a),
    elevation: 2,
    clipBehavior: Clip.antiAlias,
    borderRadius: BorderRadius.circular(22),
    child: child,
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: const TextStyle(
        color: _ink,
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _Badge extends StatelessWidget {
  const _Badge(this.icon, this.color);
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Icon(icon, size: 21, color: color),
  );
}

String _genderLabel(String value) => switch (value.toLowerCase()) {
  '' => localization.t('unspecified'),
  'male' || 'female' => localization.t(value.toLowerCase()),
  _ => value,
};

class _Details extends StatelessWidget {
  const _Details({required this.user, required this.edit});
  final UserModel user;
  final VoidCallback edit;

  @override
  Widget build(BuildContext context) {
    final t = localization.t;
    return _Panel(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 12, 18),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: _Heading(t('personal_information'))),
                IconButton(
                  tooltip: t('edit_profile'),
                  icon: const Icon(Icons.edit_outlined, color: _blue, size: 21),
                  onPressed: edit,
                ),
              ],
            ),
            const Divider(height: 1, color: Color(0xffe7effb)),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide =
                    constraints.maxWidth >=
                    MediaQuery.textScalerOf(context).scale(276);
                final width =
                    wide
                        ? (constraints.maxWidth - 12) / 2
                        : constraints.maxWidth;
                Widget field(
                  IconData icon,
                  Color color,
                  String key,
                  String value,
                ) => SizedBox(
                  width: width,
                  child: Row(
                    children: [
                      _Badge(icon, color),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t(key),
                              style: const TextStyle(
                                fontSize: 12,
                                color: _muted,
                              ),
                            ),
                            Text(
                              value,
                              style: const TextStyle(
                                fontSize: 14,
                                color: _ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
                return Wrap(
                  spacing: 12,
                  runSpacing: 16,
                  children: [
                    field(Icons.person_rounded, _blue, 'first_name', user.name),
                    field(
                      Icons.person_outline_rounded,
                      const Color(0xff7754c8),
                      'last_name',
                      user.lastName.isEmpty ? '—' : user.lastName,
                    ),
                    field(
                      Icons.cake_rounded,
                      const Color(0xffcc487e),
                      'age',
                      '${user.age}',
                    ),
                    field(
                      Icons.wc_rounded,
                      _teal,
                      'gender',
                      _genderLabel(user.gender),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Tracker extends StatelessWidget {
  const _Tracker({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = localization.t;
    final started = HivService.getBrushStartDate() != null;
    final left = HivService.brushDaysRemaining();
    final expired = started && left == 0;
    final color = expired ? _danger : _blue;
    final progress = HivService.brushProgress();
    return _Panel(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: _Heading(t('toothbrush_tracker'))),
                if (started) ...[
                  const SizedBox(width: 8),
                  Text(
                    '${(progress * 100).round()}%',
                    style: TextStyle(color: color, fontWeight: FontWeight.w700),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            if (started) ...[
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: progress),
                duration: _motion(context, 850),
                curve: Curves.easeOutCubic,
                builder:
                    (context, value, _) => LinearProgressIndicator(
                      semanticsLabel: t('toothbrush_tracker'),
                      value: value,
                      color: color,
                      backgroundColor: kProfileBackground,
                      borderRadius: BorderRadius.circular(12),
                      minHeight: 9,
                    ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Image.asset(
                  'assets/image/brush.png',
                  fit: BoxFit.contain,
                  width: 54,
                  height: 58,
                  excludeFromSemantics: true,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (started)
                        Text(
                          switch (left) {
                            0 => t('brush_due'),
                            1 => t('brush_one_day'),
                            _ => t('brush_days').replaceAll('{days}', '$left'),
                          },
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: color,
                            fontSize: 16,
                          ),
                        ),
                      Text(
                        t('replace_brush'),
                        style: const TextStyle(color: _muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                foregroundColor: _blue,
                backgroundColor: const Color(0xffeaf2ff),
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: onPressed,
              icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
              label: Text(
                t(started ? 'new_brush' : 'start_tracker'),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Languages extends StatelessWidget {
  const _Languages({required this.onChanged});
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
              child: Row(
                children: [
                  const Icon(Icons.translate_rounded, color: _blue),
                  const SizedBox(width: 10),
                  Expanded(child: _Heading(localization.t('language'))),
                ],
              ),
            ),
            for (final lang in AppTranslations.supportedLanguages)
              _option(context, lang),
          ],
        ),
      ),
    );
  }

  Widget _option(BuildContext context, String lang) {
    final selected = localization.currentLanguage == lang;
    return Semantics(
      selected: selected,
      button: true,
      inMutuallyExclusiveGroup: true,
      child: AnimatedContainer(
        duration: _motion(context, 220),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: selected ? const Color(0xffeaf2ff) : Colors.white,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => onChanged(lang),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      AppTranslations.getLanguageName(lang),
                      style: TextStyle(
                        color: selected ? _blue : _ink,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: _motion(context, 240),
                    transitionBuilder:
                        (child, animation) =>
                            ScaleTransition(scale: animation, child: child),
                    child: Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      key: ValueKey(selected),
                      color: selected ? _blue : _muted,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
