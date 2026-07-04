import 'package:flutter/material.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/models/user_model.dart';
import 'package:smiley_toothy/screens/nav_bar_with_main_screen/main_screen.dart';
import 'package:smiley_toothy/screens/register_screen/widget/custom_button.dart';
import 'package:smiley_toothy/screens/register_screen/widget/custom_text_filed.dart';
import 'package:smiley_toothy/screens/register_screen/widget/custom_dropdown.dart';
import 'package:smiley_toothy/notifications/notifications.dart';
import 'package:smiley_toothy/custom_widgets/animate_on_open.dart';
import 'package:smiley_toothy/custom_widgets/premium_page_route.dart';
import '../../service/hive_service.dart';

// --- Avatar options (existing app assets) ------------------------------------
const List<Map<String, dynamic>> kAvatarOptions = [
  {'asset': 'assets/image/normal.png',                'label': 'Normal'},
  {'asset': 'assets/image/happy.png',                 'label': 'Happy'},
  {'asset': 'assets/image/sad.png',                   'label': 'Sad'},
  {'asset': 'assets/image/splash_screen_teeth.png',   'label': 'Classic'},
  {'asset': 'assets/image/lovly_tooth.png',           'label': 'Lovely'},
  {'asset': 'assets/image/smile_teeth_with_brush.png','label': 'Brush'},
  {'asset': 'assets/image/hello.png',                 'label': 'Hello'},
  {'asset': 'assets/image/crash.png',                 'label': 'Crash'},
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
  final _emailController = TextEditingController();
  final _ageController   = TextEditingController();

  String? _selectGender;
  int _selectedAvatar = 0;
  int _step = 0; // 0 = avatar pick, 1 = form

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
    _emailController.dispose();
    _ageController.dispose();
    _stepCtrl.dispose();
    _bounceCtrl.dispose();
    super.dispose();
  }

  void _selectAvatar(int i) {
    setState(() => _selectedAvatar = i);
    _bounceCtrl.reverse().then((_) => _bounceCtrl.forward());
  }

  void _nextStep() {
    setState(() => _step = 1);
    _stepCtrl..reset()..forward();
  }

  void _prevStep() {
    setState(() => _step = 0);
    _stepCtrl..reset()..forward();
  }

  Future<void> _onRegister() async {
    final name  = _nameController.text.trim();
    final email = _emailController.text.trim();
    final age   = int.tryParse(_ageController.text.trim());

    if (name.isEmpty || email.isEmpty || age == null || _selectGender == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all fields'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    HivService.saveUser(
      UserModel(name: name, email: email, age: age, gender: _selectGender!),
    );
    HivService.saveAvatarIndex(_selectedAvatar);
    await Notifications.scheduleDailyReminders();

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PremiumPageRoute(page: const MainScreenWithNavBar()),
    );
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
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: RadialGradient(
            radius: 1.4,
            center: const Alignment(0, -0.3),
            colors: [kMainBackgroundBlueNormal, kMainBackgroundBlueDark],
          ),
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
                    )
                  : _FormStep(
                      sw: sw, sh: sh, res: res,
                      selectedAvatar: _selectedAvatar,
                      nameController: _nameController,
                      emailController: _emailController,
                      ageController: _ageController,
                      selectGender: _selectGender,
                      onGenderChanged: (v) => setState(() => _selectGender = v),
                      onBack: _prevStep,
                      onRegister: _onRegister,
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

  const _AvatarStep({
    required this.sw, required this.sh, required this.res,
    required this.selectedAvatar, required this.bounceCtrl,
    required this.onSelect, required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return AnimateOnOpen(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: sw * 0.06, vertical: sh * 0.02),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(height: sh * 0.01),

            // Title
            Text('Choose Your Avatar',
              style: TextStyle(
                fontSize: res(mobile: 26, tablet: 34),
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 8),
            Text('Pick the tooth that best represents you ??',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: res(mobile: 13, tablet: 17),
                color: Colors.white.withValues(alpha: 0.65),
              ),
            ),

            SizedBox(height: sh * 0.04),

            // -- Large preview ----------------------------------------------
            ScaleTransition(
              scale: bounceCtrl,
              child: Container(
                width:  res(mobile: sw * 0.38, tablet: 200),
                height: res(mobile: sw * 0.38, tablet: 200),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    Colors.white.withValues(alpha: 0.22),
                    Colors.white.withValues(alpha: 0.05),
                  ]),
                  border: Border.all(color: kMainLoadingIndicatorYellowdark, width: 3.5),
                  boxShadow: [BoxShadow(
                    color: kMainLoadingIndicatorYellowdark.withValues(alpha: 0.35),
                    blurRadius: 30, spreadRadius: 4,
                  )],
                ),
                child: ClipOval(child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Image.asset(kAvatarOptions[selectedAvatar]['asset'] as String, fit: BoxFit.contain),
                )),
              ),
            ),

            const SizedBox(height: 12),

            // Selected label
            Text(kAvatarOptions[selectedAvatar]['label'] as String,
              style: TextStyle(
                color: kMainLoadingIndicatorYellowdark,
                fontSize: res(mobile: 15, tablet: 19),
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),

            SizedBox(height: sh * 0.035),

            // -- Avatar grid ------------------------------------------------
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 0.82,
              ),
              itemCount: kAvatarOptions.length,
              itemBuilder: (_, i) {
                final isSel = i == selectedAvatar;
                return GestureDetector(
                  onTap: () => onSelect(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 230),
                    curve: Curves.easeOut,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSel
                          ? kMainLoadingIndicatorYellowdark.withValues(alpha: 0.22)
                          : Colors.white.withValues(alpha: 0.09),
                      border: Border.all(
                        color: isSel ? kMainLoadingIndicatorYellowdark : Colors.white.withValues(alpha: 0.20),
                        width: isSel ? 3 : 1.5,
                      ),
                      boxShadow: isSel ? [BoxShadow(
                        color: kMainLoadingIndicatorYellowdark.withValues(alpha: 0.4),
                        blurRadius: 14, spreadRadius: 1,
                      )] : [],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Expanded(child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Image.asset(kAvatarOptions[i]['asset'] as String, fit: BoxFit.contain),
                        )),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Text(kAvatarOptions[i]['label'] as String,
                            style: TextStyle(
                              color: isSel ? kMainLoadingIndicatorYellowdark : Colors.white.withValues(alpha: 0.5),
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            SizedBox(height: sh * 0.045),

            // -- Continue button --------------------------------------------
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: kMainLoadingIndicatorYellowdark,
                  foregroundColor: const Color(0xFF1A237E),
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  elevation: 8,
                  shadowColor: kMainLoadingIndicatorYellowdark.withValues(alpha: 0.5),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Continue',
                      style: TextStyle(
                        fontSize: res(mobile: 17, tablet: 21),
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward_rounded, size: 22),
                  ],
                ),
              ),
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
  final TextEditingController emailController;
  final TextEditingController ageController;
  final String? selectGender;
  final ValueChanged<String?> onGenderChanged;
  final VoidCallback onBack;
  final VoidCallback onRegister;

  const _FormStep({
    required this.sw, required this.sh, required this.res,
    required this.selectedAvatar,
    required this.nameController, required this.emailController,
    required this.ageController,
    required this.selectGender, required this.onGenderChanged,
    required this.onBack, required this.onRegister,
  });

  @override
  Widget build(BuildContext context) {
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

                // -- Top row: back + mini avatar preview -----------------
                Row(
                  children: [
                    GestureDetector(
                      onTap: onBack,
                      child: Container(
                        width: 42, height: 42,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      width: 52, height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.13),
                        border: Border.all(color: kMainLoadingIndicatorYellowdark, width: 2.5),
                        boxShadow: [BoxShadow(
                          color: kMainLoadingIndicatorYellowdark.withValues(alpha: 0.3),
                          blurRadius: 12,
                        )],
                      ),
                      child: ClipOval(child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Image.asset(kAvatarOptions[selectedAvatar]['asset'] as String, fit: BoxFit.contain),
                      )),
                    ),
                  ],
                ),

                SizedBox(height: sh * 0.022),

                // -- Header image ---------------------------------------
                Center(child: Image.asset(
                  'assets/image/create_account.png',
                  width: res(mobile: sw * 0.55, tablet: 280),
                  fit: BoxFit.contain,
                )),

                SizedBox(height: sh * 0.018),

                // -- Title ---------------------------------------------
                Center(child: Text('Create Account',
                  style: TextStyle(
                    fontSize: res(mobile: 26, tablet: 34),
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.8,
                  ),
                )),
                const SizedBox(height: 6),
                Center(child: Text('Register to save your smiley tooth progress',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: res(mobile: 13, tablet: 17),
                    color: Colors.white.withValues(alpha: 0.65),
                  ),
                )),

                SizedBox(height: sh * 0.03),

                // -- Name ----------------------------------------------
                CustomTextInputRegisterScreen(
                  controller: nameController,
                  hintText: 'Full Name',
                  isNumber: false,
                  prefixIcon: Icons.person_outline_rounded,
                  borderRadius: 16,
                ),

                SizedBox(height: sh * 0.018),

                // -- Email ---------------------------------------------
                CustomTextInputRegisterScreen(
                  controller: emailController,
                  hintText: 'Email Address',
                  isNumber: false,
                  prefixIcon: Icons.email_outlined,
                  borderRadius: 16,
                ),

                SizedBox(height: sh * 0.018),

                // -- Age + Gender --------------------------------------
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: CustomTextInputRegisterScreen(
                      controller: ageController,
                      hintText: 'Age',
                      isNumber: true,
                      prefixIcon: Icons.cake_outlined,
                      borderRadius: 16,
                    )),
                    const SizedBox(width: 16),
                    Expanded(child: CustomDropdown(
                      selectedGender: selectGender,
                      hintText: 'Gender',
                      prefixIcon: Icons.wc_outlined,
                      borderRadius: 16,
                      onChanged: onGenderChanged,
                    )),
                  ],
                ),

                const Spacer(),
                SizedBox(height: sh * 0.04),

                // -- Register button -----------------------------------
                CustomButtonRegister(onPress: onRegister),

                SizedBox(height: sh * 0.03),
              ],
            ),
          ),
        ),
      );
    });
  }
}
