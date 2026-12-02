import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/haptics/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/alien_avatar.dart';
import '../../../characters/domain/avatar_catalog.dart';
import '../../../characters/domain/character_model.dart';
import '../../../progress/data/progress_repository.dart';
import 'teaching_modals.dart';

const _assetDir = 'assets/images/rewards';
const _cardWhite = Color(0xFFFFFEFF);
const _cardLavender = Color(0xFFD3D8FF);
const _ribbonPurple = Color(0xFFBA65FF);
const _accessoryTileBg = Color(0xFF6357BC);

/// End-of-session flow: `Completado` (1551:8742), then — only when the API
/// handed out avatar rewards — `Abre el regalo` (1563:9627) and one
/// `Nuevo accesorio` card (1563:10030) per reward.
class SessionCompleteSequence extends StatefulWidget {
  const SessionCompleteSequence({
    super.key,
    required this.levelNumber,
    required this.caregiver,
    required this.child,
    required this.isSaving,
    required this.saveErrorMessage,
    required this.rewards,
    required this.onRetrySave,
    required this.onFinish,
  });

  final int levelNumber;
  final CharacterProfile caregiver;
  final CharacterProfile child;
  final bool isSaving;
  final String? saveErrorMessage;
  final List<AvatarRewardDto> rewards;
  final VoidCallback onRetrySave;
  final VoidCallback onFinish;

  @override
  State<SessionCompleteSequence> createState() =>
      _SessionCompleteSequenceState();
}

class _SessionCompleteSequenceState extends State<SessionCompleteSequence> {
  // 0 = Completado, 1 = regalo, 2.. = one accessory card per reward.
  int _page = 0;

  void _next() {
    final lastPage = widget.rewards.isEmpty ? 0 : widget.rewards.length + 1;
    if (_page >= lastPage) {
      widget.onFinish();
    } else {
      setState(() => _page++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget card = switch (_page) {
      0 => _CompletedCard(
          levelNumber: widget.levelNumber,
          caregiver: widget.caregiver,
          child: widget.child,
          isSaving: widget.isSaving,
          saveErrorMessage: widget.saveErrorMessage,
          onRetrySave: widget.onRetrySave,
          // Wait for the save so a reward list can't arrive after we left.
          onContinue: widget.isSaving ? null : _next,
        ),
      1 => _GiftCard(onOpen: _next),
      _ => _AccessoryCard(reward: widget.rewards[_page - 2], onAccept: _next),
    };

    return ModalBackdrop(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: KeyedSubtree(key: ValueKey(_page), child: card),
      ),
    );
  }
}

/// Glow rays with the three tilted stars, as one 333×161 block (Figma
/// `Vector` rays + `Group 396/397/398`).
class _StarBurst extends StatelessWidget {
  const _StarBurst();

  static const width = 332.873;
  static const height = 161.035;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: SvgPicture.asset('$_assetDir/rays.svg')),
          _star('star_left.svg', const Offset(107.2, 77.4), 75.573, 76.011, -30),
          _star('star_right.svg', const Offset(213.1, 74.9), 75.573, 76.011,
              -23.59),
          _star('star_middle.svg', const Offset(160.1, 58.4), 97.733, 98.3,
              -25.29),
        ],
      ),
    );
  }

  Widget _star(String file, Offset center, double w, double h, double deg) {
    return Positioned(
      left: center.dx - w / 2,
      top: center.dy - h / 2,
      width: w,
      height: h,
      child: Transform.rotate(
        angle: deg * math.pi / 180,
        child: SvgPicture.asset('$_assetDir/$file', width: w, height: h),
      ),
    );
  }
}

/// White card with the lavender ledge underneath, shared by all three modals.
class _RewardCard extends StatelessWidget {
  const _RewardCard({
    required this.width,
    required this.height,
    required this.radius,
    required this.ledge,
  });

  final double width;
  final double height;
  final double radius;
  final double ledge;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(color: _cardLavender, offset: Offset(0, ledge)),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            offset: Offset(0, ledge * 2),
          ),
        ],
      ),
    );
  }
}

/// Lays out a card at ([cardLeft], [cardTop]) and the star burst at
/// [burstOffset] relative to the card, inside a box tall enough for both
/// so the backdrop's FittedBox scales them together.
class _RewardStage extends StatelessWidget {
  const _RewardStage({
    required this.cardWidth,
    required this.cardHeight,
    required this.burstOffset,
    required this.children,
    this.cardRadius = 21,
    this.ledge = 4.7,
  });

  final double cardWidth;
  final double cardHeight;
  final double cardRadius;
  final double ledge;
  final Offset burstOffset;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final cardLeft = -burstOffset.dx;
    final cardTop = -burstOffset.dy;
    return SizedBox(
      width: _StarBurst.width,
      height: cardTop + cardHeight + ledge * 2,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: cardLeft,
            top: cardTop,
            child: _RewardCard(
              width: cardWidth,
              height: cardHeight,
              radius: cardRadius,
              ledge: ledge,
            ),
          ),
          const Positioned(left: 0, top: 0, child: _StarBurst()),
          Positioned(
            left: cardLeft,
            top: cardTop,
            width: cardWidth,
            height: cardHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

/// `Completado` card (1551:8742).
class _CompletedCard extends StatelessWidget {
  const _CompletedCard({
    required this.levelNumber,
    required this.caregiver,
    required this.child,
    required this.isSaving,
    required this.saveErrorMessage,
    required this.onRetrySave,
    required this.onContinue,
  });

  final int levelNumber;
  final CharacterProfile caregiver;
  final CharacterProfile child;
  final bool isSaving;
  final String? saveErrorMessage;
  final VoidCallback onRetrySave;
  final VoidCallback? onContinue;

  static const _cardW = 257.803;
  static const _cardH = 246.081;
  static const _bandLeft = 32.4;
  static const _bandW = 193.015;

  @override
  Widget build(BuildContext context) {
    return _RewardStage(
      cardWidth: _cardW,
      cardHeight: _cardH,
      cardRadius: 28.345,
      ledge: 5.4,
      burstOffset: const Offset(-33.8, -122),
      children: [
        // Ribbon wings and folds sit under the band.
        Positioned(
          left: -10.8,
          top: -12.2,
          child: SvgPicture.asset('$_assetDir/ribbon_left.svg'),
        ),
        Positioned(
          left: 205.2,
          top: -12.2,
          child: SvgPicture.asset('$_assetDir/ribbon_right.svg'),
        ),
        Positioned(
          left: 37.8,
          top: 32.4,
          child: SvgPicture.asset('$_assetDir/ribbon_fold_left.svg'),
        ),
        Positioned(
          left: 205.2,
          top: 29.4,
          child: Transform.flip(
            flipX: true,
            child: SvgPicture.asset('$_assetDir/ribbon_fold_right.svg'),
          ),
        ),
        Positioned(
          left: _bandLeft,
          top: -32.4,
          child: _band(AppColors.inkNavy),
        ),
        Positioned(
          left: _bandLeft,
          top: -35.1,
          child: _band(_ribbonPurple),
        ),
        Positioned(
          left: _bandLeft,
          width: _bandW,
          top: -21,
          child: Column(
            children: [
              Text(
                'Nivel $levelNumber',
                style: AppTypography.headingMedium(
                  color: AppColors.lavenderBg,
                  fontSize: 12.6,
                ).copyWith(fontWeight: FontWeight.w400, height: 1.05),
              ),
              Text(
                'Completado',
                style: AppTypography.headingLarge(
                  color: AppColors.lavenderBg,
                  fontSize: 23.75,
                ).copyWith(height: 1.05),
              ),
            ],
          ),
        ),

        // The team: caregiver tilted left, child tilted right.
        Positioned(
          left: 53.5,
          top: 59.5,
          child: _tiltedAvatar(caregiver, -17.66),
        ),
        Positioned(
          left: 123.5,
          top: 65,
          child: _tiltedAvatar(child, 14.95),
        ),

        Positioned(
          left: 0,
          right: 0,
          top: 163.6,
          child: Text(
            _statusText ?? 'Son un excelente equipo',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySubtitle(
              color: saveErrorMessage != null
                  ? AppColors.brandPink
                  : AppColors.inkNavy,
              fontSize: 12.5,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 189.9,
          child: Center(
            child: saveErrorMessage != null
                ? _PinkCta(
                    label: 'Reintentar',
                    icon: Icons.refresh_rounded,
                    onTap: onRetrySave,
                  )
                : _PinkCta(
                    label: 'Continuar',
                    icon: Icons.arrow_forward_rounded,
                    onTap: onContinue,
                  ),
          ),
        ),
      ],
    );
  }

  String? get _statusText {
    if (isSaving) return 'Guardando progreso…';
    return saveErrorMessage;
  }

  Widget _band(Color color) => Container(
        width: _bandW,
        height: 68.838,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16.2),
        ),
      );

  Widget _tiltedAvatar(CharacterProfile profile, double deg) {
    return Transform.rotate(
      angle: deg * math.pi / 180,
      child: SizedBox(
        width: 84,
        height: 97,
        child: AlienAvatar(profile: profile),
      ),
    );
  }
}

/// `Abre el regalo` card (1563:9627).
class _GiftCard extends StatelessWidget {
  const _GiftCard({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return _RewardStage(
      cardWidth: 256,
      cardHeight: 235.271,
      burstOffset: const Offset(-42, -69),
      children: [
        Positioned(
          left: 71,
          top: 52,
          child: SvgPicture.asset('$_assetDir/gift.svg'),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 177,
          child: Center(
            child: _PinkCta(
              label: 'Abre el regalo',
              icon: Icons.arrow_forward_rounded,
              onTap: onOpen,
            ),
          ),
        ),
      ],
    );
  }
}

/// `Has desbloqueado un nuevo accesorio` card (1563:10030).
class _AccessoryCard extends StatelessWidget {
  const _AccessoryCard({required this.reward, required this.onAccept});

  final AvatarRewardDto reward;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    return _RewardStage(
      cardWidth: 256,
      cardHeight: 245.074,
      burstOffset: const Offset(-42, -69),
      children: [
        Positioned(
          left: 75,
          top: 46.5,
          child: Container(
            width: 100,
            height: 92,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _accessoryTileBg,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.borderNight, width: 2.5),
              boxShadow: const [
                BoxShadow(color: AppColors.shadowNight, offset: Offset(0, 5)),
              ],
            ),
            child: _RewardPreview(reward: reward),
          ),
        ),
        Positioned(
          left: 56,
          width: 138,
          top: 155.5,
          child: Text(
            'Has desbloqueado un nuevo accesorio',
            textAlign: TextAlign.center,
            maxLines: 2,
            style: AppTypography.bodySubtitle(
              color: AppColors.inkNavy,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ).copyWith(height: 1.1),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 189.5,
          child: Center(
            child: _PinkCta(
              label: 'Aceptar',
              icon: Icons.check_rounded,
              onTap: onAccept,
            ),
          ),
        ),
      ],
    );
  }
}

/// Artwork of the unlocked avatar piece, falling back to a gift icon.
class _RewardPreview extends StatelessWidget {
  const _RewardPreview({required this.reward});

  final AvatarRewardDto reward;

  @override
  Widget build(BuildContext context) {
    final slot =
        AvatarSlot.values.where((s) => s.name == reward.slot).firstOrNull;
    final spec = slot == null
        ? null
        : AvatarCatalog.itemsForSlot(slot)
            .where((item) => item.index == reward.index)
            .firstOrNull;
    if (spec == null) {
      return const Icon(
        Icons.card_giftcard_rounded,
        color: AppColors.lavenderBg,
        size: 40,
      );
    }
    return Image.asset(spec.assetPath, fit: BoxFit.contain);
  }
}

/// Pink `Botón` from the reward cards: flat fill with a darker bottom lip.
class _PinkCta extends StatelessWidget {
  const _PinkCta({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap == null
          ? null
          : () {
              AppHaptics.buttonTap();
              onTap!();
            },
      child: AnimatedOpacity(
        opacity: enabled ? 1 : 0.55,
        duration: const Duration(milliseconds: 160),
        child: Container(
          height: 39,
          decoration: BoxDecoration(
            color: AppColors.brandPinkShadow,
            borderRadius: BorderRadius.circular(14.156),
          ),
          padding: const EdgeInsets.only(bottom: 3.2),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 15.4),
            decoration: BoxDecoration(
              color: AppColors.brandPink,
              borderRadius: BorderRadius.circular(14.156),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: AppTypography.headingMedium(
                    color: AppColors.surfaceWhite,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(icon, color: AppColors.surfaceWhite, size: 14),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
