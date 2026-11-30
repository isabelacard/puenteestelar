import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Centers the 393x852 mobile layout cleanly on wide web/desktop viewports
/// while remaining edge-to-edge on mobile devices.
class ResponsiveMobileFrame extends StatelessWidget {
  const ResponsiveMobileFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // The widget tree must have the same shape in narrow and wide layouts.
    // Otherwise rotating the phone (e.g. into fullscreen video) crosses the
    // 500px breakpoint, Flutter rebuilds the subtree from scratch and every
    // State below (video players, forms, scroll positions) is lost.
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 500;
        return ColoredBox(
          color: wide ? AppColors.cosmicBgOuter : Colors.transparent,
          child: Align(
            alignment: Alignment.center,
            child: SizedBox(
              width: wide ? 430 : constraints.maxWidth,
              height: constraints.maxHeight,
              child: DecoratedBox(
                decoration: wide
                    ? BoxDecoration(
                        color: AppColors.cosmicBg,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.45),
                            blurRadius: 32,
                            spreadRadius: 4,
                          ),
                        ],
                      )
                    : const BoxDecoration(),
                child: ClipRect(
                  clipBehavior: wide ? Clip.hardEdge : Clip.none,
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Cosmic night sky background with organic nebula waves and deterministic stars.
class CosmicScaffold extends StatelessWidget {
  const CosmicScaffold({
    super.key,
    required this.body,
    this.extendBody = false,
  });

  final Widget body;
  final bool extendBody;

  @override
  Widget build(BuildContext context) {
    return ResponsiveMobileFrame(
      child: Scaffold(
        backgroundColor: AppColors.cosmicBg,
        extendBody: extendBody,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(painter: _CosmicSkyPainter()),
              ),
            ),
            Positioned.fill(child: body),
          ],
        ),
      ),
    );
  }
}

class _CosmicSkyPainter extends CustomPainter {
  const _CosmicSkyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = AppColors.cosmicBg;
    canvas.drawRect(Offset.zero & size, bgPaint);

    final wavePaint = Paint()..color = AppColors.cosmicWave;

    // Top-right organic wave
    final topRight = Path()
      ..moveTo(size.width * 0.55, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.27)
      ..cubicTo(
        size.width * 0.72,
        size.height * 0.25,
        size.width * 0.78,
        size.height * 0.14,
        size.width * 0.62,
        size.height * 0.10,
      )
      ..cubicTo(
        size.width * 0.50,
        size.height * 0.07,
        size.width * 0.54,
        size.height * 0.02,
        size.width * 0.55,
        0,
      )
      ..close();
    canvas.drawPath(topRight, wavePaint);

    // Mid-left organic wave
    final midLeft = Path()
      ..moveTo(0, size.height * 0.33)
      ..cubicTo(
        size.width * 0.24,
        size.height * 0.34,
        size.width * 0.42,
        size.height * 0.44,
        size.width * 0.25,
        size.height * 0.55,
      )
      ..cubicTo(
        size.width * 0.14,
        size.height * 0.62,
        size.width * 0.05,
        size.height * 0.58,
        0,
        size.height * 0.59,
      )
      ..close();
    canvas.drawPath(midLeft, wavePaint);

    // Bottom-left organic wave
    final bottomLeft = Path()
      ..moveTo(0, size.height * 0.81)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.79,
        size.width * 0.46,
        size.height * 0.90,
        size.width * 0.38,
        size.height,
      )
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(bottomLeft, wavePaint);

    // Bottom-right organic wave
    final bottomRight = Path()
      ..moveTo(size.width, size.height * 0.74)
      ..cubicTo(
        size.width * 0.75,
        size.height * 0.78,
        size.width * 0.64,
        size.height * 0.91,
        size.width * 0.76,
        size.height,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(bottomRight, wavePaint);

    // Deterministic stars matching Figma estrellitas
    final rand = math.Random(42);
    final starPaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 34; i++) {
      final x = rand.nextDouble() * size.width;
      final y = rand.nextDouble() * size.height;
      final r = 0.8 + rand.nextDouble() * 1.4;
      final alpha = 0.28 + rand.nextDouble() * 0.62;
      starPaint.color = AppColors.surfaceWhite.withValues(alpha: alpha);
      canvas.drawCircle(Offset(x, y), r, starPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
