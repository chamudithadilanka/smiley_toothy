import 'package:smiley_toothy/color_theme/profile_look.dart';
import 'package:smiley_toothy/custom_widgets/tooth_outfit.dart';
import 'package:flutter/material.dart';
import 'package:smiley_toothy/models/user_model.dart';
import 'package:smiley_toothy/screens/nav_bar_with_main_screen/main_screen.dart';
import 'package:smiley_toothy/screens/register_screen/widget/custom_button.dart';
import 'package:smiley_toothy/screens/register_screen/widget/custom_text_filed.dart';
import 'package:smiley_toothy/screens/register_screen/widget/custom_dropdown.dart';
import 'package:smiley_toothy/notifications/notifications.dart';
import 'package:smiley_toothy/custom_widgets/animate_on_open.dart';
import 'package:smiley_toothy/custom_widgets/premium_page_route.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/l10n/translations.dart';
import '../../service/hive_service.dart';

// --- Avatar options (existing app assets) ------------------------------------
const List<Map<String, dynamic>> kAvatarOptions = [
  {'asset': 'assets/image/normal.png',                'label': 'avatar_normal'},
  {'asset': 'assets/image/happy.png',                 'label': 'avatar_happy'},
  {'asset': 'assets/image/sad.png',                   'label': 'avatar_sad'},
  {'asset': 'assets/image/splash_screen_teeth.png',   'label': 'avatar_classic'},
  {'asset': 'assets/image/lovly_tooth.png',           'label': 'avatar_lovely'},
  {'asset': 'assets/image/smile_teeth_with_brush.png','label': 'avatar_brush'},
  {'asset': 'assets/image/hello.png',                 'label': 'avatar_hello'},
  {'asset': 'assets/image/crash.png',                 'label': 'avatar_crash'},
];

/// Returns the asset path for the currently saved avatar index.
String avatarAssetForIndex(int index) {
  final i = index.clamp(0, kAvatarOptions.length - 1);
  return kAvatarOptions[i]['asset'] as String;
}

// -----------------------------------------------------------------------------
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with TickerProviderStateMixin {
  final _nameController  = TextEditingController();
  final _lastNameController = TextEditingController();
  final _ageController   = TextEditingController();

  String? _selectGender;
  int _selectedAvatar = 0;
  int _step = 0; // 0 = avatar pick, 1 = form
  bool _isContinueLoading = false;
  bool _isRegisterLoading = false;

  late final AnimationController _stepCtrl;
  late final Animation<double> _stepFade;
  late final Animation<Offset> _stepSlide;

  late final AnimationController _bounceCtrl;

  @override
  void initState() {
    super.initState();

    _stepCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..forward();

    _stepFade  = CurvedAnimation(parent: _stepCtrl, curve: Curves.easeOut);
    _stepSlide = Tween<Offset>(begin: const Offset(0.06, 0), end: Offset.zero)
        .animate(CurvedAnimation(parent: _stepCtrl, curve: Curves.easeOut));

    _bounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      lowerBound: 0.85,
      upperBound: 1.0,
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _lastNameController.dispose();
    _ageController.dispose();
    _stepCtrl.dispose();
    _bounceCtrl.dispose();
    super.dispose();
  }

  void _selectAvatar(int i) {
    setState(() => _selectedAvatar = i);
    _bounceCtrl.reverse().then((_) => _bounceCtrl.forward());
  }

  void _nextStep() async {
    setState(() => _isContinueLoading = true);
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() {
      _isContinueLoading = false;
      _step = 1;
    });
    _stepCtrl..reset()..forward();
  }

  void _prevStep() {
    setState(() => _step = 0);
    _stepCtrl..reset()..forward();
  }

  Future<void> _onRegister() async {
    final name  = _nameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final age   = int.tryParse(_ageController.text.trim());

    if (name.isEmpty || lastName.isEmpty || age == null || _selectGender == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(localization.t('fill_fields')),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isRegisterLoading = true);

    try {
      await HivService.saveAvatarIndex(_selectedAvatar);
      await HivService.saveUser(
        UserModel(name: name, lastName: lastName, age: age, gender: _selectGender!),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isRegisterLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localization.t('save_failed'))),
      );
      return;
    }
    // A saved profile is usable even when reminders are unavailable.
    Notifications.scheduleDailyReminders().catchError((Object error) {
      debugPrint('Could not set up reminders: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localization.t('reminder_failed'))),
      );
    });

    await Future.delayed(const Duration(milliseconds: 800));

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PremiumPageRoute(page: const MainScreenWithNavBar()),
    );
  }

  /// Determine if user is adult (13+) or child (< 13)
  /// Default is adult (professional design), child gets fun design
  bool get _isAdult {
    final age = int.tryParse(_ageController.text.trim());
    // If no age entered yet, default to adult (professional)
    if (age == null) return true;
    return age >= 13;
  }

  // -- Build ------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final media   = MediaQuery.of(context);
    final sw      = media.size.width;
    final sh      = media.size.height;
    final isTablet = sw >= 600;

    double res({required double mobile, required double tablet}) =>
        isTablet ? tablet : mobile;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 340),
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: ProfileLook.from(_selectGender).dashboard,
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _stepFade,
            child: SlideTransition(
              position: _stepSlide,
              child: _step == 0
                  ? _AvatarStep(
                      sw: sw, sh: sh, res: res,
                      selectedAvatar: _selectedAvatar,
                      bounceCtrl: _bounceCtrl,
                      onSelect: _selectAvatar,
                      onContinue: _nextStep,
                      isLoading: _isContinueLoading,
                      isAdult: _isAdult,
                    )
                  : _FormStep(
                      sw: sw, sh: sh, res: res,
                      selectedAvatar: _selectedAvatar,
                      nameController: _nameController,
                      lastNameController: _lastNameController,
                      ageController: _ageController,
                      selectGender: _selectGender,
                      onGenderChanged: (v) => setState(() => _selectGender = v),
                      onBack: _prevStep,
                      onRegister: _onRegister,
                      isLoading: _isRegisterLoading,
                      isAdult: _isAdult,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------------------
//  STEP 1 – Avatar Picker
// ----------------------------------------------------------------------------
class _AvatarStep extends StatelessWidget {
  final double sw, sh;
  final double Function({required double mobile, required double tablet}) res;
  final int selectedAvatar;
  final AnimationController bounceCtrl;
  final ValueChanged<int> onSelect;
  final VoidCallback onContinue;
  final bool isLoading;
  final bool isAdult;

  const _AvatarStep({
    required this.sw, required this.sh, required this.res,
    required this.selectedAvatar, required this.bounceCtrl,
    required this.onSelect, required this.onContinue,
    this.isLoading = false,
    this.isAdult = true,
  });

  @override
  Widget build(BuildContext context) {
    return isAdult ? _buildAdultDesign(context) : _buildChildDesign(context);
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
        itemBuilder: (_) => [
          for (final code in AppTranslations.supportedLanguages)
            PopupMenuItem(value: code, child: Text(AppTranslations.getLanguageName(code))),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.language_rounded, size: 20, color: Colors.white),
            const SizedBox(width: 6),
            Text(AppTranslations.getLanguageName(localization.currentLanguage),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            const Icon(Icons.arrow_drop_down_rounded, color: Colors.white),
          ]),
        ),
      ),
    );
  }

  // ── Adult Design: Professional, sleek, modern ──
  Widget _buildAdultDesign(BuildContext context) {
    return AnimateOnOpen(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: sw * 0.06, vertical: sh * 0.02),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _languageMenu(context),

            // Professional badge
            Container(
              padding: EdgeInsets.symmetric(horizontal: sw * 0.04, vertical: sh * 0.01),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.verified_rounded, color: Colors.greenAccent, size: sw * 0.04),
                  SizedBox(width: sw * 0.02),
                  Text(
                    localization.t('professional'),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: sw * 0.032,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: sh * 0.015),
            Text(localization.t('choose_avatar'),
              style: TextStyle(
                fontSize: res(mobile: 24, tablet: 32),
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 6),
            Text(localization.t('pick_tooth'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: res(mobile: 12, tablet: 16),
                color: Colors.white.withValues(alpha: 0.55),
              ),
            ),

            SizedBox(height: sh * 0.035),

            // Large preview with smooth scale animation
            ScaleTransition(
              scale: bounceCtrl,
              child: Container(
                width: res(mobile: sw * 0.38, tablet: 200),
                height: res(mobile: sw * 0.38, tablet: 200),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.15),
                      Colors.white.withValues(alpha: 0.05),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                    width: 2.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.1),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Image.asset(
                        kAvatarOptions[selectedAvatar]['asset'] as String,
                        key: ValueKey(selectedAvatar),
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            SizedBox(height: sh * 0.012),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text(
                localization.t(kAvatarOptions[selectedAvatar]['label'] as String),
                key: ValueKey(selectedAvatar),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: res(mobile: 14, tablet: 18),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            SizedBox(height: sh * 0.03),

            // Avatar grid with staggered animation feel
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.85,
              ),
              itemCount: kAvatarOptions.length,
              itemBuilder: (_, i) {
                final isSel = i == selectedAvatar;
                return GestureDetector(
                  onTap: () => onSelect(i),
                  child: AnimatedScale(
                    scale: isSel ? 1.08 : 1.0,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutBack,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: isSel
                            ? RadialGradient(colors: [
                                Colors.white.withValues(alpha: 0.2),
                                Colors.white.withValues(alpha: 0.08),
                              ])
                            : null,
                        color: isSel ? null : Colors.white.withValues(alpha: 0.05),
                        border: Border.all(
                          color: isSel
                              ? Colors.white.withValues(alpha: 0.7)
                              : Colors.white.withValues(alpha: 0.12),
                          width: isSel ? 2.5 : 1,
                        ),
                        boxShadow: isSel
                            ? [
                                BoxShadow(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  blurRadius: 12,
                                  spreadRadius: 2,
                                ),
                              ]
                            : [],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Image.asset(
                                kAvatarOptions[i]['asset'] as String,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              localization.t(kAvatarOptions[i]['label'] as String),
                              style: TextStyle(
                                color: isSel
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.4),
                                fontSize: 8,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

            SizedBox(height: sh * 0.04),
            CustomButtonRegister(
              onPress: onContinue,
              label: localization.t('continue_text'),
              isLoading: isLoading,
            ),
            SizedBox(height: sh * 0.03),
          ],
        ),
      ),
    );
  }

  // ── Child Design: Fun, colorful, simple ──
  Widget _buildChildDesign(BuildContext context) {
    return AnimateOnOpen(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: sw * 0.06, vertical: sh * 0.02),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _languageMenu(context),

            // Fun title with emoji
            Text('🪥 ${localization.t('choose_avatar')} 🪥',
              style: TextStyle(
                fontSize: res(mobile: 28, tablet: 36),
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 6),
            Text(localization.t('pick_tooth'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: res(mobile: 14, tablet: 18),
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),

            SizedBox(height: sh * 0.03),

            // Large preview with fun glow and smooth animation
            ScaleTransition(
              scale: bounceCtrl,
              child: Container(
                width: res(mobile: sw * 0.42, tablet: 220),
                height: res(mobile: sw * 0.42, tablet: 220),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    Colors.amber.withValues(alpha: 0.3),
                    Colors.orange.withValues(alpha: 0.1),
                  ]),
                  border: Border.all(color: Colors.amber, width: 4),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.amber.withValues(alpha: 0.5),
                      blurRadius: 35,
                      spreadRadius: 5,
                    ),
                    BoxShadow(
                      color: Colors.orange.withValues(alpha: 0.3),
                      blurRadius: 50,
                      spreadRadius: 10,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Image.asset(
                        kAvatarOptions[selectedAvatar]['asset'] as String,
                        key: ValueKey(selectedAvatar),
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text(
                localization.t(kAvatarOptions[selectedAvatar]['label'] as String),
                key: ValueKey(selectedAvatar),
                style: TextStyle(
                  color: Colors.amber,
                  fontSize: res(mobile: 18, tablet: 22),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
            ),

            SizedBox(height: sh * 0.03),

            // Avatar grid - bigger, more colorful with bounce
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.8,
              ),
              itemCount: kAvatarOptions.length,
              itemBuilder: (_, i) {
                final isSel = i == selectedAvatar;
                final colors = [Colors.pink, Colors.blue, Colors.green, Colors.orange, Colors.purple, Colors.red, Colors.teal, Colors.indigo];
                return GestureDetector(
                  onTap: () => onSelect(i),
                  child: AnimatedScale(
                    scale: isSel ? 1.12 : 1.0,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.elasticOut,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.elasticOut,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: isSel ? RadialGradient(colors: [
                          colors[i % colors.length].withValues(alpha: 0.4),
                          colors[i % colors.length].withValues(alpha: 0.15),
                        ]) : null,
                        color: isSel ? null : Colors.white.withValues(alpha: 0.1),
                        border: Border.all(
                          color: isSel ? colors[i % colors.length] : Colors.white.withValues(alpha: 0.2),
                          width: isSel ? 3 : 1.5,
                        ),
                        boxShadow: isSel ? [
                          BoxShadow(
                            color: colors[i % colors.length].withValues(alpha: 0.6),
                            blurRadius: 18,
                            spreadRadius: 3,
                          ),
                          BoxShadow(
                            color: colors[i % colors.length].withValues(alpha: 0.3),
                            blurRadius: 30,
                            spreadRadius: 5,
                          ),
                        ] : [],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Image.asset(
                                kAvatarOptions[i]['asset'] as String,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              localization.t(kAvatarOptions[i]['label'] as String),
                              style: TextStyle(
                                color: isSel ? Colors.white : Colors.white.withValues(alpha: 0.6),
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

            SizedBox(height: sh * 0.04),
            CustomButtonRegister(
              onPress: onContinue,
              label: localization.t('continue_text'),
              isLoading: isLoading,
            ),
            SizedBox(height: sh * 0.03),
          ],
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------------------
//  STEP 2 – Registration Form
// ----------------------------------------------------------------------------
class _FormStep extends StatelessWidget {
  final double sw, sh;
  final double Function({required double mobile, required double tablet}) res;
  final int selectedAvatar;
  final TextEditingController nameController;
  final TextEditingController lastNameController;
  final TextEditingController ageController;
  final String? selectGender;
  final ValueChanged<String?> onGenderChanged;
  final VoidCallback onBack;
  final VoidCallback onRegister;
  final bool isLoading;
  final bool isAdult;

  const _FormStep({
    required this.sw, required this.sh, required this.res,
    required this.selectedAvatar,
    required this.nameController, required this.lastNameController,
    required this.ageController,
    required this.selectGender, required this.onGenderChanged,
    required this.onBack, required this.onRegister,
    this.isLoading = false,
    this.isAdult = true,
  });

  @override
  Widget build(BuildContext context) {
    return isAdult ? _buildAdultForm(context) : _buildChildForm(context);
  }

  // ── Adult Form: Professional, sleek, modern ──
  Widget _buildAdultForm(BuildContext context) {
    return LayoutBuilder(builder: (ctx, constraints) {
      return SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.only(
          left: sw * 0.06, right: sw * 0.06,
          top: sh * 0.02,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: sh * 0.01),

                // Top row: back + mini avatar
                Row(
                  children: [
                    GestureDetector(
                      onTap: onBack,
                      child: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      width: 60, height: 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.1),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.25), width: 2),
                      ),
                      child: ClipOval(child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: ToothOutfit(look: ProfileLook.from(selectGender), asset: avatarAssetForIndex(selectedAvatar)),
                      )),
                    ),
                  ],
                ),

                SizedBox(height: sh * 0.02),

                // Header image
                Center(child: Image.asset(
                  'assets/image/create_account.png',
                  width: res(mobile: sw * 0.75, tablet: 240),
                  fit: BoxFit.contain,
                )),

                SizedBox(height: sh * 0.015),

                // Title
                // Center(child: Text(localization.t('create_account'),
                //   style: TextStyle(
                //     fontSize: res(mobile: 22, tablet: 30),
                //     fontWeight: FontWeight.w700,
                //     color: Colors.white,
                //     letterSpacing: 0.3,
                //   ),
                // )),
                const SizedBox(height: 5),
                Center(child: Text(localization.t('register_save'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: res(mobile: 11, tablet: 15),
                    color: Colors.white.withValues(alpha: 0.55),
                  ),
                )),

                SizedBox(height: sh * 0.025),

                // Name
                CustomTextInputRegisterScreen(
                  controller: nameController,
                  hintText: localization.t('full_name'),
                  isNumber: false,
                  prefixIcon: Icons.person_outline_rounded,
                  borderRadius: 12,
                ),

                SizedBox(height: sh * 0.013),

                // Last Name
                CustomTextInputRegisterScreen(
                  controller: lastNameController,
                  hintText: localization.t('last_name'),
                  isNumber: false,
                  prefixIcon: Icons.person_outline_rounded,
                  borderRadius: 12,
                ),

                SizedBox(height: sh * 0.013),

                // Age + Gender
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: CustomTextInputRegisterScreen(
                      controller: ageController,
                      hintText: localization.t('age'),
                      isNumber: true,
                      prefixIcon: Icons.cake_outlined,
                      borderRadius: 12,
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: CustomDropdown(
                      selectedGender: selectGender,
                      hintText: localization.t('gender'),
                      prefixIcon: Icons.wc_outlined,
                      borderRadius: 12,
                      onChanged: onGenderChanged,
                    )),
                  ],
                ),

                const Spacer(),
                SizedBox(height: sh * 0.04),

                // Register button
                CustomButtonRegister(
                  onPress: onRegister,
                  label: localization.t('get_started'),
                  isLoading: isLoading,
                ),

                SizedBox(height: sh * 0.03),
              ],
            ),
          ),
        ),
      );
    });
  }

  // ── Child Form: Fun, colorful, simple ──
  Widget _buildChildForm(BuildContext context) {
    return LayoutBuilder(builder: (ctx, constraints) {
      return SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.only(
          left: sw * 0.06, right: sw * 0.06,
          top: sh * 0.02,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: sh * 0.01),

                // Top row: back + mini avatar
                Row(
                  children: [
                    GestureDetector(
                      onTap: onBack,
                      child: Container(
                        width: 46, height: 46,
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.amber, width: 2),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.amber, size: 20),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      width: 56, height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.amber.withValues(alpha: 0.2),
                        border: Border.all(color: Colors.amber, width: 3),
                        boxShadow: [BoxShadow(
                          color: Colors.amber.withValues(alpha: 0.4),
                          blurRadius: 15,
                        )],
                      ),
                      child: ClipOval(child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: ToothOutfit(look: ProfileLook.from(selectGender), asset: avatarAssetForIndex(selectedAvatar)),
                      )),
                    ),
                  ],
                ),

                SizedBox(height: sh * 0.02),

                // Fun title
                Center(child: Text('✨ ${localization.t('create_account')} ✨',
                  style: TextStyle(
                    fontSize: res(mobile: 26, tablet: 34),
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                )),
                const SizedBox(height: 6),
                Center(child: Text(localization.t('register_save'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: res(mobile: 13, tablet: 17),
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                )),

                SizedBox(height: sh * 0.025),

                // Name
                CustomTextInputRegisterScreen(
                  controller: nameController,
                  hintText: localization.t('full_name'),
                  isNumber: false,
                  prefixIcon: Icons.person_outline_rounded,
                  borderRadius: 18,
                ),

                SizedBox(height: sh * 0.015),

                // Last Name
                CustomTextInputRegisterScreen(
                  controller: lastNameController,
                  hintText: localization.t('last_name'),
                  isNumber: false,
                  prefixIcon: Icons.person_outline_rounded,
                  borderRadius: 18,
                ),

                SizedBox(height: sh * 0.015),

                // Age + Gender
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: CustomTextInputRegisterScreen(
                      controller: ageController,
                      hintText: localization.t('age'),
                      isNumber: true,
                      prefixIcon: Icons.cake_outlined,
                      borderRadius: 18,
                    )),
                    const SizedBox(width: 14),
                    Expanded(child: CustomDropdown(
                      selectedGender: selectGender,
                      hintText: localization.t('gender'),
                      prefixIcon: Icons.wc_outlined,
                      borderRadius: 18,
                      onChanged: onGenderChanged,
                    )),
                  ],
                ),

                const Spacer(),
                SizedBox(height: sh * 0.04),

                // Register button
                CustomButtonRegister(
                  onPress: onRegister,
                  label: localization.t('get_started'),
                  isLoading: isLoading,
                ),

                SizedBox(height: sh * 0.03),
              ],
            ),
          ),
        ),
      );
    });
  }
}
