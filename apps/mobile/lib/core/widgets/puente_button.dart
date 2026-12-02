import 'package:flutter/material.dart';

import '../haptics/app_haptics.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Tactile 3D primary CTA button matching Figma's pink rounded button.
class PuenteButton extends StatefulWidget {
  const PuenteButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.trailingIcon,
    this.backgroundColor = AppColors.brandPink,
    this.shadowColor = AppColors.brandPinkShadow,
    this.height = 60,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? trailingIcon;
  final Color backgroundColor;
  final Color shadowColor;
  final double height;
  final bool isLoading;

  @override
  State<PuenteButton> createState() => _PuenteButtonState();
}

class _PuenteButtonState extends State<PuenteButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !widget.isLoading;
    final offset = _pressed && enabled ? 3.0 : 0.0;

    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      onTap: enabled
          ? () {
              AppHaptics.buttonTap();
              widget.onPressed!();
            }
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        height: widget.height,
        transform: Matrix4.translationValues(0, offset, 0),
        decoration: BoxDecoration(
          color: enabled
              ? widget.backgroundColor
              : widget.backgroundColor.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(20),
          boxShadow: _pressed && enabled
              ? null
              : [
                  BoxShadow(
                    color: widget.shadowColor,
                    offset: const Offset(0, 4),
                    blurRadius: 0,
                  ),
                ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.isLoading)
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.surfaceWhite,
                ),
              )
            else ...[
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.buttonLabel(),
                ),
              ),
              if (widget.trailingIcon != null) ...[
                const SizedBox(width: 10),
                Icon(
                  widget.trailingIcon,
                  color: AppColors.surfaceWhite,
                  size: 20,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
