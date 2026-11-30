import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// White rounded input field with a left lavender icon chip matching Figma's Campo component.
class PuenteTextField extends StatefulWidget {
  const PuenteTextField({
    super.key,
    required this.icon,
    required this.hintText,
    this.controller,
    this.initialValue,
    this.onChanged,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.validator,
  });

  final IconData icon;
  final String hintText;
  final TextEditingController? controller;
  final String? initialValue;
  final ValueChanged<String>? onChanged;
  final bool obscureText;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final String? Function(String?)? validator;

  @override
  State<PuenteTextField> createState() => _PuenteTextFieldState();
}

class _PuenteTextFieldState extends State<PuenteTextField> {
  late bool _obscured;

  @override
  void initState() {
    super.initState();
    _obscured = widget.obscureText;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.inkNavy, width: 2),
        boxShadow: const [
          BoxShadow(
            color: AppColors.inkNavy,
            offset: Offset(0, 2),
            blurRadius: 0,
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.lavenderBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              widget.icon,
              color: AppColors.inkNavy,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextFormField(
              controller: widget.controller,
              initialValue: widget.controller == null ? widget.initialValue : null,
              onChanged: widget.onChanged,
              obscureText: _obscured,
              obscuringCharacter: '●',
              keyboardType: widget.keyboardType,
              textInputAction: widget.textInputAction,
              validator: widget.validator,
              style: AppTypography.inputText(color: AppColors.inkNavy),
              decoration: InputDecoration(
                hintText: widget.hintText,
                hintStyle: AppTypography.inputText(color: AppColors.textSoft),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          if (widget.obscureText)
            IconButton(
              onPressed: () => setState(() => _obscured = !_obscured),
              icon: Icon(
                _obscured ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: AppColors.textSoft,
                size: 20,
              ),
            ),
        ],
      ),
    );
  }
}
