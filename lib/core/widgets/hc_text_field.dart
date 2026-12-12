import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/hc_colors.dart';
import '../theme/hc_motion.dart';
import '../theme/hc_typography.dart';

/// Dark, gold-edged form field used across the module.
///
/// * [obscurable] adds an animated show/hide toggle (eye cross-fades +
///   rotates) with an accessible label.
/// * Autofill hints are passed through so password managers work; wrap a
///   form in `AutofillGroup` to let the OS save new credentials.
class HcTextField extends StatefulWidget {
  const HcTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.icon,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.obscurable = false,
    this.onFieldSubmitted,
    this.onChanged,
    this.focusNode,
    this.enabled = true,
    this.maxLength,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.helper,
    this.autovalidateMode,
    this.fieldKey,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData? icon;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final bool obscurable;
  final ValueChanged<String>? onFieldSubmitted;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;
  final bool enabled;
  final int? maxLength;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final String? helper;
  final AutovalidateMode? autovalidateMode;

  /// Key placed on the inner TextFormField (handy for tests).
  final Key? fieldKey;

  @override
  State<HcTextField> createState() => _HcTextFieldState();
}

class _HcTextFieldState extends State<HcTextField> {
  late bool _obscured = widget.obscurable;

  @override
  Widget build(BuildContext context) {
    final duration = HcMotion.of(context, HcMotion.fast);

    Widget? suffix;
    if (widget.obscurable) {
      suffix = IconButton(
        tooltip: _obscured ? 'Show password' : 'Hide password',
        onPressed: () => setState(() => _obscured = !_obscured),
        icon: AnimatedSwitcher(
          duration: duration,
          transitionBuilder:
              (child, a) => RotationTransition(
                turns: Tween(begin: 0.85, end: 1.0).animate(a),
                child: FadeTransition(opacity: a, child: child),
              ),
          child: Icon(
            _obscured
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            key: ValueKey(_obscured),
          ),
        ),
      );
    }

    return TextFormField(
      key: widget.fieldKey,
      controller: widget.controller,
      focusNode: widget.focusNode,
      enabled: widget.enabled,
      validator: widget.validator,
      autovalidateMode: widget.autovalidateMode,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      autofillHints: widget.enabled ? widget.autofillHints : null,
      obscureText: _obscured,
      enableSuggestions: !widget.obscurable,
      autocorrect: false,
      maxLength: widget.maxLength,
      maxLengthEnforcement: MaxLengthEnforcement.enforced,
      textCapitalization: widget.textCapitalization,
      inputFormatters: widget.inputFormatters,
      onFieldSubmitted: widget.onFieldSubmitted,
      onChanged: widget.onChanged,
      style: HcText.bodyStrong.copyWith(fontSize: 15.5),
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        helperText: widget.helper,
        counterText: '',
        prefixIcon:
            widget.icon == null
                ? null
                : Icon(widget.icon, size: 20, color: HcColors.sand),
        suffixIcon: suffix,
      ),
    );
  }
}
