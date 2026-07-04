import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';

class CustomTextInputRegisterScreen extends StatelessWidget {
  final TextEditingController? controller;
  final String hintText;
  final bool isNumber;
  final double borderRadius;
  final IconData? prefixIcon;

  const CustomTextInputRegisterScreen({
    super.key,
    required this.hintText,
    required this.isNumber,
    this.borderRadius = 16.0,
    this.prefixIcon,
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      inputFormatters:
          isNumber ? [FilteringTextInputFormatter.digitsOnly] : [],
      controller: controller,
      cursorRadius: const Radius.circular(100),
      style: const TextStyle(
        color: Colors.white, // Clean white text inside the input
        fontSize: 16,
        fontWeight: FontWeight.w500,
      ),
      cursorWidth: 2,
      cursorColor: kMainLoadingIndicatorYellowdark,
      cursorErrorColor: Colors.redAccent,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.08), // Translucent white for glassmorphism
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),
        labelText: hintText,
        labelStyle: TextStyle(
          color: kMainLoadingWhitContainerColor.withValues(alpha: 0.5),
          fontWeight: FontWeight.w400,
          fontSize: 15,
        ),
        floatingLabelStyle: TextStyle(
          color: kMainLoadingIndicatorYellowdark,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
        prefixIcon: prefixIcon != null
            ? Icon(
                prefixIcon,
                color: kMainLoadingIndicatorYellowdark,
                size: 22,
              )
            : null,
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.15),
            width: 1.2,
          ),
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: kMainLoadingIndicatorYellowdark,
            width: 1.8,
          ),
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        errorBorder: OutlineInputBorder(
          borderSide: const BorderSide(
            color: Colors.redAccent,
            width: 1.2,
          ),
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderSide: const BorderSide(
            color: Colors.redAccent,
            width: 1.8,
          ),
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}
