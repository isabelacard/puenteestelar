import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/word_catalog.dart';

/// LSC sign interpreter video card used in `Cuidador 4`, `Niño 2`, `Niño 3`, and `Niño 6`.
/// Plays `assets/videos/signs/<slug>.mp4` when present (supporting 0.5x slow mode & replay)
/// and gracefully falls back to the Figma interpreter illustration when `.mp4` is not bundled yet.
class SignVideoCard extends StatefulWidget {
  const SignVideoCard({
    super.key,
    required this.word,
    this.width = 278,
    this.height = 205,
    this.isSlow = false,
    this.replayNonce = 0,
    this.isCelebration = false,
  });

  final WordEntry word;
  final double width;
  final double height;
  final bool isSlow;
  final int replayNonce;
  final bool isCelebration;

  @override
  State<SignVideoCard> createState() => _SignVideoCardState();
}

class _SignVideoCardState extends State<SignVideoCard> {
  VideoPlayerController? _controller;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  @override
  void didUpdateWidget(covariant SignVideoCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.word.signVideoAsset != widget.word.signVideoAsset) {
      _disposeController();
      _initVideo();
      return;
    }
    if (oldWidget.isSlow != widget.isSlow && _initialized && _controller != null) {
      _controller!.setPlaybackSpeed(widget.isSlow ? 0.5 : 1.0);
    }
    if (oldWidget.replayNonce != widget.replayNonce &&
        _initialized &&
        _controller != null) {
      _controller!.seekTo(Duration.zero);
      _controller!.play();
    }
  }

  Future<void> _initVideo() async {
    try {
      final controller =
          VideoPlayerController.asset(widget.word.signVideoAsset);
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      await controller.setPlaybackSpeed(widget.isSlow ? 0.5 : 1.0);
      await controller.play();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _initialized = true;
      });
    } catch (_) {
      // Fallback to Figma interpreter illustration until .mp4 assets are added.
      _disposeController();
    }
  }

  void _disposeController() {
    _controller?.dispose();
    _controller = null;
    _initialized = false;
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = widget.isCelebration
        ? AppColors.brandCyan
        : AppColors.brandPurple;
    final shadowColor = widget.isCelebration
        ? AppColors.cyanVideoShadow
        : AppColors.inkNavy;
    final borderWidth = widget.isCelebration ? 3.0 : 2.2;
    final shadowOffset = widget.isCelebration ? 5.0 : 4.0;

    final fallbackAsset = widget.isCelebration
        ? 'assets/images/teaching/interpreter_celebrate.png'
        : 'assets/images/teaching/interpreter_sign.png';

    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: AppColors.surfaceNight,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            offset: Offset(0, shadowOffset),
            blurRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18.5),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_initialized && _controller != null)
              FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _controller!.value.size.width,
                  height: _controller!.value.size.height,
                  child: VideoPlayer(_controller!),
                ),
              )
            else
              Image.asset(
                fallbackAsset,
                fit: BoxFit.cover,
              ),

            if (widget.isSlow)
              Positioned(
                top: 10,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.nightBg.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.brandCyan, width: 1.5),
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

            if (widget.isCelebration)
              Positioned(
                right: 12,
                bottom: 12,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.brandGreen,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.inkNavy, width: 2.5),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: AppColors.surfaceWhite,
                    size: 24,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
