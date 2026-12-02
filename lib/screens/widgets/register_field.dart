import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:transdelivery/theme/app_widgets.dart';

/// Campo dos cadastros: rótulo acima do campo (AppField) e visual do tema.
class RegisterField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final bool obscureText;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final String? Function(String?)? validator;
  final String? defaultErrorMessage;

  const RegisterField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.obscureText = false,
    this.inputFormatters,
    this.onChanged,
    this.validator,
    this.defaultErrorMessage = 'Campo obrigatorio',
  });

  @override
  Widget build(BuildContext context) {
    return AppField(
      label: label,
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        obscureText: obscureText,
        inputFormatters: inputFormatters,
        onChanged: onChanged,
        decoration: InputDecoration(prefixIcon: Icon(icon)),
        validator:
            validator ??
            (value) {
              if (value == null || value.trim().isEmpty) {
                return defaultErrorMessage;
              }
              return null;
            },
      ),
    );
  }
}
