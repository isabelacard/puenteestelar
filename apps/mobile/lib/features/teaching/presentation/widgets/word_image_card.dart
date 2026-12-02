import 'package:flutter/material.dart';

import '../../../../core/haptics/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/word_catalog.dart';

/// Gold-bordered white word image card (`Tarjeta de imagen`) matching `Cuidador 1/2/3`.
/// Never reveals the written word text by default; provides an optional hint button
/// if the word's illustration PNG is not yet bundled.
class WordImageCard extends StatelessWidget {
  const WordImageCard({
    super.key,
    required this.word,
    required this.size,
    required this.hintRevealed,
    required this.onRevealHint,
  });

  final WordEntry word;
  final double size;
  final bool hintRevealed;
  final VoidCallback onRevealHint;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.cardGoldBorder, width: 5),
        boxShadow: const [
          BoxShadow(
            color: AppColors.brandPurple,
            offset: Offset(0, 6),
            blurRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Image.asset(
          word.imageAsset,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return _FallbackWordIllustration(
              word: word,
              hintRevealed: hintRevealed,
              onRevealHint: onRevealHint,
            );
          },
        ),
      ),
    );
  }
}

class _FallbackWordIllustration extends StatelessWidget {
  const _FallbackWordIllustration({
    required this.word,
    required this.hintRevealed,
    required this.onRevealHint,
  });

  final WordEntry word;
  final bool hintRevealed;
  final VoidCallback onRevealHint;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(
          color: AppColors.lavenderBg,
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: AppColors.surfaceWhite,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.brandPurple, width: 2.5),
                ),
                child: Icon(
                  word.fallbackIcon,
                  color: AppColors.brandPurple,
                  size: 38,
                ),
              ),
              if (hintRevealed) ...[
                const SizedBox(height: 8),
                Text(
                  word.displayWord.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTypography.badgeLabel(
                    color: AppColors.inkNavy,
                    fontSize: 15,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (!hintRevealed)
          Positioned(
            right: 8,
            bottom: 8,
            child: GestureDetector(
              onTap: () {
                AppHaptics.buttonTap();
                onRevealHint();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.brandPurple,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.visibility_rounded,
                      color: AppColors.surfaceWhite,
                      size: 12,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Pista',
                      style: AppTypography.caption(
                        color: AppColors.surfaceWhite,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
