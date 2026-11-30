import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// Big lavender step title; scales down instead of wrapping on narrow screens.
class StepTitle extends StatelessWidget {
  const StepTitle(this.text, {super.key, required this.fontSize});

  final String text;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 400;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        textAlign: TextAlign.center,
        maxLines: 1,
        style: AppTypography.displayHero(
          color: AppColors.lavenderBg,
          fontSize: compact ? fontSize * 0.85 : fontSize,
        ),
      ),
    );
  }
}

/// Takes the leftover height of a step column and scales the Figma-sized
/// [child] down (never up) so it fits any screen without overflowing.
class FitSlot extends StatelessWidget {
  const FitSlot({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Center(
          child: FittedBox(fit: BoxFit.scaleDown, child: child),
        ),
      ),
    );
  }
}

/// Row of action pills that shrinks as a whole when the width is tight.
class ScaleDownRow extends StatelessWidget {
  const ScaleDownRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}
