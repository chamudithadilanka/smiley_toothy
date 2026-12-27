import 'package:flutter/material.dart';
import '../../service/hive_service.dart';
import 'package:smiley_toothy/models/user_model.dart';
import 'package:smiley_toothy/l10n/translations.dart';
import 'package:smiley_toothy/color_theme/profile_look.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/custom_widgets/tooth_outfit.dart';
import 'package:smiley_toothy/notifications/notifications.dart';
import 'package:smiley_toothy/custom_widgets/premium_page_route.dart';
import 'package:smiley_toothy/screens/nav_bar_with_main_screen/main_screen.dart';
import 'package:smiley_toothy/screens/register_screen/widget/custom_button.dart';
import 'package:smiley_toothy/screens/register_screen/widget/custom_dropdown.dart';
import 'package:smiley_toothy/screens/register_screen/widget/custom_text_filed.dart';

// --- Avatar options (existing app assets) ------------------------------------
const List<Map<String, String>> kAvatarOptions = [
  {'asset': 'assets/image/normal.png', 'label': 'avatar_normal'},
  {'asset': 'assets/image/happy.png', 'label': 'avatar_happy'},
  {'asset': 'assets/image/sad.png', 'label': 'avatar_sad'},
  {'asset': 'assets/image/splash_screen_teeth.png', 'label': 'avatar_classic'},
  {'asset': 'assets/image/lovly_tooth.png', 'label': 'avatar_lovely'},
  {'asset': 'assets/image/smile_teeth_with_brush.png', 'label': 'avatar_brush'},
  {'asset': 'assets/image/hello.png', 'label': 'avatar_hello'},
  {'asset': 'assets/image/crash.png', 'label': 'avatar_crash'},
];

/// Returns the asset path for the currently saved avatar index.
String avatarAssetForIndex(int index) {
  final i = index.clamp(0, kAvatarOptions.length - 1);
  return kAvatarOptions[i]['asset']!;
}

// -----------------------------------------------------------------------------
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _lastName = TextEditingController();
  final _age = TextEditingController();
  String? _gender;
  String? _validationError;
  UserModel? _draft;
  int _avatar = 0;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _lastName.dispose();
    _age.dispose();
    super.dispose();
  }

  void _message(String key) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.tr(key))));
  }

  void _chooseAvatar() {
    FocusScope.of(context).unfocus();
    final first = _name.text.trim();
    final last = _lastName.text.trim();
    final age = int.tryParse(_age.text);
    if (first.isEmpty || last.isEmpty || _age.text.isEmpty || _gender == null) {
      setState(() => _validationError = 'fill_fields');
      return;
    }
    if (age == null || age < 1 || age > 120) {
      setState(() => _validationError = 'valid_age');
      return;
    }
    // Only a finished profile should bypass registration on the next launch.
    setState(() {
      _validationError = null;
      _draft = UserModel(
        playerId: DateTime.now().microsecondsSinceEpoch.toString(),
        name: first,
        lastName: last,
        age: age,
        gender: _gender!,
      );
    });
  }

  void _editDetails() {
    if (_draft != null && !_saving) setState(() => _draft = null);
  }

  Future<void> _register() async {
    final user = _draft;
    if (user == null || _saving) return;
    setState(() => _saving = true);
    try {
      await HivService.saveAvatarIndex(_avatar);
      await HivService.saveUser(user);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _message('save_failed');
      return;
    }
    Notifications.scheduleDailyReminders().catchError((Object error) {
      debugPrint('Could not set up reminders: $error');
      if (mounted) _message('reminder_failed');
    });
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PremiumPageRoute(page: const MainScreenWithNavBar()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final look = ProfileLook.from(_gender);
    final picking = _draft != null;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return PopScope(
      canPop: !picking,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _editDetails();
      },
      child: Scaffold(
        body: AnimatedContainer(
          duration: reduced ? Duration.zero : const Duration(milliseconds: 340),
          decoration: BoxDecoration(gradient: look.dashboard),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 510),
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    final compact = bounds.maxHeight < 680;
                    final gap = compact ? 12.0 : 22.0;
                    return SingleChildScrollView(
                      key: ValueKey(picking),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: bounds.maxHeight,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                if (picking)
                                  IconButton(
                                    tooltip: context.tr('back'),
                                    onPressed: _saving ? null : _editDetails,
                                    icon: const Icon(
                                      Icons.arrow_back_rounded,
                                      color: Colors.white,
                                    ),
                                  ),
                                Text(
                                  picking ? '2 / 2' : '1 / 2',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Expanded(child: _languageMenu(context)),
                              ],
                            ),
                            SizedBox(height: gap),
                            TweenAnimationBuilder<double>(
                              key: ValueKey(picking),
                              tween: Tween(begin: 0, end: 1),
                              duration:
                                  reduced
                                      ? Duration.zero
                                      : const Duration(milliseconds: 340),
                              builder:
                                  (_, t, child) => Opacity(
                                    opacity: t,
                                    child: Transform.translate(
                                      offset: Offset(0, 14 * (1 - t)),
                                      child: child,
                                    ),
                                  ),
                              child:
                                  picking
                                      ? _AvatarStep(
                                        look: look,
                                        selected: _avatar,
                                        compact: compact,
                                        onSelect: (i) {
                                          if (!_saving) {
                                            setState(() => _avatar = i);
                                          }
                                        },
                                      )
                                      : Form(
                                        onChanged: () {
                                          if (_validationError != null) {
                                            setState(
                                              () => _validationError = null,
                                            );
                                          }
                                        },
                                        child: _details(look, compact),
                                      ),
                            ),
                            if (_validationError != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    context.tr(_validationError!),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            SizedBox(height: gap + 8),
                            CustomButtonRegister(
                              label: context.tr(
                                picking ? 'get_started' : 'continue_text',
                              ),
                              onPress: picking ? _register : _chooseAvatar,
                              isLoading: _saving,
                              foreground:
                                  look.pink
                                      ? const Color(0xff771540)
                                      : const Color(0xff0038a8),
                            ),
                            SizedBox(height: gap),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _details(ProfileLook look, bool compact) {
    final age = CustomTextInputRegisterScreen(
      controller: _age,
      hintText: context.tr('age'),
      isNumber: true,
      prefixIcon: Icons.cake_outlined,
    );
    final gender = CustomDropdown(
      selectedGender: _gender,
      hintText: context.tr('gender'),
      prefixIcon: Icons.wc_outlined,
      onChanged: (value) => setState(() => _gender = value),
    );
    return Column(
      children: [
        _Portrait(look: look, selected: _avatar, size: compact ? 100 : 146),
        const SizedBox(height: 16),
        const _Heading('create_account', 'register_save'),
        SizedBox(height: compact ? 16 : 26),
        CustomTextInputRegisterScreen(
          controller: _name,
          hintText: context.tr('first_name'),
          isNumber: false,
          prefixIcon: Icons.person_outline_rounded,
        ),
        const SizedBox(height: 14),
        CustomTextInputRegisterScreen(
          controller: _lastName,
          hintText: context.tr('last_name'),
          isNumber: false,
          prefixIcon: Icons.person_outline_rounded,
        ),
        const SizedBox(height: 14),
        if (MediaQuery.sizeOf(context).width < 370 ||
            MediaQuery.textScalerOf(context).scale(16) > 18 ||
            localization.currentLanguage != 'en') ...[
          age,
          const SizedBox(height: 14),
          gender,
        ] else
          Row(
            children: [
              Expanded(flex: 2, child: age),
              const SizedBox(width: 12),
              Expanded(flex: 3, child: gender),
            ],
          ),
      ],
    );
  }

  Widget _languageMenu(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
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

class _Heading extends StatelessWidget {
  const _Heading(this.title, this.subtitle);
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        context.tr(title),
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        context.tr(subtitle),
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
      ),
    ],
  );
}

class _Portrait extends StatelessWidget {
  const _Portrait({
    required this.look,
    required this.selected,
    required this.size,
  });
  final ProfileLook look;
  final int selected;
  final double size;

  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: look.avatar,
                ),
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .14),
                    offset: const Offset(0, 8),
                    blurRadius: 20,
                  ),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.all(size * .08),
              child: AnimatedSwitcher(
                duration:
                    MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 300),
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeIn,
                transitionBuilder:
                    (child, animation) =>
                        ScaleTransition(scale: animation, child: child),
                child: ToothOutfit(
                  key: ValueKey((look, selected)),
                  look: look,
                  asset: avatarAssetForIndex(selected),
                ),
              ),
            ),
          ),
          Positioned(
            left: -18,
            bottom: size * .16,
            child: Icon(
              Icons.auto_awesome_rounded,
              size: size * .17,
              color: look.nameColor,
            ),
          ),
          Positioned(
            right: -12,
            top: size * .07,
            child: Icon(
              look.pink ? Icons.favorite_rounded : Icons.star_rounded,
              color: look.nameColor,
              size: size * .16,
            ),
          ),
        ],
      ),
    ),
  );
}

class _AvatarStep extends StatelessWidget {
  const _AvatarStep({
    required this.look,
    required this.selected,
    required this.compact,
    required this.onSelect,
  });
  final ProfileLook look;
  final int selected;
  final bool compact;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final gap = compact ? 14.0 : 24.0;
    return Column(
      children: [
        const _Heading('choose_avatar', 'pick_tooth'),
        SizedBox(height: gap),
        _Portrait(look: look, selected: selected, size: compact ? 126 : 180),
        const SizedBox(height: 12),
        Text(
          context.tr(kAvatarOptions[selected]['label']!),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: gap),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 260 ? 4 : 2;
            final side = (constraints.maxWidth - (columns - 1) * 10) / columns;
            return Wrap(
              spacing: 10,
              runSpacing: 12,
              children: [
                for (var i = 0; i < kAvatarOptions.length; i++)
                  _option(context, i, side),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _option(BuildContext context, int i, double side) {
    final active = i == selected;
    return Semantics(
      selected: active,
      button: true,
      label: context.tr(kAvatarOptions[i]['label']!),
      child: GestureDetector(
        key: ValueKey('avatar-$i'),
        onTap: () => onSelect(i),
        child: AnimatedContainer(
          duration:
              MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
          width: side,
          height: side,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: active ? Colors.white : Colors.white.withValues(alpha: .18),
            border: Border.all(
              color: active ? const Color(0xffffda61) : Colors.white38,
              width: active ? 3 : 1,
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: ToothOutfit(look: look, asset: avatarAssetForIndex(i)),
                ),
              ),
              if (active)
                Positioned(
                  bottom: 1,
                  right: 1,
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 20,
                    color: look.primary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
