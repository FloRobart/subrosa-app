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

  static const double _lineHeight = 24;

  /// Material centers the icon of a field: beside a text of several lines, it is brought
  /// back to the first one.
  Widget _buildIcon(BuildContext context, IconData icon) {
    final lineHeight = MediaQuery.textScalerOf(context).scale(_lineHeight);

    return Padding(
      padding: EdgeInsets.only(bottom: lineHeight * (maxLines - 1)),
      child: Icon(icon),
    );
  }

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
        prefixIcon: icon == null ? null : _buildIcon(context, icon!),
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
