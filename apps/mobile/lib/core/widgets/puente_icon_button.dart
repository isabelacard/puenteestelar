import 'package:flutter/material.dart';

import '../haptics/app_haptics.dart';
import '../theme/app_colors.dart';

enum PuenteIconButtonVariant { purple, pink }

/// Square 46x46 3D icon button used for Back, Help (?), Edit, and Close (X).
class PuenteIconButton extends StatefulWidget {
  const PuenteIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.variant = PuenteIconButtonVariant.purple,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final PuenteIconButtonVariant variant;
  final String? tooltip;

  @override
  State<PuenteIconButton> createState() => _PuenteIconButtonState();
}

class _PuenteIconButtonState extends State<PuenteIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final fill = widget.variant == PuenteIconButtonVariant.pink
        ? AppColors.brandPink
        : AppColors.brandPurpleBright;
    final border = widget.variant == PuenteIconButtonVariant.pink
        ? AppColors.lavenderBg
        : AppColors.lavenderBorder;
    final offset = _pressed ? 3.0 : 0.0;

    final button = GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onPressed == null
          ? null
          : () {
              AppHaptics.buttonTap();
              widget.onPressed!();
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        width: 46,
        height: 46,
        transform: Matrix4.translationValues(0, offset, 0),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border, width: 2.5),
          boxShadow: _pressed
              ? null
              : const [
                  BoxShadow(
                    color: AppColors.shadowNight,
                    offset: Offset(0, 4),
                    blurRadius: 0,
                  ),
                ],
        ),
        child: Icon(
          widget.icon,
          color: AppColors.surfaceWhite,
          size: 22,
        ),
      ),
    );

    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip!, child: button);
    }
    return button;
  }
}
