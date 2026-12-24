import 'package:flutter/material.dart';


class AppTextField extends StatefulWidget {//da constructor with named parameters
  const AppTextField({
    super.key,
    required this.controller,
    required this.hint,//al bta3 al bttktb gwa al textfield
    this.icon,
    this.prefix,
    this.isPassword = false,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.validator,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final IconData? icon;
  final Widget? prefix;
  final bool isPassword;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onSubmitted;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _obscure = true;//password initial state is hidden keda keda

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: widget.isPassword && _obscure,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      textCapitalization: widget.textCapitalization,
      validator: widget.validator,
      onFieldSubmitted: widget.onSubmitted,
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        hintText: widget.hint,
        prefixIcon: widget.prefix ??   //prefixicon al btzhr abl text fel awel ?? means use right side instead
            (widget.icon == null ? null : Icon(widget.icon, size: 20)), //??condition ? a(true):b(false)
        suffixIcon: widget.isPassword  //sufix al btzhr baad text f akher
            ? IconButton(
                icon: Icon(
                  _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 20,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              )
            : null,
      ),
    );
  }
}
