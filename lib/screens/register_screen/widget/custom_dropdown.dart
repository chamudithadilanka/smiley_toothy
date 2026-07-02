import 'package:flutter/material.dart';

class CustomDropdown extends StatefulWidget {
  final String? selectedGender;
  final ValueChanged<String?>? onChanged;

  const CustomDropdown({
    super.key,
    required this.selectedGender,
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
      hint: const Text("Select"),
      items: ["Male", "Female"].map((item) {
        return DropdownMenuItem(
          value: item,
          child: Text(item),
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
