import 'package:flutter/material.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/models/user_model.dart';
import 'package:smiley_toothy/screens/nav_bar_with_main_screen/main_screen.dart';
import 'package:smiley_toothy/screens/register_screen/widget/custom_button.dart';
import 'package:smiley_toothy/screens/register_screen/widget/custom_text_filed.dart';

import '../../service/hive_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _ageController = TextEditingController();

  String? selectGender;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  void _onRegister() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final age = int.tryParse(_ageController.text.trim());

    if (name.isEmpty ||
        email.isEmpty ||
        age == null ||
        selectGender == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all fields'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    HivService.saveUser(
      UserModel(
        name: name,
        email: email,
        age: age,
        gender: selectGender!,
      ),
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const MainScreenWithNavBar(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);

    final sw = media.size.width;
    final sh = media.size.height;

    final bool isTablet = sw >= 600;

    double responsive({
      required double mobile,
      required double tablet,
    }) {
      return isTablet ? tablet : mobile;
    }

    return Scaffold(
      resizeToAvoidBottomInset: true,

      body: Container(
        width: double.infinity,
        height: double.infinity,

        decoration: BoxDecoration(
          gradient: RadialGradient(
            radius: 1.4,
            center: const Alignment(0, -0.3),
            colors: [
              kMainBackgroundBlueNormal,
              kMainBackgroundBlueDark,
            ],
          ),
        ),

        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),

                padding: EdgeInsets.only(
                  left: sw * 0.05,
                  right: sw * 0.05,
                  top: sh * 0.02,
                  bottom: media.viewInsets.bottom + 20,
                ),

                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight,
                  ),

                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        SizedBox(height: sh * 0.02),

                        // ================= IMAGE =================

                        Image.asset(
                          "assets/image/create_account.png",
                          width: responsive(
                            mobile: sw * 0.75,
                            tablet: 400,
                          ),
                          fit: BoxFit.contain,
                        ),

                        SizedBox(height: sh * 0.03),

                        // ================= TOOTH =================

                        Container(
                          width: responsive(
                            mobile: sw * 0.34,
                            tablet: 220,
                          ),

                          height: responsive(
                            mobile: sw * 0.34,
                            tablet: 220,
                          ),

                          decoration: BoxDecoration(
                            shape: BoxShape.circle,

                            border: Border.all(
                              color: kMainLoadingIndicatorYellowdark,
                              width: 3,
                            ),

                            boxShadow: [
                              BoxShadow(
                                color:
                                kMainLoadingWhitContainerColor
                                    .withValues(alpha: 0.15),
                                blurRadius: 15,
                                spreadRadius: 2,
                              ),
                            ],

                            image: const DecorationImage(
                              image: AssetImage(
                                "assets/image/splash_screen_teeth.png",
                              ),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),

                        SizedBox(height: sh * 0.05),

                        // ================= NAME =================

                        CustomTextInputRegisterScreen(
                          controller: _nameController,
                          hintText: "Enter Your Name",
                          isNumber: false,
                          isHintText: true,
                          boarderRadius: 35,
                        ),

                        SizedBox(height: sh * 0.022),

                        // ================= EMAIL =================

                        CustomTextInputRegisterScreen(
                          controller: _emailController,
                          hintText: "Enter Your Email",
                          isNumber: false,
                          isHintText: true,
                          boarderRadius: 35,
                        ),

                        SizedBox(height: sh * 0.022),

                        // ================= AGE =================

                        Row(
                          children: [
                            Expanded(
                              flex: 4,
                              child: Text(
                                "Age",
                                style: TextStyle(
                                  fontSize: responsive(
                                    mobile: 18,
                                    tablet: 22,
                                  ),
                                  fontWeight: FontWeight.w600,
                                  color:
                                  kMainLoadingIndicatorYellowdark,
                                ),
                              ),
                            ),

                            SizedBox(width: sw * 0.03),

                            Expanded(
                              flex: 6,
                              child:
                              CustomTextInputRegisterScreen(
                                controller: _ageController,
                                hintText: "15",
                                isNumber: true,
                                isHintText: true,
                                boarderRadius: 100,
                              ),
                            ),
                          ],
                        ),

                        SizedBox(height: sh * 0.025),

                        // ================= GENDER =================

                        Row(
                          children: [
                            Expanded(
                              flex: 4,
                              child: Text(
                                "Gender",
                                style: TextStyle(
                                  fontSize: responsive(
                                    mobile: 18,
                                    tablet: 22,
                                  ),
                                  fontWeight: FontWeight.w600,
                                  color:
                                  kMainLoadingIndicatorYellowdark,
                                ),
                              ),
                            ),

                            SizedBox(width: sw * 0.03),

                            Expanded(
                              flex: 6,
                              child:
                              DropdownButtonFormField<String>(
                                initialValue: selectGender,

                                dropdownColor: Colors.white,

                                iconEnabledColor:
                                kMainLoadingIndicatorYellowdark,

                                style: TextStyle(
                                  color:
                                  kMainLoadingIndicatorYellowdark,
                                  fontWeight: FontWeight.w700,
                                  fontSize: responsive(
                                    mobile: 15,
                                    tablet: 18,
                                  ),
                                ),

                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: Colors.white
                                      .withValues(alpha: 0.03),

                                  contentPadding:
                                  EdgeInsets.symmetric(
                                    horizontal: sw * 0.04,
                                    vertical: sh * 0.018,
                                  ),

                                  enabledBorder:
                                  OutlineInputBorder(
                                    borderRadius:
                                    BorderRadius.circular(30),

                                    borderSide: BorderSide(
                                      color:
                                      kMainLoadingIndicatorYellowdark,
                                      width: 2.5,
                                    ),
                                  ),

                                  focusedBorder:
                                  OutlineInputBorder(
                                    borderRadius:
                                    BorderRadius.circular(30),

                                    borderSide: BorderSide(
                                      color:
                                      kMainLoadingIndicatorYellowdark,
                                      width: 3,
                                    ),
                                  ),
                                ),

                                hint: Text(
                                  "Select",
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: responsive(
                                      mobile: 14,
                                      tablet: 17,
                                    ),
                                  ),
                                ),

                                items: ["Male", "Female"]
                                    .map((item) {
                                  return DropdownMenuItem(
                                    value: item,
                                    child: Text(item),
                                  );
                                }).toList(),

                                onChanged: (value) {
                                  setState(() {
                                    selectGender = value;
                                  });
                                },
                              ),
                            ),
                          ],
                        ),

                        SizedBox(height: sh * 0.06),

                        // ================= BUTTON =================

                        SizedBox(
                          width: double.infinity,
                          child: CustomButtonRegister(
                            onPress: _onRegister,
                          ),
                        ),

                        SizedBox(height: sh * 0.03),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}