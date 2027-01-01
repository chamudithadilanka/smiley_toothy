import 'package:flutter/material.dart';
import '../../../color_theme/profile_look.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';

class CustomDropdown extends StatefulWidget {
  final String? selectedGender;
  final ValueChanged<String?>? onChanged;
  final String hintText;
  final double borderRadius;
  final IconData? prefixIcon;

  const CustomDropdown({
    super.key,
    required this.selectedGender,
    required this.hintText,
    this.borderRadius = 16.0,
    this.prefixIcon,
    this.onChanged,
  });

  @override
  State<CustomDropdown> createState() => _CustomDropdownState();
}

class _CustomDropdownState extends State<CustomDropdown> {
  String? _currentValue;

  @override
  void initState() {
    super.initState();
    _currentValue = widget.selectedGender;
  }

  @override
  void didUpdateWidget(CustomDropdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedGender != oldWidget.selectedGender) {
      _currentValue = widget.selectedGender;
    }
  }

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: _currentValue,
      isExpanded: true,
      dropdownColor: ProfileLook.from(_currentValue).background.first,
      iconEnabledColor: kMainLoadingIndicatorYellowdark,
      iconDisabledColor: Colors.white.withValues(alpha: 0.3),
      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
        color: Colors.white,
        fontSize: 16,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white.withValues(
          alpha: 0.08,
        ), // Match text field glassmorphism
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 18,
        ),
        labelText: widget.hintText,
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
        prefixIconConstraints: const BoxConstraints(
          minWidth: 34,
          minHeight: 40,
        ),
        prefixIcon:
            widget.prefixIcon != null
                ? Icon(
                  widget.prefixIcon,
                  color: kMainLoadingIndicatorYellowdark,
                  size: 22,
                )
                : null,
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.15),
            width: 1.2,
          ),
          borderRadius: BorderRadius.circular(widget.borderRadius),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: kMainLoadingIndicatorYellowdark,
            width: 1.8,
          ),
          borderRadius: BorderRadius.circular(widget.borderRadius),
        ),
        errorBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.2),
          borderRadius: BorderRadius.circular(widget.borderRadius),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.8),
          borderRadius: BorderRadius.circular(widget.borderRadius),
        ),
      ),
      items:
          ["Male", "Female", ""].map((item) {
            return DropdownMenuItem(
              value: item,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  localization.t(
                    item.isEmpty ? 'unspecified' : item.toLowerCase(),
                  ),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            );
          }).toList(),
      onChanged: (value) {
        setState(() {
          _currentValue = value;
        });
        if (widget.onChanged != null) {
          widget.onChanged!(value);
        }
      },
    );
  }
}
