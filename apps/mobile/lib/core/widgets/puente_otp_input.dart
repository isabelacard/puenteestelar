import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Tactile 6-box OTP input styled to match Puente Estelar's card & input system.
/// Supports typing, backspace navigation, and pasting a full 6-digit code.
class PuenteOtpInput extends StatefulWidget {
  const PuenteOtpInput({
    super.key,
    this.length = 6,
    this.enabled = true,
    this.onChanged,
    this.onCompleted,
  });

  final int length;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;

  @override
  State<PuenteOtpInput> createState() => PuenteOtpInputState();
}

class PuenteOtpInputState extends State<PuenteOtpInput> {
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;
  int _focusedIndex = -1;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(widget.length, (_) => TextEditingController());
    _focusNodes = List.generate(widget.length, (index) {
      final node = FocusNode(
        onKeyEvent: (_, event) => _handleKeyEvent(index, event),
      );
      node.addListener(() {
        if (!mounted) return;
        setState(() {
          _focusedIndex = node.hasFocus
              ? index
              : (_focusedIndex == index ? -1 : _focusedIndex);
        });
      });
      return node;
    });
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get value => _controllers.map((c) => c.text).join();

  void clear() {
    for (final c in _controllers) {
      c.clear();
    }
    widget.onChanged?.call('');
    if (_focusNodes.isNotEmpty) {
      _focusNodes.first.requestFocus();
    }
  }

  KeyEventResult _handleKeyEvent(int index, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _controllers[index - 1].clear();
      _focusNodes[index - 1].requestFocus();
      _notifyValue();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _onBoxChanged(int index, String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');

    if (digits.isEmpty) {
      _controllers[index].text = '';
      _notifyValue();
      return;
    }

    // Handle paste or rapid multi-digit input across boxes.
    if (digits.length > 1) {
      final start = digits.length >= widget.length ? 0 : index;
      for (var i = 0; i < digits.length && (start + i) < widget.length; i++) {
        _controllers[start + i].text = digits[i];
      }
      final nextIndex = (start + digits.length).clamp(0, widget.length - 1);
      _focusNodes[nextIndex].requestFocus();
      _notifyValue();
      return;
    }

    _controllers[index].text = digits[0];
    _controllers[index].selection = const TextSelection.collapsed(offset: 1);

    if (index + 1 < widget.length) {
      _focusNodes[index + 1].requestFocus();
    } else {
      _focusNodes[index].unfocus();
    }

    _notifyValue();
  }

  void _notifyValue() {
    final code = value;
    widget.onChanged?.call(code);
    if (code.length == widget.length) {
      widget.onCompleted?.call(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(widget.length, (index) {
        final isFocused = _focusedIndex == index;
        final hasDigit = _controllers[index].text.isNotEmpty;
        final borderColor = isFocused
            ? AppColors.brandPink
            : (hasDigit ? AppColors.brandPurple : AppColors.inkNavy);

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              left: index == 0 ? 0 : 4,
              right: index == widget.length - 1 ? 0 : 4,
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              height: 58,
              decoration: BoxDecoration(
                color: hasDigit ? AppColors.lavenderBg : AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: borderColor,
                  width: isFocused ? 2.5 : 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: borderColor,
                    offset: const Offset(0, 2.5),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Center(
                child: TextField(
                  controller: _controllers[index],
                  focusNode: _focusNodes[index],
                  enabled: widget.enabled,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  textInputAction: index == widget.length - 1
                      ? TextInputAction.done
                      : TextInputAction.next,
                  autofillHints: index == 0
                      ? const [AutofillHints.oneTimeCode]
                      : null,
                  style: AppTypography.headingLarge(
                    color: AppColors.inkNavy,
                    fontSize: 24,
                  ),
                  cursorColor: AppColors.brandPink,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(widget.length),
                  ],
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    counterText: '',
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (v) => _onBoxChanged(index, v),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
