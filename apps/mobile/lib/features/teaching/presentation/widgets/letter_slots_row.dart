import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/word_catalog.dart';

enum LetterSlotMode { dactylology, alphabet }

/// Renders `CasillasDt` (handshapes) or `CasillasAbc` (Spanish letters)
/// matching Figma nodes `1351:8208`, `1331:5271`, `1351:7117`, and `1340:5521`.
class LetterSlotsRow extends StatelessWidget {
  const LetterSlotsRow({
    super.key,
    required this.mode,
    required this.enteredLetters,
    required this.wrongIndices,
    this.animateWrong = false,
    this.onSlotTap,
  });

  final LetterSlotMode mode;
  final List<String?> enteredLetters;
  final Set<int> wrongIndices;

  /// When true, wrong slots blink and fade out (the provider clears them
  /// after [wrongFeedbackDuration]).
  final bool animateWrong;
  final ValueChanged<int>? onSlotTap;

  @override
  Widget build(BuildContext context) {
    final count = enteredLetters.length;
    if (count == 0) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 660.0;

        // Keep up to 8 letters in one clean row; split 9-12 letter words into 2 balanced rows.
        final useTwoRows = count > 8;
        final topCount = useTwoRows ? (count / 2).ceil() : count;
        final spacing = count <= 5 ? 12.0 : (count <= 8 ? 8.0 : 7.0);

        final maxPerRow = useTwoRows
            ? topCount
            : count;
        final availableSlotWidth =
            ((maxWidth - spacing * (maxPerRow - 1)) / maxPerRow)
                .clamp(40.0, 67.0);
        final slotWidth = useTwoRows
            ? availableSlotWidth.clamp(42.0, 56.0)
            : availableSlotWidth;
        final slotHeight = (slotWidth * (71.0 / 67.0)).clamp(44.0, 71.0);

        Widget buildRow(int start, int end) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = start; i < end; i++) ...[
                if (i > start) SizedBox(width: spacing),
                _LetterSlotTile(
                  mode: mode,
                  char: enteredLetters[i],
                  isWrong: wrongIndices.contains(i),
                  animateWrong: animateWrong,
                  width: slotWidth,
                  height: slotHeight,
                  onTap: enteredLetters[i] != null && onSlotTap != null
                      ? () => onSlotTap!(i)
                      : null,
                ),
              ],
            ],
          );
        }

        if (!useTwoRows) {
          return Center(child: buildRow(0, count));
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            buildRow(0, topCount),
            const SizedBox(height: 8),
            buildRow(topCount, count),
          ],
        );
      },
    );
  }
}

/// Matches `TeachingSessionNotifier.wrongLetterFeedbackDuration`.
const wrongFeedbackDuration = Duration(seconds: 5);

class _LetterSlotTile extends StatefulWidget {
  const _LetterSlotTile({
    required this.mode,
    required this.char,
    required this.isWrong,
    required this.animateWrong,
    required this.width,
    required this.height,
    this.onTap,
  });

  final LetterSlotMode mode;
  final String? char;
  final bool isWrong;
  final bool animateWrong;
  final double width;
  final double height;
  final VoidCallback? onTap;

  @override
  State<_LetterSlotTile> createState() => _LetterSlotTileState();
}

class _LetterSlotTileState extends State<_LetterSlotTile>
    with SingleTickerProviderStateMixin {
  // 3 slow blinks (~1.4s each) over the first 84%, then fade out to the empty slot.
  static const _blinkEnd = 0.84;
  static const _blinks = 3;

  // `preserve`: this blink is feedback timed against the provider's clear
  // timer, so it must keep its real duration even when the phone has
  // "remove animations" / animation scale off (Flutter would otherwise run
  // it ~20x faster and the letters would vanish before being cleared).
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: wrongFeedbackDuration,
    animationBehavior: AnimationBehavior.preserve,
  );

  bool get _shouldAnimate =>
      widget.isWrong && widget.animateWrong && widget.char != null;

  @override
  void initState() {
    super.initState();
    if (_shouldAnimate) _controller.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant _LetterSlotTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_shouldAnimate) {
      if (!_controller.isAnimating && _controller.value == 0) {
        _controller.forward(from: 0);
      }
    } else if (_controller.value != 0 || _controller.isAnimating) {
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _opacityAt(double t) {
    if (t < _blinkEnd) {
      final phase = (t / _blinkEnd) * _blinks * 2 * math.pi;
      // 1.0 -> 0.3 -> 1.0 per blink.
      return 0.65 + 0.35 * math.cos(phase);
    }
    return 1.0 - ((t - _blinkEnd) / (1 - _blinkEnd));
  }

  double get _radius => (widget.width * 0.26).clamp(11.0, 17.8);

  Widget _buildEmpty() {
    final radius = _radius;
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: CustomPaint(
        painter: _DashedRoundedRectPainter(
          color: AppColors.borderNight,
          strokeWidth: widget.width < 52 ? 2.6 : 3.4,
          radius: radius,
        ),
        child: Container(
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: AppColors.nightBg.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(radius - 1),
          ),
        ),
      ),
    );
  }

  Widget _buildFilled(String char) {
    final width = widget.width;
    final isWrong = widget.isWrong;
    final radius = _radius;
    final fill = isWrong ? AppColors.brandPink : AppColors.brandCyan;
    final letterColor = isWrong ? AppColors.surfaceWhite : AppColors.inkNavy;
    final fontSize = (width * 0.52).clamp(20.0, 34.0);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: width,
          height: widget.height,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: AppColors.inkNavy, width: 2.5),
            boxShadow: const [
              BoxShadow(
                color: AppColors.inkNavy,
                offset: Offset(0, 4),
                blurRadius: 0,
              ),
            ],
          ),
          padding: EdgeInsets.all(width * 0.10),
          child: widget.mode == LetterSlotMode.dactylology
              ? DactylologyHandGlyph(char: char)
              : Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      char.toUpperCase(),
                      style: AppTypography.displayHero(
                        color: letterColor,
                        fontSize: fontSize,
                        height: 1.0,
                      ),
                    ),
                  ),
                ),
        ),
        // `marca error` (Figma 1382:5320): 22px badge at the top-right corner.
        if (isWrong)
          Positioned(
            top: -3,
            right: -4,
            child: Container(
              width: (width * 0.33).clamp(16.0, 22.0),
              height: (width * 0.33).clamp(16.0, 22.0),
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.inkNavy, width: 2),
              ),
              child: Icon(
                Icons.close_rounded,
                color: AppColors.brandPink,
                size: (width * 0.2).clamp(10.0, 14.0),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final char = widget.char;
    if (char == null) return _buildEmpty();

    final filled = _buildFilled(char);
    if (!_shouldAnimate) {
      return GestureDetector(onTap: widget.onTap, child: filled);
    }

    // Wrong letter: blink over the empty slot, then fade away into it.
    return GestureDetector(
      onTap: widget.onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          _buildEmpty(),
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) => Opacity(
              opacity: _opacityAt(_controller.value).clamp(0.0, 1.0),
              child: child,
            ),
            child: filled,
          ),
        ],
      ),
    );
  }
}

/// Renders a dactylology handshape PNG plus the upward accent arrow for Á, É, Í, Ó, Ú.
class DactylologyHandGlyph extends StatelessWidget {
  const DactylologyHandGlyph({
    super.key,
    required this.char,
  });

  final String char;

  @override
  Widget build(BuildContext context) {
    final asset = WordCatalog.dactylologyAssetForChar(char);
    final hasAccent = WordCatalog.hasTildeAccent(char);

    if (!hasAccent) {
      return Image.asset(
        asset,
        fit: BoxFit.contain,
      );
    }

    return Row(
      children: [
        Expanded(
          child: Image.asset(
            asset,
            fit: BoxFit.contain,
          ),
        ),
        const SizedBox(width: 2),
        SizedBox(
          width: 9,
          height: double.infinity,
          child: CustomPaint(
            painter: _UpwardTildeArrowPainter(color: AppColors.inkNavy),
          ),
        ),
      ],
    );
  }
}

class _UpwardTildeArrowPainter extends CustomPainter {
  const _UpwardTildeArrowPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final cx = size.width / 2;
    final topY = size.height * 0.14;
    final bottomY = size.height * 0.86;

    canvas.drawLine(Offset(cx, bottomY), Offset(cx, topY), paint);
    final head = Path()
      ..moveTo(cx - 3.2, topY + 4.5)
      ..lineTo(cx, topY)
      ..lineTo(cx + 3.2, topY + 4.5);
    canvas.drawPath(head, paint);
  }

  @override
  bool shouldRepaint(covariant _UpwardTildeArrowPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _DashedRoundedRectPainter extends CustomPainter {
  const _DashedRoundedRectPainter({
    required this.color,
    required this.strokeWidth,
    required this.radius,
  });

  final Color color;
  final double strokeWidth;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset(strokeWidth / 2, strokeWidth / 2) &
          Size(size.width - strokeWidth, size.height - strokeWidth),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const dashLen = 6.5;
    const gapLen = 5.5;
    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dashLen).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLen + gapLen;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedRectPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.radius != radius;
  }
}
