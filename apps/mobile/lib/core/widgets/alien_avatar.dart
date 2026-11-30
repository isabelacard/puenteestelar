import 'package:flutter/material.dart';

import '../../features/characters/domain/avatar_catalog.dart';
import '../../features/characters/domain/character_model.dart';

/// Builds an outline-preserving color matrix filter that maps each hair PNG's
/// native fill tone (purple or blue) to [targetColor] while keeping the dark
/// navy outline (`#12248F`).
ColorFilter buildHairColorFilter({
  required Color targetColor,
  required bool isBackHair,
  required int assetIndex,
}) {
  const backCalibration = <(double, double)>[
    (0.212, 1.125), // back_hair_1
    (0.212, 1.125), // back_hair_2
    (0.212, 1.125), // back_hair_3
    (0.047, 0.808), // back_hair_4
    (0.047, 0.808), // back_hair_5
    (0.047, 0.808), // back_hair_6
    (0.047, 0.808), // back_hair_7
    (0.047, 0.925), // back_hair_8
    (0.047, 0.808), // back_hair_9
    (0.047, 0.808), // back_hair_10
    (0.047, 0.808), // back_hair_11
    (0.047, 0.808), // back_hair_12
    (0.047, 0.808), // back_hair_13
    (0.047, 0.808), // back_hair_14
    (0.047, 0.808), // back_hair_15
    (0.047, 0.808), // back_hair_16
  ];
  const frontCalibration = <(double, double)>[
    (0.212, 1.125), // hair_1
    (0.212, 0.620), // hair_2
    (0.212, 1.125), // hair_3
    (0.251, 0.690), // hair_4
    (0.212, 1.125), // hair_5
    (0.251, 0.620), // hair_6
    (0.047, 0.925), // hair_7
    (0.047, 0.925), // hair_8
    (0.047, 0.925), // hair_9
    (0.047, 0.925), // hair_10
    (0.047, 0.925), // hair_11
    (0.047, 0.808), // hair_12
    (0.047, 0.808), // hair_13
    (0.047, 0.808), // hair_14
    (0.047, 0.808), // hair_15
    (0.047, 0.808), // hair_16
  ];

  final table = isBackHair ? backCalibration : frontCalibration;
  final (uO, uF) = table[assetIndex.clamp(0, table.length - 1)];

  const oR = 18 / 255.0;
  const oG = 36 / 255.0;
  const oB = 143 / 255.0;

  final k = 1.0 / (uF - uO);
  final c0 = -uO * k;
  final dR = targetColor.r - oR;
  final dG = targetColor.g - oG;
  final dB = targetColor.b - oB;

  return ColorFilter.matrix(<double>[
    k * dR, k * dR, 0, 0, 255.0 * (oR + c0 * dR),
    k * dG, k * dG, 0, 0, 255.0 * (oG + c0 * dG),
    k * dB, k * dB, 0, 0, 255.0 * (oB + c0 * dB),
    0, 0, 0, 1, 0,
  ]);
}

/// Scale-independent layered character renderer composing 10 layers:
/// 1. Back hair (`back_hair_1..16.png`, tinted + optional untinted accessory)
/// 2. Official Figma alien body (arms, feet/shoes, torso)
/// 3. Optional custom shoes (`shoes_1..3.png`)
/// 4. Optional bottom (`bottom_1..7.png`, `outfit_1.png`, hidden when wearing full dress)
/// 5. Optional top or full dress (`top_1..6.png`, `outfit_2..6.png`)
/// 6. Official Figma alien head (antennae, head silhouette)
/// 7. Mouth (`mouth_1..24.png`)
/// 8. Eyes (`eyes_1..11.png`)
/// 9. Front hair / bangs (`hair_1..16.png`, tinted + optional untinted accessory)
/// 10. Optional extra / cap (`extra_1.png`)
class AlienAvatar extends StatelessWidget {
  const AlienAvatar({
    super.key,
    required this.profile,
    this.headOnly = false,
  });

  final CharacterProfile profile;
  final bool headOnly;

  @override
  Widget build(BuildContext context) {
    const canvasWidth = 160.0;
    final canvasHeight = headOnly ? 152.0 : 184.0;
    final skinColor = CharacterSkinPalette.colorAt(profile.selectedColorIndex);
    final hairColor =
        CharacterHairPalette.colorAt(profile.selectedHairColorIndex);

    final backHairSpec = profile.selectedBackHairIndex >= 0
        ? AvatarCatalog.backHairs[profile.selectedBackHairIndex
            .clamp(0, AvatarCatalog.backHairs.length - 1)]
        : null;
    final frontHairSpec = profile.selectedHairIndex >= 0
        ? AvatarCatalog.frontHairs[profile.selectedHairIndex
            .clamp(0, AvatarCatalog.frontHairs.length - 1)]
        : null;
    final topSpec = profile.selectedOutfitIndex >= 0
        ? AvatarCatalog.tops[
            profile.selectedOutfitIndex.clamp(0, AvatarCatalog.tops.length - 1)]
        : null;
    final bottomSpec = profile.selectedBottomIndex >= 0
        ? AvatarCatalog.bottoms[profile.selectedBottomIndex
            .clamp(0, AvatarCatalog.bottoms.length - 1)]
        : null;
    final shoesSpec = profile.selectedShoesIndex >= 0
        ? AvatarCatalog.shoes[profile.selectedShoesIndex
            .clamp(0, AvatarCatalog.shoes.length - 1)]
        : null;
    final extraSpec = profile.selectedAccessoryIndex >= 0
        ? AvatarCatalog.accessories[profile.selectedAccessoryIndex
            .clamp(0, AvatarCatalog.accessories.length - 1)]
        : null;
    final eyesSpec = AvatarCatalog.eyes[
        profile.selectedEyesIndex.clamp(0, AvatarCatalog.eyes.length - 1)];
    final mouthSpec = AvatarCatalog.mouths[
        profile.selectedMouthIndex.clamp(0, AvatarCatalog.mouths.length - 1)];

    final isWearingFullDress = topSpec?.isFullDress ?? false;

    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: canvasWidth,
        height: canvasHeight,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // 1. Back hair behind head (optional)
            if (backHairSpec != null)
              Positioned.fromRect(
                rect: backHairSpec.renderRect ??
                    const Rect.fromLTWH(0, 14, 160, 142),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColorFiltered(
                      colorFilter: buildHairColorFilter(
                        targetColor: hairColor,
                        isBackHair: true,
                        assetIndex: backHairSpec.index,
                      ),
                      child: Image.asset(
                        backHairSpec.assetPath,
                        fit: BoxFit.contain,
                      ),
                    ),
                    if (backHairSpec.accessoryOverlayPath != null)
                      Image.asset(
                        backHairSpec.accessoryOverlayPath!,
                        fit: BoxFit.contain,
                      ),
                  ],
                ),
              ),

            // 2. Official Figma alien body (arms, feet/shoes, torso)
            if (!headOnly)
              Positioned.fill(
                child: CustomPaint(
                  painter: _AlienBodyPainter(
                    role: profile.role,
                    skinColor: skinColor,
                    showArms: topSpec == null,
                    showDefaultShoes: shoesSpec == null,
                  ),
                ),
              ),

            // 3. Custom shoes (optional)
            if (!headOnly && shoesSpec != null)
              Positioned.fromRect(
                rect: shoesSpec.renderRect ?? const Rect.fromLTWH(61, 165, 38, 17),
                child: Image.asset(
                  shoesSpec.assetPath,
                  fit: BoxFit.contain,
                  alignment: Alignment.topCenter,
                ),
              ),

            // 4. Bottom / skirt / shorts (behind top, hidden if wearing a full dress)
            if (!headOnly && bottomSpec != null && !isWearingFullDress)
              Positioned.fromRect(
                rect: bottomSpec.renderRect ?? const Rect.fromLTWH(49, 151, 62, 24),
                child: Image.asset(
                  bottomSpec.assetPath,
                  fit: BoxFit.contain,
                  alignment: Alignment.topCenter,
                ),
              ),

            // 5. Top / dress layer (above bottom, behind chin)
            if (!headOnly && topSpec != null)
              Positioned.fromRect(
                rect: topSpec.renderRect ?? const Rect.fromLTWH(44, 134, 72, 31),
                child: Image.asset(
                  topSpec.assetPath,
                  fit: BoxFit.contain,
                  alignment: Alignment.topCenter,
                ),
              ),

            // 6. Official Figma alien head (antennae, head silhouette)
            Positioned.fill(
              child: CustomPaint(
                painter: _AlienHeadPainter(
                  skinColor: skinColor,
                ),
              ),
            ),

            // 7. Mouth layer
            Positioned(
              left: 62,
              top: 117,
              width: 36,
              height: 20,
              child: Image.asset(
                mouthSpec.assetPath,
                fit: BoxFit.contain,
              ),
            ),

            // 8. Eyes layer
            Positioned(
              left: 31,
              top: 82,
              width: 98,
              height: 35,
              child: Image.asset(
                eyesSpec.assetPath,
                fit: BoxFit.contain,
              ),
            ),

            // 9. Front hair / bangs (optional)
            if (frontHairSpec != null)
              Positioned(
                left: 5,
                top: 4,
                width: 150,
                height: 120,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColorFiltered(
                      colorFilter: buildHairColorFilter(
                        targetColor: hairColor,
                        isBackHair: false,
                        assetIndex: frontHairSpec.index,
                      ),
                      child: Image.asset(
                        frontHairSpec.assetPath,
                        fit: BoxFit.contain,
                      ),
                    ),
                    if (frontHairSpec.accessoryOverlayPath != null)
                      Image.asset(
                        frontHairSpec.accessoryOverlayPath!,
                        fit: BoxFit.contain,
                      ),
                  ],
                ),
              ),

            // 10. Extra / cap accessory (optional, visible in both full and headOnly)
            if (extraSpec != null)
              Positioned.fromRect(
                rect: extraSpec.renderRect ?? const Rect.fromLTWH(40, 12, 80, 50),
                child: Image.asset(
                  extraSpec.assetPath,
                  fit: BoxFit.contain,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

final _svgPathTokenRe = RegExp(r'[MLCZ]|-?\d*\.?\d+(?:[eE][+-]?\d+)?');

/// Parses an SVG path string containing `M`, `L`, `C`, and `Z` commands.
Path _parseSimpleSvgPath(String d) {
  final tokens = _svgPathTokenRe.allMatches(d).map((m) => m.group(0)!).toList();
  final path = Path();
  var i = 0;
  var cmd = '';

  bool isCommand(String token) =>
      token == 'M' || token == 'L' || token == 'C' || token == 'Z';

  while (i < tokens.length) {
    if (isCommand(tokens[i])) {
      cmd = tokens[i++];
      if (cmd == 'Z') {
        path.close();
        continue;
      }
    }

    switch (cmd) {
      case 'M':
        if (i + 1 >= tokens.length) return path;
        path.moveTo(double.parse(tokens[i]), double.parse(tokens[i + 1]));
        i += 2;
        cmd = 'L';
      case 'L':
        if (i + 1 >= tokens.length) return path;
        path.lineTo(double.parse(tokens[i]), double.parse(tokens[i + 1]));
        i += 2;
      case 'C':
        if (i + 5 >= tokens.length) return path;
        path.cubicTo(
          double.parse(tokens[i]),
          double.parse(tokens[i + 1]),
          double.parse(tokens[i + 2]),
          double.parse(tokens[i + 3]),
          double.parse(tokens[i + 4]),
          double.parse(tokens[i + 5]),
        );
        i += 6;
      default:
        i++;
    }
  }
  return path;
}

/// Official Figma vector character paths (`1228:4211`, viewBox `118.515 x 160.844`).
abstract final class _FigmaAlienPaths {
  static final Path outline = _parseSimpleSvgPath(
    'M18.6185 0.135412C19.2547 0.049363 20.157 0.0397203 20.797 0.0948954C32.4489 1.09882 35.103 13.8084 25.7283 20.2775C27.1915 23.7678 28.6762 27.2492 30.1823 30.7212C31.3881 30.1329 32.8241 29.5069 34.082 29.0207C52.6595 21.8402 70.1553 22.6936 88.2514 30.6827L92.6549 20.2652C89.0589 17.954 86.5696 13.8317 86.9754 9.47267C87.2407 6.79272 88.5762 4.33325 90.6805 2.6518C96.8556 -2.36401 107.086 0.283182 111.571 6.24567C113.511 8.82475 114.805 11.28 114.386 14.6283C114.087 17.0151 112.785 19.1676 110.911 20.6714C107.684 23.0765 104.393 23.3917 100.577 22.9319C99.1363 26.8069 97.3408 31.0396 95.7506 34.8768C114.506 48.2886 124.716 77.1488 114.314 98.7372C113.039 101.382 111.009 103.712 109.314 106.077C108.974 106.55 108.98 108.442 108.784 109.066C106.605 120.002 94.5095 124.57 84.9579 127.142C80.9554 128.063 77.9747 128.552 73.8814 128.992C74.6132 129.384 75.7761 130.257 76.475 130.818C79.448 133.251 83.2064 136.073 84.8771 139.603C86.3995 142.821 84.6423 146.467 81.3895 147.699C79.2829 148.498 77.8272 148.311 75.8045 147.456C76.1817 151.059 75.5829 154.225 73.7151 157.366C72.8015 158.922 71.6662 160.127 69.8214 160.51C64.5727 161.598 61.5265 159.72 60.3178 154.507L58.3682 154.498C57.5728 158.518 55.3249 160.977 51.0958 160.755C47.731 160.579 46.2178 159.412 44.6463 156.487C43.047 153.511 42.7358 151.2 42.8427 147.889C39.8334 149.357 36.2737 148.78 34.341 145.907C33.4368 144.588 33.117 142.954 33.4574 141.393C34.3534 137.151 40.8521 131.457 44.4749 129.067C43.0391 128.845 41.5678 128.701 40.164 128.499C31.5716 127.261 18.4621 123.373 13.0205 116.264C11.3363 114.041 10.1774 111.466 9.6312 108.733C9.54234 108.288 9.38431 106.551 9.22834 106.313C7.80064 104.133 6.08509 102.241 4.83464 99.9244C0.551898 91.9877 -0.714322 81.9357 0.458673 73.0785C1.54655 64.4195 4.62377 56.1298 9.44954 48.8582C13.2363 43.0854 17.1577 39.1108 22.6308 34.9194C20.9786 30.9537 19.3723 26.9691 17.8122 22.9662L17.3438 23.0224C13.7918 23.4294 10.1346 22.9373 7.2683 20.6201C5.40267 19.0921 4.23148 16.8767 4.01935 14.4744C3.61398 10.2518 6.50569 6.0902 9.67548 3.58701C12.3532 1.47242 15.2348 0.436515 18.6185 0.135412Z',
  );
  static final Path headFill = _parseSimpleSvgPath(
    'M56.0781 26.9876C65.4514 26.3926 78.6338 29.3104 87.1407 33.2972C86.3875 35.1476 85.2338 37.4179 85.9779 39.4291C86.7568 41.5348 89.4102 42.4291 91.4245 41.6207C93.2841 40.8742 93.8168 39.1296 94.5521 37.4556C95.9546 38.4831 97.2939 39.5942 98.5626 40.7832C108.546 50.0033 114.897 64.1742 115.543 77.7185C115.864 84.4453 114.352 93.4043 110.768 99.1213C109.473 101.188 107.907 102.995 106.68 105.048C106.444 105.444 106.382 107.006 106.266 107.619C105.713 110.597 104.32 113.353 102.25 115.563C99.6218 118.375 95.9224 120.065 92.3982 121.473C83.0961 125.192 72.1476 126.656 62.1394 126.979C55.9531 127.29 48.8776 126.821 42.7522 126.068C36.6286 125.316 31.026 123.769 25.3768 121.312C22.8966 120.238 20.1651 119.024 18.0292 117.349C15.0633 115.023 12.8118 111.394 12.1489 107.677C12.0112 106.905 12.0576 105.695 11.7096 105.016C11.1298 103.883 10.2526 102.806 9.49484 101.783C8.68526 100.703 7.94758 99.5713 7.28671 98.3941C5.82142 95.7561 5.22929 93.9115 4.3915 91.094C2.54194 84.8747 2.36975 78.9853 3.28568 72.5708C5.15764 58.5941 12.5517 45.9502 23.815 37.4654C24.4837 38.9714 25.0815 40.7755 26.6667 41.5293C29.5947 42.9218 33.1049 40.7537 32.6052 37.3786C32.3806 35.8608 31.7839 34.6774 31.2591 33.2488C38.7898 29.6612 47.7807 27.5681 56.0781 26.9876Z',
  );
  static final Path bodyFill = _parseSimpleSvgPath(
    'M49.2608 129.445C50.2795 129.444 51.7475 129.571 52.8153 129.62C54.8401 129.716 56.8669 129.768 58.8939 129.775C62.5104 129.796 65.6251 129.516 69.1388 129.413C69.9432 129.853 70.7212 130.345 71.4983 130.83C74.3889 132.634 81.8285 138.143 82.5185 141.435C82.6868 142.241 82.5543 143.057 82.0899 143.745C81.5209 144.589 80.4182 145.198 79.4227 145.34C77.8598 145.562 75.9152 144.532 75.0594 143.199C74.564 142.429 74.3239 141.194 74.0245 140.315C73.4768 138.704 71.9634 134.673 70.6156 133.695C70.3713 133.518 70.1648 133.454 69.8603 133.501C69.2016 133.863 69.0935 134.489 69.3305 135.156C70.8223 139.312 72.2169 143.004 73.0159 147.418C73.5304 150.26 72.6342 156.027 69.687 157.524C68.3741 158.19 66.0783 157.94 64.6789 157.359C63.6996 156.037 63.4436 155.173 62.9525 153.6C63.5086 153.366 64.7631 152.719 64.6618 152.002C64.3788 150.009 60.6033 152.154 59.2144 151.852C58.3678 151.747 57.3109 151.67 56.5001 151.402C53.6956 150.473 52.9499 152.355 55.8234 153.596C55.3995 154.896 54.7516 157.378 53.2668 157.687C49.5381 158.377 48.2509 157.688 46.7408 154.383C43.7738 147.889 47.1428 141.695 49.001 135.443C49.1797 134.843 49.3015 134.09 48.6403 133.772C47.144 133.778 46.5724 135.991 45.957 137.112C44.8581 139.112 44.3719 141.487 43.4856 143.528C42.8299 145.037 40.4552 146.215 38.8363 145.861C37.8647 145.64 37.0229 145.038 36.5005 144.189C34.9547 141.623 38.2571 138.289 39.884 136.587C42.6274 133.719 45.8169 131.375 49.2608 129.445Z',
  );
  static final Path leftAntenna = _parseSimpleSvgPath(
    'M18.4084 2.77404C19.7396 2.61464 21.0888 2.70365 22.3876 3.03638C29.3217 4.84869 30.525 12.1056 25.6586 16.7954C23.1038 19.2576 21.7511 17.9346 23.4147 22.0552C25.4896 27.1951 27.7733 32.2319 29.8711 37.3579C30.1345 38.0017 29.7281 38.8325 29.1006 39.0844C27.4913 39.7621 26.9821 37.8121 26.5075 36.6979C24.9454 33.296 23.4687 29.8555 22.079 26.3797C21.3337 24.4801 20.6934 22.4605 19.8604 20.6003C19.4874 19.7674 16.4199 20.3572 15.6804 20.4007C12.1732 20.7027 7.02411 18.6083 6.78277 14.5245C6.40648 8.15585 12.6969 3.4393 18.4084 2.77404Z',
  );
  static final Path rightAntenna = _parseSimpleSvgPath(
    'M97.3284 2.72152C100.964 2.33854 104.709 3.52718 107.496 5.97824C115.207 12.7598 110.916 21.6787 100.876 20.1818C99.9759 20.0475 98.7813 19.8112 98.3199 20.9417C97.594 22.7213 96.9493 24.5765 96.2564 26.3605C95.1144 29.2282 93.9158 32.0726 92.6597 34.892C92.2794 35.7782 91.3041 38.3872 90.5493 38.9605C89.7765 39.5479 88.0697 38.7523 88.5224 37.3983C89.057 35.7969 89.766 34.2168 90.4562 32.6343C91.6341 29.9401 92.7894 27.2359 93.922 24.522C94.4869 23.1704 95.3579 21.2175 95.7673 19.8691L95.8115 19.7226C95.2799 18.2134 94.8397 18.343 93.5259 17.3993C91.6509 16.0535 90.1941 13.7754 89.8195 11.4988C89.5148 9.60952 89.9691 7.67623 91.0836 6.12052C92.5277 4.12041 94.9595 3.0955 97.3284 2.72152Z',
  );
  static final Path leftShoe = _parseSimpleSvgPath(
    'M49.4815 157.679C48.3553 157.287 47.3091 155.596 46.9268 154.8C46.9266 154.505 55.6984 153.519 55.4373 154.795C55.1761 156.072 54.3909 156.793 54.0639 157.284C53.7368 157.775 50.8893 158.169 49.4815 157.679Z',
  );
  static final Path rightShoe = _parseSimpleSvgPath(
    'M69.4323 157.641C70.6092 157.249 71.7011 155.563 72.0999 154.769C72.0997 154.476 62.9281 153.502 63.2026 154.774C63.4771 156.046 64.2988 156.763 64.6412 157.252C64.9837 157.741 67.9611 158.131 69.4323 157.641Z',
  );
}

const _alienOutlineColor = Color(0xFF00279F);

class _AlienBodyPainter extends CustomPainter {
  const _AlienBodyPainter({
    required this.role,
    required this.skinColor,
    required this.showArms,
    required this.showDefaultShoes,
  });

  final CharacterRole role;
  final Color skinColor;
  final bool showArms;
  final bool showDefaultShoes;

  @override
  void paint(Canvas canvas, Size size) {
    final outlinePaint = Paint()
      ..color = _alienOutlineColor
      ..style = PaintingStyle.fill;
    final fillPaint = Paint()
      ..color = skinColor
      ..style = PaintingStyle.fill;
    final shoeColor = role == CharacterRole.caregiver
        ? const Color(0xFFF74687)
        : const Color(0xFF448DF3);
    final shoePaint = Paint()
      ..color = shoeColor
      ..style = PaintingStyle.fill;

    canvas.save();
    canvas.translate(16.0, 5.0);
    canvas.scale(1.08);
    final bottomY = showDefaultShoes ? 162.0 : 155.5;
    if (showArms) {
      canvas.clipRect(Rect.fromLTRB(0.0, 127.5, 119.0, bottomY));
    } else {
      final clip = Path()
        ..addRect(const Rect.fromLTRB(44.2, 127.5, 74.2, 151.0))
        ..addRect(Rect.fromLTRB(42.5, 151.0, 76.0, bottomY));
      canvas.clipPath(clip);
    }

    canvas.drawPath(_FigmaAlienPaths.outline, outlinePaint);
    canvas.drawPath(_FigmaAlienPaths.bodyFill, fillPaint);
    if (showDefaultShoes) {
      canvas.drawPath(_FigmaAlienPaths.leftShoe, shoePaint);
      canvas.drawPath(_FigmaAlienPaths.rightShoe, shoePaint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AlienBodyPainter oldDelegate) {
    return oldDelegate.role != role ||
        oldDelegate.skinColor != skinColor ||
        oldDelegate.showArms != showArms ||
        oldDelegate.showDefaultShoes != showDefaultShoes;
  }
}

class _AlienHeadPainter extends CustomPainter {
  const _AlienHeadPainter({
    required this.skinColor,
  });

  final Color skinColor;

  @override
  void paint(Canvas canvas, Size size) {
    final outlinePaint = Paint()
      ..color = _alienOutlineColor
      ..style = PaintingStyle.fill;
    final fillPaint = Paint()
      ..color = skinColor
      ..style = PaintingStyle.fill;

    canvas.save();
    canvas.translate(16.0, 5.0);
    canvas.scale(1.08);
    canvas.clipRect(const Rect.fromLTRB(-1.0, -1.0, 120.0, 129.2));

    canvas.drawPath(_FigmaAlienPaths.outline, outlinePaint);
    canvas.drawPath(_FigmaAlienPaths.headFill, fillPaint);
    canvas.drawPath(_FigmaAlienPaths.leftAntenna, fillPaint);
    canvas.drawPath(_FigmaAlienPaths.rightAntenna, fillPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AlienHeadPainter oldDelegate) {
    return oldDelegate.skinColor != skinColor;
  }
}
