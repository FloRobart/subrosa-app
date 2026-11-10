import 'package:flutter/material.dart';

/// Text field of a form, with an optional "required" validation.
class LabelField extends StatelessWidget {
  const LabelField({
    super.key,
    required this.controller,
    required this.label,
    this.hintText,
    this.icon,
    this.isRequired = false,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.maxLines = 1,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String label;
  final String? hintText;
  final IconData? icon;
  final bool isRequired;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final int maxLines;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      maxLines: maxLines,
      autofocus: autofocus,
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        prefixIcon: icon == null ? null : Icon(icon),
        alignLabelWithHint: maxLines > 1,
      ),
      validator: (value) {
        if (isRequired && (value?.trim().isEmpty ?? true)) {
          return 'Ce champ est obligatoire';
        }

        return null;
      },
    );
  }
}
