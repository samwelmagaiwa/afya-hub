import 'package:flutter/material.dart';

/// A field for health words or identifiers: the keyboard is told not to correct, suggest or learn what is typed.
class PrivateTextField extends StatelessWidget {
  const PrivateTextField({
    super.key,
    this.controller,
    required this.label,
    this.helper,
    this.error,
    this.maxLength,
    this.maxLines = 1,
    this.keyboardType,
    this.onChanged,
  });

  final TextEditingController? controller;
  final String label;
  final String? helper;
  final String? error;
  final int? maxLength;
  final int maxLines;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autocorrect: false,
      enableSuggestions: false,
      enableIMEPersonalizedLearning: false,
      maxLength: maxLength,
      maxLines: maxLines,
      keyboardType: keyboardType,
      onChanged: onChanged,
      decoration: InputDecoration(labelText: label, helperText: helper, helperMaxLines: 2, errorText: error),
    );
  }
}
