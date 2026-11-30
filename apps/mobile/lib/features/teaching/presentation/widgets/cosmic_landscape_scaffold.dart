import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../../core/orientation_lock.dart';
import '../../../../core/theme/app_colors.dart';

/// Landscape 852x393 cosmic scaffold matching the 15 Modo Enseñanza Figma screens.
/// Locks landscape on mobile devices and centers a responsive 852x393 stage on web/desktop.
class CosmicLandscapeScaffold extends StatefulWidget {
  const CosmicLandscapeScaffold({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  State<CosmicLandscapeScaffold> createState() =>
      _CosmicLandscapeScaffoldState();
}

class _CosmicLandscapeScaffoldState extends State<CosmicLandscapeScaffold> {
  static bool get _isPhone =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  bool _reapplyScheduled = false;

  @override
  void initState() {
    super.initState();
    OrientationLock.acquireLandscape();
  }

  @override
  void dispose() {
    OrientationLock.releaseLandscape();
    super.dispose();
  }

  /// If the OS hasn't rotated yet (or ignored the first request), ask again.
  void _reapplyLandscapeSoon() {
    if (_reapplyScheduled) return;
    _reapplyScheduled = true;
    Future<void>.delayed(const Duration(milliseconds: 250), () {
      _reapplyScheduled = false;
      if (mounted) OrientationLock.apply();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cosmicBgOuter,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isPortrait = constraints.maxHeight > constraints.maxWidth;
          // Phones always get the full-screen stage; the boxed 852x393 stage
          // is only for web/desktop. Before, a phone still in portrait (first
          // frame of the rotation) fell into the boxed branch and looked tiny.
          final isWideDesktop = !_isPhone &&
              (constraints.maxWidth > 920 || constraints.maxHeight > 520);

          final stage = Stack(
            fit: StackFit.expand,
            children: [
              const Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _LandscapeCosmicSkyPainter(),
                  ),
                ),
              ),
              Positioned.fill(child: widget.child),
            ],
          );

          if (_isPhone && isPortrait) {
            // Still portrait: keep the stage full-size (rotated) while the
            // OS finishes rotating, and re-request landscape just in case.
            _reapplyLandscapeSoon();
            return Container(
              color: AppColors.cosmicBg,
              child: SafeArea(child: RotatedBox(quarterTurns: 1, child: stage)),
            );
          }

          if (!isWideDesktop) {
            return Container(
              color: AppColors.cosmicBg,
              child: SafeArea(child: stage),
            );
          }

          return Container(
            color: AppColors.cosmicBgOuter,
            alignment: Alignment.center,
            padding: const EdgeInsets.all(16),
            child: FittedBox(
              fit: BoxFit.contain,
              child: Container(
                width: 852,
                height: 393,
                decoration: BoxDecoration(
                  color: AppColors.cosmicBg,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppColors.borderNight.withValues(alpha: 0.45),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.5),
                      blurRadius: 36,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: stage,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LandscapeCosmicSkyPainter extends CustomPainter {
  const _LandscapeCosmicSkyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.cosmicBg);

    final wavePaint = Paint()..color = AppColors.cosmicWave;

    // Top-left organic wave
    final topLeft = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.28, 0)
      ..cubicTo(
        size.width * 0.22,
        size.height * 0.24,
        size.width * 0.14,
        size.height * 0.28,
        size.width * 0.05,
        size.height * 0.22,
      )
      ..cubicTo(
        size.width * 0.02,
        size.height * 0.19,
        0,
        size.height * 0.25,
        0,
        size.height * 0.34,
      )
      ..close();
    canvas.drawPath(topLeft, wavePaint);

    // Top-right organic wave
    final topRight = Path()
      ..moveTo(size.width * 0.76, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.35)
      ..cubicTo(
        size.width * 0.87,
        size.height * 0.36,
        size.width * 0.82,
        size.height * 0.21,
        size.width * 0.78,
        size.height * 0.12,
      )
      ..close();
    canvas.drawPath(topRight, wavePaint);

    // Bottom-left organic wave
    final bottomLeft = Path()
      ..moveTo(size.width * 0.06, size.height)
      ..cubicTo(
        size.width * 0.14,
        size.height * 0.73,
        size.width * 0.32,
        size.height * 0.70,
        size.width * 0.30,
        size.height * 0.90,
      )
      ..lineTo(size.width * 0.27, size.height)
      ..close();
    canvas.drawPath(bottomLeft, wavePaint);

    // Bottom-right organic wave
    final bottomRight = Path()
      ..moveTo(size.width * 0.82, size.height)
      ..cubicTo(
        size.width * 0.80,
        size.height * 0.72,
        size.width * 0.88,
        size.height * 0.62,
        size.width,
        size.height * 0.74,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(bottomRight, wavePaint);

    // Deterministic estrellitas (node 1256:6059)
    final rand = math.Random(1256);
    final starPaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 32; i++) {
      final x = rand.nextDouble() * size.width;
      final y = rand.nextDouble() * size.height;
      final r = 0.8 + rand.nextDouble() * 1.3;
      final alpha = 0.25 + rand.nextDouble() * 0.65;
      starPaint.color = AppColors.surfaceWhite.withValues(alpha: alpha);
      canvas.drawCircle(Offset(x, y), r, starPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
