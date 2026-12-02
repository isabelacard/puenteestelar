import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/haptics/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/puente_button.dart';
import '../../providers/home_provider.dart';

/// Shows the planet's LSC introduction video in a kid-friendly cosmic modal.
/// Loops automatically with 0.5x slow-mode and replay controls.
Future<void> showPlanetIntroModal(
  BuildContext context, {
  required PlanetModel planet,
  bool isFirstVisit = true,
}) {
  final videoAsset = planet.introVideoAsset;
  if (videoAsset == null || videoAsset.isEmpty) {
    return Future<void>.value();
  }

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Video de ${planet.name}',
    barrierColor: AppColors.nightBg.withValues(alpha: 0.78),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (dialogContext, _, _) {
      return _PlanetIntroDialog(
        planet: planet,
        videoAsset: videoAsset,
        isFirstVisit: isFirstVisit,
      );
    },
    transitionBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      );
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _PlanetIntroDialog extends StatefulWidget {
  const _PlanetIntroDialog({
    required this.planet,
    required this.videoAsset,
    required this.isFirstVisit,
  });

  final PlanetModel planet;
  final String videoAsset;
  final bool isFirstVisit;

  @override
  State<_PlanetIntroDialog> createState() => _PlanetIntroDialogState();
}

class _PlanetIntroDialogState extends State<_PlanetIntroDialog> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _hasError = false;
  bool _isSlow = false;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    try {
      final controller = VideoPlayerController.asset(widget.videoAsset);
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      await controller.setPlaybackSpeed(1.0);
      await controller.play();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _isInitialized = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _hasError = true);
    }
  }

  Future<void> _toggleSlow() async {
    final nextSlow = !_isSlow;
    setState(() => _isSlow = nextSlow);
    if (_isInitialized && _controller != null) {
      await _controller!.setPlaybackSpeed(nextSlow ? 0.5 : 1.0);
    }
  }

  Future<void> _replay() async {
    if (_isInitialized && _controller != null) {
      await _controller!.seekTo(Duration.zero);
      await _controller!.play();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Widget _buildPlanetArtwork() {
    Widget img = Image.asset(
      widget.planet.imageAsset,
      width: 48,
      height: 48,
      fit: BoxFit.contain,
    );
    if (widget.planet.unlocked && widget.planet.id == 'tiempo') {
      img = ColorFiltered(
        colorFilter: const ColorFilter.mode(
          AppColors.brandPurpleBright,
          BlendMode.modulate,
        ),
        child: img,
      );
    }
    return img;
  }

  @override
  Widget build(BuildContext context) {
    final planet = widget.planet;

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Material(
            color: Colors.transparent,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                decoration: BoxDecoration(
                  color: AppColors.surfaceNight,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: AppColors.brandCyan, width: 3),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.brandCyanShadow,
                      offset: Offset(0, 6),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header row: planet icon + badge + title
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppColors.nightDeep,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.lavenderBorder,
                              width: 2,
                            ),
                          ),
                          child: Center(child: _buildPlanetArtwork()),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.brandCyan,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  widget.isFirstVisit
                                      ? '¡NUEVO PLANETA!'
                                      : 'SEÑA DEL PLANETA',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.badgeLabel(
                                    color: AppColors.inkNavy,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                planet.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.headingLarge(fontSize: 22),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Observa la seña de ${planet.name} para conocer este mundo.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySubtitle(
                        color: AppColors.textLight,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 16:9 LSC video container
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.nightDeep,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.brandPurple,
                          width: 2.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: AppColors.shadowNight,
                            offset: Offset(0, 4),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(17.5),
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (_isInitialized && _controller != null)
                                FittedBox(
                                  fit: BoxFit.cover,
                                  child: SizedBox(
                                    width: _controller!.value.size.width,
                                    height: _controller!.value.size.height,
                                    child: VideoPlayer(_controller!),
                                  ),
                                )
                              else if (_hasError)
                                Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Text(
                                      'No se pudo cargar el video.',
                                      textAlign: TextAlign.center,
                                      style: AppTypography.bodySubtitle(
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                )
                              else
                                const Center(
                                  child: CircularProgressIndicator(
                                    strokeWidth: 3,
                                    color: AppColors.brandCyan,
                                  ),
                                ),
                              if (_isSlow)
                                Positioned(
                                  top: 10,
                                  left: 10,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.nightBg.withValues(
                                        alpha: 0.85,
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: AppColors.brandCyan,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Text(
                                      '0.5x Lento',
                                      style: AppTypography.caption(
                                        color: AppColors.brandCyan,
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Playback controls: slow (0.5x) & replay
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _ControlPill(
                          label: _isSlow ? 'Normal' : 'Lento',
                          icon: Icons.slow_motion_video_rounded,
                          active: _isSlow,
                          onTap: _isInitialized ? _toggleSlow : null,
                        ),
                        const SizedBox(width: 12),
                        _ControlPill(
                          label: 'Repetir',
                          icon: Icons.replay_rounded,
                          active: false,
                          onTap: _isInitialized ? _replay : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Primary CTA
                    PuenteButton(
                      label: widget.isFirstVisit
                          ? '¡Empezar aventura!'
                          : 'Entendido',
                      height: 52,
                      trailingIcon: widget.isFirstVisit
                          ? Icons.rocket_launch_rounded
                          : Icons.check_rounded,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ControlPill extends StatelessWidget {
  const _ControlPill({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bg = active ? AppColors.brandCyan : AppColors.surfaceWhite;
    final fg = AppColors.inkNavy;
    final shadow = active ? AppColors.cyanDeepAccent : AppColors.inkNavy;

    return GestureDetector(
      onTap: onTap == null
          ? null
          : () {
              AppHaptics.buttonTap();
              onTap!();
            },
      child: Opacity(
        opacity: onTap == null ? 0.5 : 1.0,
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.inkNavy, width: 2.2),
            boxShadow: [
              BoxShadow(
                color: shadow,
                offset: const Offset(0, 3),
                blurRadius: 0,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: fg, size: 17),
              const SizedBox(width: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.badgeLabel(
                  color: fg,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
